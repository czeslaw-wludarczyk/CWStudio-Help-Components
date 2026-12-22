unit CWS.Help.Core.Parser;

(* Markdown parser producing a TCWSHelpDocument tree.

  Block structure follows the CommonMark "open blocks / continuation"
  algorithm (pragmatic subset), inline content is handled by
  CWS.Help.Core.InlineParser. Supported extensions: GFM tables, task list
  items, strikethrough, GitHub style callouts ("> [!NOTE] Title"), explicit
  heading ids ("## Title {#id}") with automatic unique slugs, and image
  attributes ("![alt](src){width=300 height=200}"). RTL only. *)

interface

uses
  System.SysUtils,
  CWS.Help.Core.Document;

type
  TCWSHelpMarkdownParser = class
  public
    /// <summary>Parses Markdown text. The caller owns the returned document.</summary>
    function Parse(const AText: string): TCWSHelpDocument;
    /// <summary>Convenience wrapper around Create/Parse/Free.</summary>
    class function ParseText(const AText: string): TCWSHelpDocument; static;
    /// <summary>Slug used for automatic heading ids (lower case, dashes).</summary>
    class function Slugify(const AText: string): string; static;
  end;

implementation

uses
  System.Generics.Collections, System.Generics.Defaults, System.Character,
  CWS.Help.Core.InlineParser;

type
  TOpenKind = (okDocument, okBlockQuote, okList, okListItem, okParagraph, okFencedCode,
    okIndentedCode);

  TOpenBlock = class
  private
    FKind: TOpenKind;
    FNode: TCWSHelpNode;
    FLines: TList<string>;
  public
    ContentOffset: Integer;
    FenceChar: Char;
    FenceLength: Integer;
    FenceIndent: Integer;
    PendingBlank: Boolean;
    constructor Create(AKind: TOpenKind; ANode: TCWSHelpNode);
    destructor Destroy; override;
    property Kind: TOpenKind read FKind;
    property Node: TCWSHelpNode read FNode;
    property Lines: TList<string> read FLines;
  end;

  TListMarker = record
    Ordered: Boolean;
    Marker: Char;
    Start: Integer;
    ContentOffset: Integer;
    RestBlank: Boolean;
    function CanInterruptParagraph: Boolean;
  end;

  TBlockParser = class
  private
    FDocument: TCWSHelpDocument;
    FStack: TObjectList<TOpenBlock>;
    FReferences: TCWSHelpLinkReferences;
    FPending: TDictionary<TCWSHelpNode, string>;
    FLine: string;
    FPos: Integer;
    FContainerIndex: Integer;
    FPrepared: Boolean;
    procedure ProcessLine;
    function CountIndent: Integer;
    function IsRestBlank: Boolean;
    function Rest: string;
    function MatchBlockQuoteMarker: Boolean;
    function IsClosingFence(ABlock: TOpenBlock): Boolean;
    procedure AddFencedLine(ABlock: TOpenBlock);
    function TryAtxHeading(ANonSpace: Integer; out ALevel: Integer; out AContent: string): Boolean;
    function TryOpenFence(ANonSpace: Integer; out AChar: Char; out ALength: Integer;
      out AInfo: string): Boolean;
    function IsSetextUnderline(ANonSpace: Integer; out ALevel: Integer): Boolean;
    function IsThematicBreak(ANonSpace: Integer): Boolean;
    function TryListMarker(ANonSpace: Integer; out AMarker: TListMarker): Boolean;
    procedure PrepareForNewBlock(AIsListItem: Boolean; const AMarker: TListMarker);
    procedure CloseAbove(AIndex: Integer);
    procedure CloseTop;
    function Tip: TOpenBlock;
    procedure MarkLooseIfNeeded(AContainer: TOpenBlock);
    function AddBlock(ANode: TCWSHelpNode): TCWSHelpNode;
    function PushBlock(AKind: TOpenKind; ANode: TCWSHelpNode): TOpenBlock;
    procedure ResetPendingBlanks;
    procedure MarkPendingBlanks;
    procedure ExtractReferenceDefinitions(ABlock: TOpenBlock);
    procedure FinalizeParagraph(ABlock: TOpenBlock);
    procedure ConvertParagraphToHeading(ABlock: TOpenBlock; ALevel: Integer);
    function TryBuildTable(AParagraph: TCWSHelpNode; const ALines: TArray<string>): Boolean;
    procedure ConvertCallouts;
    procedure ParseInlines;
    procedure AssignHeadingIds;
  public
    constructor Create;
    destructor Destroy; override;
    function Run(const AText: string): TCWSHelpDocument;
  end;

{ Helpers }

function TrimLeftSpaces(const AText: string): string;
var
  LIndex: Integer;
begin
  LIndex := 1;
  while (LIndex <= Length(AText)) and (AText[LIndex] = ' ') do
    Inc(LIndex);
  Result := Copy(AText, LIndex, MaxInt);
end;

function TrimRightSpaces(const AText: string): string;
var
  LIndex: Integer;
begin
  LIndex := Length(AText);
  while (LIndex > 0) and CharInSet(AText[LIndex], [' ', #10]) do
    Dec(LIndex);
  Result := Copy(AText, 1, LIndex);
end;

function ExpandTabs(const ALine: string): string;
var
  LBuilder: TStringBuilder;
  LCh: Char;
  LColumn, LSpaces: Integer;
begin
  if Pos(#9, ALine) = 0 then
    Exit(ALine);
  LBuilder := TStringBuilder.Create(Length(ALine) + 8);
  try
    LColumn := 0;
    for LCh in ALine do
      if LCh = #9 then
      begin
        LSpaces := 4 - (LColumn mod 4);
        LBuilder.Append(' ', LSpaces);
        Inc(LColumn, LSpaces);
      end
      else
      begin
        LBuilder.Append(LCh);
        Inc(LColumn);
      end;
    Result := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
end;

function JoinLines(ALines: TList<string>; AFrom: Integer = 0): string;
var
  LBuilder: TStringBuilder;
  LIndex: Integer;
begin
  LBuilder := TStringBuilder.Create;
  try
    for LIndex := AFrom to ALines.Count - 1 do
    begin
      if LIndex > AFrom then
        LBuilder.Append(#10);
      LBuilder.Append(ALines[LIndex]);
    end;
    Result := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
end;

function SplitTableRow(const ALine: string): TArray<string>;
var
  LText: string;
  LCells: TList<string>;
  LCell: TStringBuilder;
  LIndex: Integer;
begin
  LText := Trim(ALine);
  if LText.StartsWith('|') then
    LText := Copy(LText, 2, MaxInt);
  if LText.EndsWith('|') and not LText.EndsWith('\|') then
    LText := Copy(LText, 1, Length(LText) - 1);
  LCells := TList<string>.Create;
  LCell := TStringBuilder.Create;
  try
    LIndex := 1;
    while LIndex <= Length(LText) do
    begin
      if (LText[LIndex] = '\') and (LIndex < Length(LText)) then
      begin
        if LText[LIndex + 1] = '|' then
          LCell.Append('|')
        else
          LCell.Append(LText[LIndex]).Append(LText[LIndex + 1]);
        Inc(LIndex, 2);
        Continue;
      end;
      if LText[LIndex] = '|' then
      begin
        LCells.Add(Trim(LCell.ToString));
        LCell.Clear;
      end
      else
        LCell.Append(LText[LIndex]);
      Inc(LIndex);
    end;
    LCells.Add(Trim(LCell.ToString));
    Result := LCells.ToArray;
  finally
    LCell.Free;
    LCells.Free;
  end;
end;

function TryParseDelimiterRow(const ALine: string; out AAligns: TArray<TCWSHelpTableAlign>): Boolean;
var
  LCells: TArray<string>;
  LIndex, LChar: Integer;
  LCell: string;
  LLeft, LRight: Boolean;
begin
  Result := False;
  if (Trim(ALine) = '') or (Pos('-', ALine) = 0) then
    Exit;
  for LChar := 1 to Length(ALine) do
    if not CharInSet(ALine[LChar], ['|', '-', ':', ' ']) then
      Exit;
  LCells := SplitTableRow(ALine);
  if (Length(LCells) = 1) and (Pos('|', ALine) = 0) then
    Exit;
  SetLength(AAligns, Length(LCells));
  for LIndex := 0 to High(LCells) do
  begin
    LCell := LCells[LIndex];
    if LCell = '' then
      Exit;
    LLeft := LCell[1] = ':';
    LRight := LCell[Length(LCell)] = ':';
    if LLeft then
      LCell := Copy(LCell, 2, MaxInt);
    if LRight then
      LCell := Copy(LCell, 1, Length(LCell) - 1);
    if (LCell = '') or (LCell <> StringOfChar('-', Length(LCell))) then
      Exit;
    if LLeft and LRight then
      AAligns[LIndex] := htaCenter
    else if LRight then
      AAligns[LIndex] := htaRight
    else if LLeft then
      AAligns[LIndex] := htaLeft
    else
      AAligns[LIndex] := htaDefault;
  end;
  Result := True;
end;

function ExtractHeadingId(var ARaw: string; out AId: string): Boolean;
var
  LText: string;
  LOpen, LIndex: Integer;
begin
  Result := False;
  LText := TrimRightSpaces(ARaw);
  if not LText.EndsWith('}') then
    Exit;
  LOpen := LText.LastIndexOf('{#') + 1;
  if LOpen <= 0 then
    Exit;
  AId := Copy(LText, LOpen + 2, Length(LText) - LOpen - 2);
  if AId = '' then
    Exit;
  for LIndex := 1 to Length(AId) do
    if not (AId[LIndex].IsLetterOrDigit or CharInSet(AId[LIndex], ['-', '_', ':', '.'])) then
      Exit;
  ARaw := TrimRightSpaces(Copy(LText, 1, LOpen - 1));
  Result := True;
end;

{ TOpenBlock }

constructor TOpenBlock.Create(AKind: TOpenKind; ANode: TCWSHelpNode);
begin
  inherited Create;
  FKind := AKind;
  FNode := ANode;
  if AKind in [okParagraph, okFencedCode, okIndentedCode] then
    FLines := TList<string>.Create;
end;

destructor TOpenBlock.Destroy;
begin
  FLines.Free;
  inherited;
end;

{ TListMarker }

function TListMarker.CanInterruptParagraph: Boolean;
begin
  Result := not RestBlank and (not Ordered or (Start = 1));
end;

{ TBlockParser }

constructor TBlockParser.Create;
begin
  inherited Create;
  FStack := TObjectList<TOpenBlock>.Create(True);
  FReferences := TCWSHelpLinkReferences.Create;
  FPending := TDictionary<TCWSHelpNode, string>.Create;
end;

destructor TBlockParser.Destroy;
begin
  FPending.Free;
  FReferences.Free;
  FStack.Free;
  inherited;
end;

function TBlockParser.Run(const AText: string): TCWSHelpDocument;
var
  LText: string;
  LLines: TArray<string>;
  LIndex, LCount: Integer;
begin
  FDocument := TCWSHelpDocument.Create;
  try
    FStack.Add(TOpenBlock.Create(okDocument, FDocument));
    LText := AText.Replace(#13#10, #10).Replace(#13, #10).Replace(#0, #$FFFD);
    LLines := LText.Split([#10]);
    LCount := Length(LLines);
    if (LCount > 0) and (LLines[LCount - 1] = '') then
      Dec(LCount);
    for LIndex := 0 to LCount - 1 do
    begin
      FLine := ExpandTabs(LLines[LIndex]);
      ProcessLine;
    end;
    while FStack.Count > 1 do
      CloseTop;
    FStack.Clear;
    ConvertCallouts;
    ParseInlines;
    AssignHeadingIds;
    Result := FDocument;
    FDocument := nil;
  except
    FDocument.Free;
    FDocument := nil;
    raise;
  end;
end;

function TBlockParser.Tip: TOpenBlock;
begin
  Result := FStack.Last;
end;

function TBlockParser.CountIndent: Integer;
begin
  Result := 0;
  while (FPos + Result <= Length(FLine)) and (FLine[FPos + Result] = ' ') do
    Inc(Result);
end;

function TBlockParser.IsRestBlank: Boolean;
begin
  Result := FPos + CountIndent > Length(FLine);
end;

function TBlockParser.Rest: string;
begin
  Result := Copy(FLine, FPos, MaxInt);
end;

function TBlockParser.MatchBlockQuoteMarker: Boolean;
var
  LIndent: Integer;
begin
  LIndent := CountIndent;
  Result := (LIndent <= 3) and (FPos + LIndent <= Length(FLine)) and (FLine[FPos + LIndent] = '>');
  if Result then
  begin
    FPos := FPos + LIndent + 1;
    if (FPos <= Length(FLine)) and (FLine[FPos] = ' ') then
      Inc(FPos);
  end;
end;

function TBlockParser.IsClosingFence(ABlock: TOpenBlock): Boolean;
var
  LIndent, LStart, LEnd: Integer;
begin
  Result := False;
  LIndent := CountIndent;
  if LIndent >= 4 then
    Exit;
  LStart := FPos + LIndent;
  LEnd := LStart;
  while (LEnd <= Length(FLine)) and (FLine[LEnd] = ABlock.FenceChar) do
    Inc(LEnd);
  if LEnd - LStart < ABlock.FenceLength then
    Exit;
  while (LEnd <= Length(FLine)) and (FLine[LEnd] = ' ') do
    Inc(LEnd);
  Result := LEnd > Length(FLine);
end;

procedure TBlockParser.AddFencedLine(ABlock: TOpenBlock);
var
  LRemove: Integer;
begin
  LRemove := 0;
  while (LRemove < ABlock.FenceIndent) and (FPos <= Length(FLine)) and (FLine[FPos] = ' ') do
  begin
    Inc(FPos);
    Inc(LRemove);
  end;
  ABlock.Lines.Add(Rest);
end;

function TBlockParser.TryAtxHeading(ANonSpace: Integer; out ALevel: Integer;
  out AContent: string): Boolean;
var
  LPos, LEnd, LHashStart: Integer;
begin
  Result := False;
  LPos := ANonSpace;
  while (LPos <= Length(FLine)) and (FLine[LPos] = '#') do
    Inc(LPos);
  ALevel := LPos - ANonSpace;
  if (ALevel < 1) or (ALevel > 6) then
    Exit;
  if (LPos <= Length(FLine)) and (FLine[LPos] <> ' ') then
    Exit;
  AContent := Trim(Copy(FLine, LPos, MaxInt));
  // Remove an optional closing sequence of '#'.
  LEnd := Length(AContent);
  LHashStart := LEnd;
  while (LHashStart > 0) and (AContent[LHashStart] = '#') do
    Dec(LHashStart);
  if LHashStart < LEnd then
  begin
    if LHashStart = 0 then
      AContent := ''
    else if AContent[LHashStart] = ' ' then
      AContent := TrimRightSpaces(Copy(AContent, 1, LHashStart));
  end;
  Result := True;
end;

function TBlockParser.TryOpenFence(ANonSpace: Integer; out AChar: Char; out ALength: Integer;
  out AInfo: string): Boolean;
var
  LPos: Integer;
begin
  Result := False;
  if ANonSpace > Length(FLine) then
    Exit;
  AChar := FLine[ANonSpace];
  if not CharInSet(AChar, ['`', '~']) then
    Exit;
  LPos := ANonSpace;
  while (LPos <= Length(FLine)) and (FLine[LPos] = AChar) do
    Inc(LPos);
  ALength := LPos - ANonSpace;
  if ALength < 3 then
    Exit;
  AInfo := Trim(Copy(FLine, LPos, MaxInt));
  if (AChar = '`') and (Pos('`', AInfo) > 0) then
    Exit;
  AInfo := TCWSHelpInlineParser.Unescape(AInfo);
  Result := True;
end;

function TBlockParser.IsSetextUnderline(ANonSpace: Integer; out ALevel: Integer): Boolean;
var
  LCh: Char;
  LPos: Integer;
begin
  Result := False;
  if (ANonSpace - FPos > 3) or (ANonSpace > Length(FLine)) then
    Exit;
  LCh := FLine[ANonSpace];
  if not CharInSet(LCh, ['=', '-']) then
    Exit;
  LPos := ANonSpace;
  while (LPos <= Length(FLine)) and (FLine[LPos] = LCh) do
    Inc(LPos);
  while (LPos <= Length(FLine)) and (FLine[LPos] = ' ') do
    Inc(LPos);
  if LPos <= Length(FLine) then
    Exit;
  if LCh = '=' then
    ALevel := 1
  else
    ALevel := 2;
  Result := True;
end;

function TBlockParser.IsThematicBreak(ANonSpace: Integer): Boolean;
var
  LCh: Char;
  LPos, LCount: Integer;
begin
  Result := False;
  if (ANonSpace - FPos > 3) or (ANonSpace > Length(FLine)) then
    Exit;
  LCh := FLine[ANonSpace];
  if not CharInSet(LCh, ['*', '-', '_']) then
    Exit;
  LCount := 0;
  for LPos := ANonSpace to Length(FLine) do
    if FLine[LPos] = LCh then
      Inc(LCount)
    else if FLine[LPos] <> ' ' then
      Exit;
  Result := LCount >= 3;
end;

function TBlockParser.TryListMarker(ANonSpace: Integer; out AMarker: TListMarker): Boolean;
var
  LPos, LDigits, LSpaces, LMarkerEnd: Integer;
  LCh: Char;
begin
  Result := False;
  AMarker := Default(TListMarker);
  if (ANonSpace - FPos > 3) or (ANonSpace > Length(FLine)) then
    Exit;
  LCh := FLine[ANonSpace];
  LPos := ANonSpace;
  if CharInSet(LCh, ['-', '+', '*']) then
  begin
    AMarker.Ordered := False;
    AMarker.Marker := LCh;
    Inc(LPos);
  end
  else if CharInSet(LCh, ['0'..'9']) then
  begin
    LDigits := 0;
    while (LPos <= Length(FLine)) and CharInSet(FLine[LPos], ['0'..'9']) and (LDigits < 9) do
    begin
      Inc(LPos);
      Inc(LDigits);
    end;
    if (LPos > Length(FLine)) or not CharInSet(FLine[LPos], ['.', ')']) then
      Exit;
    AMarker.Ordered := True;
    AMarker.Marker := FLine[LPos];
    AMarker.Start := StrToInt(Copy(FLine, ANonSpace, LDigits));
    Inc(LPos);
  end
  else
    Exit;
  if (LPos <= Length(FLine)) and (FLine[LPos] <> ' ') then
    Exit;
  LMarkerEnd := LPos;
  LSpaces := 0;
  while (LPos <= Length(FLine)) and (FLine[LPos] = ' ') do
  begin
    Inc(LPos);
    Inc(LSpaces);
  end;
  AMarker.RestBlank := LPos > Length(FLine);
  if AMarker.RestBlank or (LSpaces >= 5) then
    AMarker.ContentOffset := LMarkerEnd - FPos + 1
  else
    AMarker.ContentOffset := LMarkerEnd - FPos + LSpaces;
  Result := True;
end;

procedure TBlockParser.CloseTop;
var
  LBlock: TOpenBlock;
  LIndex: Integer;
begin
  LBlock := Tip;
  case LBlock.Kind of
    okParagraph:
      FinalizeParagraph(LBlock);
    okFencedCode:
      TCWSHelpCodeBlock(LBlock.Node).Code := JoinLines(LBlock.Lines);
    okIndentedCode:
      begin
        LIndex := LBlock.Lines.Count - 1;
        while (LIndex >= 0) and (Trim(LBlock.Lines[LIndex]) = '') do
        begin
          LBlock.Lines.Delete(LIndex);
          Dec(LIndex);
        end;
        TCWSHelpCodeBlock(LBlock.Node).Code := JoinLines(LBlock.Lines);
      end;
  end;
  FStack.Delete(FStack.Count - 1);
end;

procedure TBlockParser.CloseAbove(AIndex: Integer);
begin
  while FStack.Count - 1 > AIndex do
    CloseTop;
end;

procedure TBlockParser.PrepareForNewBlock(AIsListItem: Boolean; const AMarker: TListMarker);
var
  LList: TCWSHelpList;
  LCompatible: Boolean;
begin
  if not FPrepared then
  begin
    CloseAbove(FContainerIndex);
    FPrepared := True;
  end;
  if Tip.Kind = okList then
  begin
    LList := TCWSHelpList(Tip.Node);
    LCompatible := AIsListItem and (LList.Ordered = AMarker.Ordered) and (LList.Marker = AMarker.Marker);
    if not LCompatible then
      CloseTop;
  end;
end;

procedure TBlockParser.MarkLooseIfNeeded(AContainer: TOpenBlock);
var
  LIndex: Integer;
begin
  if not AContainer.PendingBlank or (AContainer.Node.ChildCount = 0) then
    Exit;
  if AContainer.Kind = okList then
    TCWSHelpList(AContainer.Node).Tight := False
  else if AContainer.Kind = okListItem then
  begin
    LIndex := FStack.IndexOf(AContainer);
    if (LIndex > 0) and (FStack[LIndex - 1].Kind = okList) then
      TCWSHelpList(FStack[LIndex - 1].Node).Tight := False;
  end;
end;

function TBlockParser.AddBlock(ANode: TCWSHelpNode): TCWSHelpNode;
begin
  MarkLooseIfNeeded(Tip);
  Result := Tip.Node.AddChild(ANode);
end;

function TBlockParser.PushBlock(AKind: TOpenKind; ANode: TCWSHelpNode): TOpenBlock;
begin
  AddBlock(ANode);
  Result := TOpenBlock.Create(AKind, ANode);
  FStack.Add(Result);
end;

procedure TBlockParser.ResetPendingBlanks;
var
  LBlock: TOpenBlock;
begin
  for LBlock in FStack do
    LBlock.PendingBlank := False;
end;

procedure TBlockParser.MarkPendingBlanks;
var
  LBlock: TOpenBlock;
begin
  for LBlock in FStack do
    if LBlock.Kind in [okList, okListItem] then
      LBlock.PendingBlank := True;
end;

procedure TBlockParser.ProcessLine;
var
  LIndex, LMatched, LIndent, LNonSpace, LLevel, LFenceLength: Integer;
  LBlock: TOpenBlock;
  LAllMatched, LTipIsParagraph, LInterruptsParagraph, LNewBlock: Boolean;
  LMarker, LNoMarker: TListMarker;
  LContent, LInfo: string;
  LFenceChar: Char;
  LNode: TCWSHelpNode;
  LItem: TCWSHelpListItem;
begin
  FPos := 1;
  LMatched := 0;
  LIndex := 1;
  LNoMarker := Default(TListMarker);

  // 1. Match continuation markers of the open blocks.
  while LIndex < FStack.Count do
  begin
    LBlock := FStack[LIndex];
    case LBlock.Kind of
      okBlockQuote:
        if not MatchBlockQuoteMarker then
          Break;
      okList:
        ; // lists continue as long as one of their items does
      okListItem:
        if IsRestBlank then
        begin
          if LBlock.Node.ChildCount = 0 then
            Break;
        end
        else if CountIndent >= LBlock.ContentOffset then
          Inc(FPos, LBlock.ContentOffset)
        else
          Break;
      okFencedCode:
        begin
          if IsClosingFence(LBlock) then
            CloseTop
          else
            AddFencedLine(LBlock);
          Exit;
        end;
      okIndentedCode:
        if CountIndent >= 4 then
        begin
          Inc(FPos, 4);
          LBlock.Lines.Add(Rest);
          Exit;
        end
        else if IsRestBlank then
        begin
          LBlock.Lines.Add(Copy(Rest, 5, MaxInt));
          Exit;
        end
        else
          Break;
      okParagraph:
        if IsRestBlank then
          Break;
    end;
    LMatched := LIndex;
    Inc(LIndex);
  end;

  LAllMatched := LMatched = FStack.Count - 1;
  LTipIsParagraph := Tip.Kind = okParagraph;
  LInterruptsParagraph := LTipIsParagraph and LAllMatched;
  FContainerIndex := LMatched;
  if FStack[FContainerIndex].Kind = okParagraph then
    Dec(FContainerIndex);
  FPrepared := False;
  LNewBlock := False;

  // 2. Look for new block starts.
  while not IsRestBlank do
  begin
    LIndent := CountIndent;
    LNonSpace := FPos + LIndent;
    if LIndent >= 4 then
    begin
      if LTipIsParagraph then
        Break; // indented code cannot interrupt a paragraph
      PrepareForNewBlock(False, LNoMarker);
      Inc(FPos, 4);
      LNode := TCWSHelpCodeBlock.Create;
      PushBlock(okIndentedCode, LNode).Lines.Add(Rest);
      ResetPendingBlanks;
      Exit;
    end;

    if FLine[LNonSpace] = '>' then
    begin
      PrepareForNewBlock(False, LNoMarker);
      FPos := LNonSpace + 1;
      if (FPos <= Length(FLine)) and (FLine[FPos] = ' ') then
        Inc(FPos);
      PushBlock(okBlockQuote, TCWSHelpBlockQuote.Create);
      LNewBlock := True;
      LTipIsParagraph := False;
      LInterruptsParagraph := False;
      Continue;
    end;

    if TryAtxHeading(LNonSpace, LLevel, LContent) then
    begin
      PrepareForNewBlock(False, LNoMarker);
      LNode := AddBlock(TCWSHelpHeading.Create(LLevel));
      FPending.Add(LNode, LContent);
      ResetPendingBlanks;
      Exit;
    end;

    if TryOpenFence(LNonSpace, LFenceChar, LFenceLength, LInfo) then
    begin
      PrepareForNewBlock(False, LNoMarker);
      LNode := TCWSHelpCodeBlock.Create;
      TCWSHelpCodeBlock(LNode).Info := LInfo;
      TCWSHelpCodeBlock(LNode).Fenced := True;
      LBlock := PushBlock(okFencedCode, LNode);
      LBlock.FenceChar := LFenceChar;
      LBlock.FenceLength := LFenceLength;
      LBlock.FenceIndent := LIndent;
      ResetPendingBlanks;
      Exit;
    end;

    if LInterruptsParagraph and IsSetextUnderline(LNonSpace, LLevel) then
    begin
      ExtractReferenceDefinitions(Tip);
      if Tip.Lines.Count > 0 then
      begin
        ConvertParagraphToHeading(Tip, LLevel);
        ResetPendingBlanks;
        Exit;
      end;
    end;

    if IsThematicBreak(LNonSpace) then
    begin
      PrepareForNewBlock(False, LNoMarker);
      AddBlock(TCWSHelpThematicBreak.Create);
      ResetPendingBlanks;
      Exit;
    end;

    if TryListMarker(LNonSpace, LMarker) and
      (not LInterruptsParagraph or LMarker.CanInterruptParagraph) then
    begin
      PrepareForNewBlock(True, LMarker);
      if Tip.Kind <> okList then
        PushBlock(okList, TCWSHelpList.Create(LMarker.Ordered, LMarker.Start, LMarker.Marker));
      LItem := TCWSHelpListItem.Create;
      PushBlock(okListItem, LItem).ContentOffset := LMarker.ContentOffset;
      if LMarker.RestBlank then
        FPos := Length(FLine) + 1
      else
      begin
        FPos := FPos + LMarker.ContentOffset;
        // GFM task list item: "[ ] " or "[x] "
        if (FPos + 2 <= Length(FLine)) and (FLine[FPos] = '[') and (FLine[FPos + 2] = ']') and
          CharInSet(FLine[FPos + 1], [' ', 'x', 'X']) and
          ((FPos + 3 > Length(FLine)) or (FLine[FPos + 3] = ' ')) then
        begin
          if FLine[FPos + 1] = ' ' then
            LItem.TaskState := htsUnchecked
          else
            LItem.TaskState := htsChecked;
          Inc(FPos, 3);
          if (FPos <= Length(FLine)) and (FLine[FPos] = ' ') then
            Inc(FPos);
        end;
      end;
      LNewBlock := True;
      LTipIsParagraph := False;
      LInterruptsParagraph := False;
      Continue;
    end;

    Break;
  end;

  // 3. Lazy paragraph continuation.
  if not LNewBlock and not IsRestBlank and LTipIsParagraph and not LAllMatched then
  begin
    Tip.Lines.Add(TrimLeftSpaces(Rest));
    ResetPendingBlanks;
    Exit;
  end;

  // 4. Close unmatched blocks and add the line content.
  if not LNewBlock then
  begin
    CloseAbove(LMatched);
    if (Tip.Kind = okList) and not IsRestBlank then
      CloseTop;
  end;

  if IsRestBlank then
  begin
    if not LNewBlock then
    begin
      if Tip.Kind = okParagraph then
        CloseTop;
      MarkPendingBlanks;
    end;
    Exit;
  end;

  if Tip.Kind <> okParagraph then
    PushBlock(okParagraph, TCWSHelpParagraph.Create);
  Tip.Lines.Add(TrimLeftSpaces(Rest));
  ResetPendingBlanks;
end;

procedure TBlockParser.ExtractReferenceDefinitions(ABlock: TOpenBlock);
var
  LRaw, LLabel, LKey: string;
  LPos: Integer;
  LReference: TCWSHelpLinkReference;
  LRemaining: TArray<string>;
  LLine: string;
begin
  if (ABlock.Lines.Count = 0) or not ABlock.Lines[0].StartsWith('[') then
    Exit;
  LRaw := JoinLines(ABlock.Lines);
  LPos := 1;
  while TCWSHelpInlineParser.TryParseReferenceDefinition(LRaw, LPos, LLabel, LReference) do
  begin
    LKey := TCWSHelpInlineParser.NormalizeLabel(LLabel);
    if not FReferences.ContainsKey(LKey) then
      FReferences.Add(LKey, LReference);
  end;
  if LPos = 1 then
    Exit;
  ABlock.Lines.Clear;
  if LPos <= Length(LRaw) then
  begin
    LRemaining := Copy(LRaw, LPos, MaxInt).Split([#10]);
    for LLine in LRemaining do
      ABlock.Lines.Add(LLine);
  end;
end;

procedure TBlockParser.FinalizeParagraph(ABlock: TOpenBlock);
var
  LParent: TCWSHelpNode;
  LRaw: string;
begin
  ExtractReferenceDefinitions(ABlock);
  LRaw := TrimRightSpaces(JoinLines(ABlock.Lines));
  if LRaw = '' then
  begin
    LParent := ABlock.Node.Parent;
    LParent.DeleteChild(LParent.IndexOfChild(ABlock.Node));
    Exit;
  end;
  if (Pos('|', LRaw) > 0) and TryBuildTable(ABlock.Node, LRaw.Split([#10])) then
    Exit;
  FPending.Add(ABlock.Node, LRaw);
end;

procedure TBlockParser.ConvertParagraphToHeading(ABlock: TOpenBlock; ALevel: Integer);
var
  LParent: TCWSHelpNode;
  LHeading: TCWSHelpHeading;
  LIndex: Integer;
begin
  LParent := ABlock.Node.Parent;
  LIndex := LParent.IndexOfChild(ABlock.Node);
  LHeading := TCWSHelpHeading.Create(ALevel);
  LParent.InsertChild(LIndex, LHeading);
  FPending.Add(LHeading, Trim(JoinLines(ABlock.Lines)));
  LParent.DeleteChild(LIndex + 1);
  FStack.Delete(FStack.Count - 1);
end;

function TBlockParser.TryBuildTable(AParagraph: TCWSHelpNode; const ALines: TArray<string>): Boolean;
var
  LHeaderIndex, LRowIndex, LColumn, LInsertAt: Integer;
  LAligns: TArray<TCWSHelpTableAlign>;
  LCells: TArray<string>;
  LTable: TCWSHelpTable;
  LRow: TCWSHelpTableRow;
  LCell: TCWSHelpTableCell;
  LParent: TCWSHelpNode;
  LBefore: TStringBuilder;
begin
  Result := False;
  for LHeaderIndex := 0 to High(ALines) - 1 do
  begin
    if not TryParseDelimiterRow(ALines[LHeaderIndex + 1], LAligns) then
      Continue;
    LCells := SplitTableRow(ALines[LHeaderIndex]);
    if Length(LCells) <> Length(LAligns) then
      Continue;
    if (Pos('|', ALines[LHeaderIndex]) = 0) and (Length(LAligns) > 1) then
      Continue;

    LTable := TCWSHelpTable.Create;
    try
      LTable.Alignments := LAligns;
      for LRowIndex := LHeaderIndex to High(ALines) do
      begin
        if LRowIndex = LHeaderIndex + 1 then
          Continue; // delimiter row
        LCells := SplitTableRow(ALines[LRowIndex]);
        LRow := TCWSHelpTableRow(LTable.AddChild(TCWSHelpTableRow.Create));
        LRow.IsHeader := LRowIndex = LHeaderIndex;
        for LColumn := 0 to High(LAligns) do
        begin
          LCell := TCWSHelpTableCell(LRow.AddChild(TCWSHelpTableCell.Create));
          LCell.Align := LAligns[LColumn];
          if (LColumn <= High(LCells)) and (LCells[LColumn] <> '') then
            FPending.Add(LCell, LCells[LColumn]);
        end;
      end;
    except
      LTable.Walk(
        procedure(const ANode: TCWSHelpNode; var AContinue: Boolean)
        begin
          FPending.Remove(ANode);
        end);
      LTable.Free;
      raise;
    end;

    LParent := AParagraph.Parent;
    LInsertAt := LParent.IndexOfChild(AParagraph);
    if LHeaderIndex = 0 then
    begin
      LParent.InsertChild(LInsertAt, LTable);
      LParent.DeleteChild(LInsertAt + 1);
    end
    else
    begin
      LBefore := TStringBuilder.Create;
      try
        for LRowIndex := 0 to LHeaderIndex - 1 do
        begin
          if LRowIndex > 0 then
            LBefore.Append(#10);
          LBefore.Append(ALines[LRowIndex]);
        end;
        FPending.Add(AParagraph, TrimRightSpaces(LBefore.ToString));
      finally
        LBefore.Free;
      end;
      LParent.InsertChild(LInsertAt + 1, LTable);
    end;
    Exit(True);
  end;
end;

procedure TBlockParser.ConvertCallouts;
const
  KindNames: array[TCWSHelpCalloutKind] of string = ('NOTE', 'TIP', 'IMPORTANT', 'WARNING', 'CAUTION');
var
  LQuotes: TList<TCWSHelpNode>;
  LQuote, LFirst, LParent: TCWSHelpNode;
  LRaw, LFirstLine, LRest, LName: string;
  LBreak, LClose, LIndex: Integer;
  LKind, LCandidate: TCWSHelpCalloutKind;
  LFound: Boolean;
  LCallout: TCWSHelpCallout;
begin
  LQuotes := TList<TCWSHelpNode>.Create;
  try
    FDocument.Walk(
      procedure(const ANode: TCWSHelpNode; var AContinue: Boolean)
      begin
        if ANode is TCWSHelpBlockQuote then
          LQuotes.Add(ANode);
      end);
    for LQuote in LQuotes do
    begin
      LFirst := LQuote.FirstChild;
      if not (LFirst is TCWSHelpParagraph) or not FPending.TryGetValue(LFirst, LRaw) then
        Continue;
      LBreak := Pos(#10, LRaw);
      if LBreak > 0 then
      begin
        LFirstLine := Trim(Copy(LRaw, 1, LBreak - 1));
        LRest := Copy(LRaw, LBreak + 1, MaxInt);
      end
      else
      begin
        LFirstLine := Trim(LRaw);
        LRest := '';
      end;
      if not LFirstLine.StartsWith('[!') then
        Continue;
      LClose := Pos(']', LFirstLine);
      if LClose = 0 then
        Continue;
      LName := UpperCase(Copy(LFirstLine, 3, LClose - 3));
      LFound := False;
      LKind := hckNote;
      for LCandidate := Low(TCWSHelpCalloutKind) to High(TCWSHelpCalloutKind) do
        if KindNames[LCandidate] = LName then
        begin
          LKind := LCandidate;
          LFound := True;
          Break;
        end;
      if not LFound then
        Continue;

      LCallout := TCWSHelpCallout.Create(LKind);
      LCallout.Title := TCWSHelpInlineParser.Unescape(Trim(Copy(LFirstLine, LClose + 1, MaxInt)));
      if Trim(LRest) = '' then
      begin
        FPending.Remove(LFirst);
        LQuote.DeleteChild(0);
      end
      else
        FPending[LFirst] := LRest;
      LCallout.TakeChildrenFrom(LQuote);
      LParent := LQuote.Parent;
      LIndex := LParent.IndexOfChild(LQuote);
      LParent.InsertChild(LIndex, LCallout);
      LParent.DeleteChild(LIndex + 1);
    end;
  finally
    LQuotes.Free;
  end;
end;

procedure TBlockParser.ParseInlines;
var
  LParser: TCWSHelpInlineParser;
  LPair: TPair<TCWSHelpNode, string>;
  LRaw, LId: string;
begin
  LParser := TCWSHelpInlineParser.Create(FReferences);
  try
    for LPair in FPending do
    begin
      LRaw := LPair.Value;
      if LPair.Key is TCWSHelpHeading then
        if ExtractHeadingId(LRaw, LId) then
        begin
          TCWSHelpHeading(LPair.Key).AnchorId := LId;
          TCWSHelpHeading(LPair.Key).HasExplicitId := True;
        end;
      LParser.Parse(LRaw, LPair.Key);
    end;
  finally
    LParser.Free;
  end;
  FPending.Clear;
end;

procedure TBlockParser.AssignHeadingIds;
var
  LHeadings: TList<TCWSHelpHeading>;
  LUsed: TDictionary<string, Boolean>;
  LHeading: TCWSHelpHeading;
  LBase, LId: string;
  LSuffix: Integer;
begin
  LHeadings := TList<TCWSHelpHeading>.Create;
  LUsed := TDictionary<string, Boolean>.Create(TIStringComparer.Ordinal);
  try
    FDocument.Walk(
      procedure(const ANode: TCWSHelpNode; var AContinue: Boolean)
      begin
        if ANode is TCWSHelpHeading then
          LHeadings.Add(TCWSHelpHeading(ANode));
      end);
    for LHeading in LHeadings do
      if LHeading.HasExplicitId then
        LUsed.AddOrSetValue(LHeading.AnchorId, True);
    for LHeading in LHeadings do
    begin
      if LHeading.HasExplicitId then
        Continue;
      LBase := TCWSHelpMarkdownParser.Slugify(LHeading.PlainText);
      LId := LBase;
      LSuffix := 1;
      while LUsed.ContainsKey(LId) do
      begin
        LId := LBase + '-' + IntToStr(LSuffix);
        Inc(LSuffix);
      end;
      LUsed.Add(LId, True);
      LHeading.AnchorId := LId;
    end;
  finally
    LUsed.Free;
    LHeadings.Free;
  end;
end;

{ TCWSHelpMarkdownParser }

function TCWSHelpMarkdownParser.Parse(const AText: string): TCWSHelpDocument;
var
  LParser: TBlockParser;
begin
  LParser := TBlockParser.Create;
  try
    Result := LParser.Run(AText);
  finally
    LParser.Free;
  end;
end;

class function TCWSHelpMarkdownParser.ParseText(const AText: string): TCWSHelpDocument;
var
  LParser: TCWSHelpMarkdownParser;
begin
  LParser := TCWSHelpMarkdownParser.Create;
  try
    Result := LParser.Parse(AText);
  finally
    LParser.Free;
  end;
end;

class function TCWSHelpMarkdownParser.Slugify(const AText: string): string;
var
  LBuilder: TStringBuilder;
  LCh: Char;
  LPendingDash: Boolean;
begin
  LBuilder := TStringBuilder.Create(Length(AText));
  try
    LPendingDash := False;
    for LCh in AText.ToLower do
      if LCh.IsLetterOrDigit or (LCh = '_') then
      begin
        if LPendingDash and (LBuilder.Length > 0) then
          LBuilder.Append('-');
        LPendingDash := False;
        LBuilder.Append(LCh);
      end
      else if (LCh = '-') or LCh.IsWhiteSpace then
        LPendingDash := True;
    Result := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
  if Result = '' then
    Result := 'section';
end;

end.
