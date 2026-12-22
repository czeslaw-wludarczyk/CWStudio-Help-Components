unit CWS.Help.Core.InlineParser;

{ Inline-level Markdown parser (emphasis, code spans, links, images,
  autolinks, entities, breaks). Used by CWS.Help.Core.Parser after the block
  structure has been built. Implements the CommonMark delimiter-run
  algorithm in a pragmatic form. RTL only. }

interface

uses
  System.SysUtils, System.Generics.Collections,
  CWS.Help.Core.Document;

type
  TCWSHelpLinkReference = record
    Url: string;
    Title: string;
  end;

  /// <summary>Link reference definitions keyed by normalised label.</summary>
  TCWSHelpLinkReferences = TDictionary<string, TCWSHelpLinkReference>;

  TCWSHelpInlineParser = class
  private type
    TDelimiter = class
    public
      Node: TCWSHelpText;
      Ch: Char;
      Count: Integer;
      OrigCount: Integer;
      CanOpen: Boolean;
      CanClose: Boolean;
    end;

    TBracket = class
    public
      Node: TCWSHelpText;
      IsImage: Boolean;
      Active: Boolean;
      TextStart: Integer;
      DelimBottom: Integer;
    end;
  private
    FReferences: TCWSHelpLinkReferences;
    FText: string;
    FPos: Integer;
    FContainer: TCWSHelpNode;
    FDelims: TObjectList<TDelimiter>;
    FBrackets: TObjectList<TBracket>;
    procedure AddText(const AText: string);
    procedure AddNode(ANode: TCWSHelpNode);
    procedure SkipLineStartSpaces;
    procedure ParsePlainRun;
    procedure HandleNewline;
    procedure HandleBackslash;
    procedure HandleBackticks;
    procedure HandleDelimiterRun(ACh: Char);
    procedure HandleOpenBracket(AIsImage: Boolean);
    procedure HandleCloseBracket;
    procedure HandleLessThan;
    procedure HandleEntity;
    function TryBareUrl: Boolean;
    function TryParseImageAttributes(AImage: TCWSHelpImage): Boolean;
    function LookupReference(const ALabel: string; out AReference: TCWSHelpLinkReference): Boolean;
    procedure ProcessEmphasis(ABottom: Integer);
    class procedure MergeTextNodes(ANode: TCWSHelpNode); static;
  public
    /// <summary>AReferences is used for reference-style links (not owned).</summary>
    constructor Create(AReferences: TCWSHelpLinkReferences);
    destructor Destroy; override;
    /// <summary>Parses AText and appends the inline nodes to AContainer.</summary>
    procedure Parse(const AText: string; AContainer: TCWSHelpNode);
    /// <summary>Normalises a reference label: trim, collapse whitespace, lower case.</summary>
    class function NormalizeLabel(const ALabel: string): string; static;
    /// <summary>Resolves backslash escapes and character entities.</summary>
    class function Unescape(const AText: string): string; static;
    /// <summary>Tries to parse a link reference definition starting at APos
    /// ("[label]: url 'title'"). On success APos points to the start of the
    /// next line.</summary>
    class function TryParseReferenceDefinition(const AText: string; var APos: Integer;
      out ALabel: string; out AReference: TCWSHelpLinkReference): Boolean; static;
  end;

implementation

uses
  System.Character, System.Math;

const
  SpecialChars: set of AnsiChar = [#10, '\', '`', '*', '_', '~', '[', '!', ']', '<', '&', 'h', 'H'];

type
  TEntity = record
    Name: string;
    Value: Char;
  end;

const
  NamedEntities: array[0..22] of TEntity = (
    (Name: 'amp'; Value: '&'), (Name: 'lt'; Value: '<'), (Name: 'gt'; Value: '>'),
    (Name: 'quot'; Value: '"'), (Name: 'apos'; Value: ''''), (Name: 'nbsp'; Value: #$00A0),
    (Name: 'copy'; Value: #$00A9), (Name: 'reg'; Value: #$00AE), (Name: 'trade'; Value: #$2122),
    (Name: 'hellip'; Value: #$2026), (Name: 'mdash'; Value: #$2014), (Name: 'ndash'; Value: #$2013),
    (Name: 'laquo'; Value: #$00AB), (Name: 'raquo'; Value: #$00BB), (Name: 'euro'; Value: #$20AC),
    (Name: 'deg'; Value: #$00B0), (Name: 'times'; Value: #$00D7), (Name: 'larr'; Value: #$2190),
    (Name: 'rarr'; Value: #$2192), (Name: 'uarr'; Value: #$2191), (Name: 'darr'; Value: #$2193),
    (Name: 'bull'; Value: #$2022), (Name: 'middot'; Value: #$00B7));

function IsAsciiPunctuation(ACh: Char): Boolean;
begin
  Result := CharInSet(ACh, ['!'..'/', ':'..'@', '['..'`', '{'..'~']);
end;

function IsWhitespaceChar(ACh: Char): Boolean;
begin
  Result := CharInSet(ACh, [' ', #9, #10, #11, #12, #13]) or ACh.IsWhiteSpace;
end;

function IsPunctuationChar(ACh: Char): Boolean;
begin
  Result := IsAsciiPunctuation(ACh) or ACh.IsPunctuation or ACh.IsSymbol;
end;

function IsSpecialChar(ACh: Char): Boolean; inline;
begin
  Result := (Ord(ACh) < 128) and (AnsiChar(ACh) in SpecialChars);
end;

/// Decodes an entity at APos (pointing at '&'). On success APos is moved past ';'.
function TryDecodeEntity(const AText: string; var APos: Integer; out AValue: string): Boolean;
var
  LEnd, LCode, LIndex: Integer;
  LName: string;
  LHex: Boolean;
begin
  Result := False;
  LEnd := APos + 1;
  if (LEnd <= Length(AText)) and (AText[LEnd] = '#') then
  begin
    Inc(LEnd);
    LHex := (LEnd <= Length(AText)) and CharInSet(AText[LEnd], ['x', 'X']);
    if LHex then
      Inc(LEnd);
    LIndex := LEnd;
    while (LEnd <= Length(AText)) and (LEnd - LIndex < 7) and
      (CharInSet(AText[LEnd], ['0'..'9']) or (LHex and CharInSet(AText[LEnd], ['a'..'f', 'A'..'F']))) do
      Inc(LEnd);
    if (LEnd = LIndex) or (LEnd > Length(AText)) or (AText[LEnd] <> ';') then
      Exit;
    if LHex then
      LCode := StrToIntDef('$' + Copy(AText, LIndex, LEnd - LIndex), 0)
    else
      LCode := StrToIntDef(Copy(AText, LIndex, LEnd - LIndex), 0);
    if (LCode <= 0) or (LCode > $10FFFF) or ((LCode >= $D800) and (LCode <= $DFFF)) then
      AValue := #$FFFD
    else
      AValue := Char.ConvertFromUtf32(LCode);
    APos := LEnd + 1;
    Exit(True);
  end;
  while (LEnd <= Length(AText)) and (LEnd - APos <= 32) and
    CharInSet(AText[LEnd], ['a'..'z', 'A'..'Z', '0'..'9']) do
    Inc(LEnd);
  if (LEnd > Length(AText)) or (AText[LEnd] <> ';') or (LEnd = APos + 1) then
    Exit;
  LName := Copy(AText, APos + 1, LEnd - APos - 1);
  for LIndex := Low(NamedEntities) to High(NamedEntities) do
    if NamedEntities[LIndex].Name = LName then
    begin
      AValue := NamedEntities[LIndex].Value;
      APos := LEnd + 1;
      Exit(True);
    end;
end;

procedure SkipWhitespace(const AText: string; var APos: Integer);
begin
  while (APos <= Length(AText)) and CharInSet(AText[APos], [' ', #9, #10]) do
    Inc(APos);
end;

procedure SkipSpaces(const AText: string; var APos: Integer);
begin
  while (APos <= Length(AText)) and CharInSet(AText[APos], [' ', #9]) do
    Inc(APos);
end;

function ParseLinkDestination(const AText: string; var APos: Integer; out ADest: string): Boolean;
var
  LEnd, LDepth: Integer;
  LCh: Char;
begin
  Result := False;
  if APos > Length(AText) then
    Exit;
  if AText[APos] = '<' then
  begin
    LEnd := APos + 1;
    while (LEnd <= Length(AText)) and not CharInSet(AText[LEnd], ['>', '<', #10]) do
    begin
      if (AText[LEnd] = '\') and (LEnd < Length(AText)) then
        Inc(LEnd);
      Inc(LEnd);
    end;
    if (LEnd > Length(AText)) or (AText[LEnd] <> '>') then
      Exit;
    ADest := TCWSHelpInlineParser.Unescape(Copy(AText, APos + 1, LEnd - APos - 1));
    APos := LEnd + 1;
    Exit(True);
  end;
  LEnd := APos;
  LDepth := 0;
  while LEnd <= Length(AText) do
  begin
    LCh := AText[LEnd];
    if (LCh = '\') and (LEnd < Length(AText)) and IsAsciiPunctuation(AText[LEnd + 1]) then
    begin
      Inc(LEnd, 2);
      Continue;
    end;
    if LCh <= ' ' then
      Break;
    if LCh = '(' then
      Inc(LDepth)
    else if LCh = ')' then
    begin
      if LDepth = 0 then
        Break;
      Dec(LDepth);
    end;
    Inc(LEnd);
  end;
  if (LEnd = APos) or (LDepth <> 0) then
    Exit;
  ADest := TCWSHelpInlineParser.Unescape(Copy(AText, APos, LEnd - APos));
  APos := LEnd;
  Result := True;
end;

function ParseLinkTitle(const AText: string; var APos: Integer; out ATitle: string): Boolean;
var
  LClose: Char;
  LEnd: Integer;
begin
  Result := False;
  if APos > Length(AText) then
    Exit;
  case AText[APos] of
    '"': LClose := '"';
    '''': LClose := '''';
    '(': LClose := ')';
  else
    Exit;
  end;
  LEnd := APos + 1;
  while (LEnd <= Length(AText)) and (AText[LEnd] <> LClose) do
  begin
    if (AText[LEnd] = '\') and (LEnd < Length(AText)) then
      Inc(LEnd)
    else if (AText[LEnd] = #10) and (LEnd < Length(AText)) and (AText[LEnd + 1] = #10) then
      Exit; // a blank line ends the title attempt
    Inc(LEnd);
  end;
  if LEnd > Length(AText) then
    Exit;
  ATitle := TCWSHelpInlineParser.Unescape(Copy(AText, APos + 1, LEnd - APos - 1));
  APos := LEnd + 1;
  Result := True;
end;

{ TCWSHelpInlineParser }

constructor TCWSHelpInlineParser.Create(AReferences: TCWSHelpLinkReferences);
begin
  inherited Create;
  FReferences := AReferences;
  FDelims := TObjectList<TDelimiter>.Create(True);
  FBrackets := TObjectList<TBracket>.Create(True);
end;

destructor TCWSHelpInlineParser.Destroy;
begin
  FBrackets.Free;
  FDelims.Free;
  inherited;
end;

class function TCWSHelpInlineParser.NormalizeLabel(const ALabel: string): string;
var
  LBuilder: TStringBuilder;
  LCh: Char;
  LPendingSpace: Boolean;
begin
  LBuilder := TStringBuilder.Create(Length(ALabel));
  try
    LPendingSpace := False;
    for LCh in ALabel do
      if IsWhitespaceChar(LCh) then
        LPendingSpace := LBuilder.Length > 0
      else
      begin
        if LPendingSpace then
          LBuilder.Append(' ');
        LPendingSpace := False;
        LBuilder.Append(LCh);
      end;
    Result := LBuilder.ToString.ToLower;
  finally
    LBuilder.Free;
  end;
end;

class function TCWSHelpInlineParser.Unescape(const AText: string): string;
var
  LBuilder: TStringBuilder;
  LPos: Integer;
  LValue: string;
begin
  if (Pos('\', AText) = 0) and (Pos('&', AText) = 0) then
    Exit(AText);
  LBuilder := TStringBuilder.Create(Length(AText));
  try
    LPos := 1;
    while LPos <= Length(AText) do
    begin
      if (AText[LPos] = '\') and (LPos < Length(AText)) and IsAsciiPunctuation(AText[LPos + 1]) then
      begin
        LBuilder.Append(AText[LPos + 1]);
        Inc(LPos, 2);
      end
      else if (AText[LPos] = '&') and TryDecodeEntity(AText, LPos, LValue) then
        LBuilder.Append(LValue)
      else
      begin
        LBuilder.Append(AText[LPos]);
        Inc(LPos);
      end;
    end;
    Result := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
end;

class function TCWSHelpInlineParser.TryParseReferenceDefinition(const AText: string;
  var APos: Integer; out ALabel: string; out AReference: TCWSHelpLinkReference): Boolean;
var
  LPos, LEnd, LIndent, LAfterDest, LTitlePos: Integer;
  LDest, LTitle: string;
  LHadSpace, LTitleOk: Boolean;
begin
  Result := False;
  LPos := APos;
  LIndent := 0;
  while (LPos <= Length(AText)) and (AText[LPos] = ' ') and (LIndent < 3) do
  begin
    Inc(LPos);
    Inc(LIndent);
  end;
  if (LPos > Length(AText)) or (AText[LPos] <> '[') then
    Exit;
  LEnd := LPos + 1;
  while (LEnd <= Length(AText)) and (AText[LEnd] <> ']') do
  begin
    if AText[LEnd] = '[' then
      Exit;
    if (AText[LEnd] = '\') and (LEnd < Length(AText)) then
      Inc(LEnd);
    Inc(LEnd);
  end;
  if LEnd > Length(AText) then
    Exit;
  ALabel := Copy(AText, LPos + 1, LEnd - LPos - 1);
  if (Trim(ALabel) = '') or (Length(ALabel) > 999) then
    Exit;
  LPos := LEnd + 1;
  if (LPos > Length(AText)) or (AText[LPos] <> ':') then
    Exit;
  Inc(LPos);
  SkipSpaces(AText, LPos);
  if (LPos <= Length(AText)) and (AText[LPos] = #10) then
  begin
    Inc(LPos);
    SkipSpaces(AText, LPos);
  end;
  if not ParseLinkDestination(AText, LPos, LDest) then
    Exit;
  LAfterDest := LPos;

  // Optional title, possibly on the next line.
  LTitleOk := False;
  LTitlePos := LPos;
  SkipSpaces(AText, LTitlePos);
  LHadSpace := LTitlePos > LPos;
  if (LTitlePos <= Length(AText)) and (AText[LTitlePos] = #10) then
  begin
    Inc(LTitlePos);
    SkipSpaces(AText, LTitlePos);
    LHadSpace := True;
  end;
  if LHadSpace and ParseLinkTitle(AText, LTitlePos, LTitle) then
  begin
    SkipSpaces(AText, LTitlePos);
    if (LTitlePos > Length(AText)) or (AText[LTitlePos] = #10) then
    begin
      LTitleOk := True;
      LPos := LTitlePos;
    end;
  end;
  if not LTitleOk then
  begin
    LTitle := '';
    LPos := LAfterDest;
    SkipSpaces(AText, LPos);
    if (LPos <= Length(AText)) and (AText[LPos] <> #10) then
      Exit;
  end;
  if (LPos <= Length(AText)) and (AText[LPos] = #10) then
    Inc(LPos);
  AReference.Url := LDest;
  AReference.Title := LTitle;
  APos := LPos;
  Result := True;
end;

function TCWSHelpInlineParser.LookupReference(const ALabel: string;
  out AReference: TCWSHelpLinkReference): Boolean;
begin
  Result := (FReferences <> nil) and (Trim(ALabel) <> '') and
    FReferences.TryGetValue(NormalizeLabel(ALabel), AReference);
end;

procedure TCWSHelpInlineParser.AddText(const AText: string);
begin
  if AText <> '' then
    FContainer.AddChild(TCWSHelpText.Create(AText));
end;

procedure TCWSHelpInlineParser.AddNode(ANode: TCWSHelpNode);
begin
  FContainer.AddChild(ANode);
end;

procedure TCWSHelpInlineParser.SkipLineStartSpaces;
begin
  while (FPos <= Length(FText)) and (FText[FPos] = ' ') do
    Inc(FPos);
end;

procedure TCWSHelpInlineParser.Parse(const AText: string; AContainer: TCWSHelpNode);
var
  LCh: Char;
begin
  FText := AText;
  FPos := 1;
  FContainer := AContainer;
  FDelims.Clear;
  FBrackets.Clear;
  while FPos <= Length(FText) do
  begin
    LCh := FText[FPos];
    case LCh of
      #10: HandleNewline;
      '\': HandleBackslash;
      '`': HandleBackticks;
      '*', '_', '~': HandleDelimiterRun(LCh);
      '[': HandleOpenBracket(False);
      '!':
        if (FPos < Length(FText)) and (FText[FPos + 1] = '[') then
          HandleOpenBracket(True)
        else
        begin
          AddText('!');
          Inc(FPos);
        end;
      ']': HandleCloseBracket;
      '<': HandleLessThan;
      '&': HandleEntity;
      'h', 'H':
        if not TryBareUrl then
          ParsePlainRun;
    else
      ParsePlainRun;
    end;
  end;
  ProcessEmphasis(0);
  FDelims.Clear;
  FBrackets.Clear;
  MergeTextNodes(AContainer);
  FContainer := nil;
  FText := '';
end;

procedure TCWSHelpInlineParser.ParsePlainRun;
var
  LStart: Integer;
begin
  LStart := FPos;
  Inc(FPos); // the first char is always consumed
  while (FPos <= Length(FText)) and not IsSpecialChar(FText[FPos]) do
    Inc(FPos);
  AddText(Copy(FText, LStart, FPos - LStart));
end;

procedure TCWSHelpInlineParser.HandleNewline;
var
  LLast: TCWSHelpNode;
  LText: string;
  LSpaces: Integer;
  LHard: Boolean;
begin
  LHard := False;
  LLast := FContainer.LastChild;
  if LLast is TCWSHelpText then
  begin
    LText := TCWSHelpText(LLast).Text;
    LSpaces := 0;
    while (LSpaces < Length(LText)) and (LText[Length(LText) - LSpaces] = ' ') do
      Inc(LSpaces);
    LHard := LSpaces >= 2;
    if LSpaces > 0 then
    begin
      LText := Copy(LText, 1, Length(LText) - LSpaces);
      if LText = '' then
        FContainer.DeleteChild(FContainer.ChildCount - 1)
      else
        TCWSHelpText(LLast).Text := LText;
    end;
  end;
  if LHard then
    AddNode(TCWSHelpLineBreak.Create)
  else
    AddNode(TCWSHelpSoftBreak.Create);
  Inc(FPos);
  SkipLineStartSpaces;
end;

procedure TCWSHelpInlineParser.HandleBackslash;
begin
  if (FPos < Length(FText)) and (FText[FPos + 1] = #10) then
  begin
    AddNode(TCWSHelpLineBreak.Create);
    Inc(FPos, 2);
    SkipLineStartSpaces;
  end
  else if (FPos < Length(FText)) and IsAsciiPunctuation(FText[FPos + 1]) then
  begin
    AddText(FText[FPos + 1]);
    Inc(FPos, 2);
  end
  else
  begin
    AddText('\');
    Inc(FPos);
  end;
end;

procedure TCWSHelpInlineParser.HandleBackticks;
var
  LStart, LCount, LScan, LRun: Integer;
  LCode: string;
begin
  LStart := FPos;
  while (FPos <= Length(FText)) and (FText[FPos] = '`') do
    Inc(FPos);
  LCount := FPos - LStart;
  LScan := FPos;
  while LScan <= Length(FText) do
  begin
    if FText[LScan] = '`' then
    begin
      LRun := LScan;
      while (LRun <= Length(FText)) and (FText[LRun] = '`') do
        Inc(LRun);
      if LRun - LScan = LCount then
      begin
        LCode := Copy(FText, FPos, LScan - FPos).Replace(#10, ' ');
        if (Length(LCode) >= 2) and (LCode[1] = ' ') and (LCode[Length(LCode)] = ' ') and
          (Trim(LCode) <> '') then
          LCode := Copy(LCode, 2, Length(LCode) - 2);
        AddNode(TCWSHelpInlineCode.Create(LCode));
        FPos := LRun;
        Exit;
      end;
      LScan := LRun;
    end
    else
      Inc(LScan);
  end;
  AddText(StringOfChar('`', LCount));
end;

procedure TCWSHelpInlineParser.HandleDelimiterRun(ACh: Char);
var
  LStart, LCount: Integer;
  LBefore, LAfter: Char;
  LBeforeSpace, LAfterSpace, LBeforePunct, LAfterPunct: Boolean;
  LLeftFlanking, LRightFlanking, LCanOpen, LCanClose: Boolean;
  LNode: TCWSHelpText;
  LDelimiter: TDelimiter;
begin
  LStart := FPos;
  while (FPos <= Length(FText)) and (FText[FPos] = ACh) do
    Inc(FPos);
  LCount := FPos - LStart;
  if LStart > 1 then
    LBefore := FText[LStart - 1]
  else
    LBefore := #10;
  if FPos <= Length(FText) then
    LAfter := FText[FPos]
  else
    LAfter := #10;
  LBeforeSpace := IsWhitespaceChar(LBefore);
  LAfterSpace := IsWhitespaceChar(LAfter);
  LBeforePunct := IsPunctuationChar(LBefore);
  LAfterPunct := IsPunctuationChar(LAfter);
  LLeftFlanking := not LAfterSpace and (not LAfterPunct or LBeforeSpace or LBeforePunct);
  LRightFlanking := not LBeforeSpace and (not LBeforePunct or LAfterSpace or LAfterPunct);
  if ACh = '_' then
  begin
    LCanOpen := LLeftFlanking and (not LRightFlanking or LBeforePunct);
    LCanClose := LRightFlanking and (not LLeftFlanking or LAfterPunct);
  end
  else
  begin
    LCanOpen := LLeftFlanking;
    LCanClose := LRightFlanking;
  end;

  LNode := TCWSHelpText.Create(StringOfChar(ACh, LCount));
  AddNode(LNode);
  if (ACh = '~') and (LCount <> 2) then
    Exit; // only "~~" is a strikethrough delimiter
  if LCanOpen or LCanClose then
  begin
    LDelimiter := TDelimiter.Create;
    LDelimiter.Node := LNode;
    LDelimiter.Ch := ACh;
    LDelimiter.Count := LCount;
    LDelimiter.OrigCount := LCount;
    LDelimiter.CanOpen := LCanOpen;
    LDelimiter.CanClose := LCanClose;
    FDelims.Add(LDelimiter);
  end;
end;

procedure TCWSHelpInlineParser.HandleOpenBracket(AIsImage: Boolean);
var
  LBracket: TBracket;
  LNode: TCWSHelpText;
begin
  if AIsImage then
    LNode := TCWSHelpText.Create('![')
  else
    LNode := TCWSHelpText.Create('[');
  AddNode(LNode);
  Inc(FPos, Length(LNode.Text));
  LBracket := TBracket.Create;
  LBracket.Node := LNode;
  LBracket.IsImage := AIsImage;
  LBracket.Active := True;
  LBracket.TextStart := FPos;
  LBracket.DelimBottom := FDelims.Count;
  FBrackets.Add(LBracket);
end;

procedure TCWSHelpInlineParser.HandleCloseBracket;
var
  LOpener: TBracket;
  LClosePos, LSavePos, LLabelEnd, LIndex, LOpenerIndex: Integer;
  LDest, LTitle, LLabel: string;
  LMatched: Boolean;
  LReference: TCWSHelpLinkReference;
  LResult: TCWSHelpNode;
  LImage: TCWSHelpImage;
begin
  LClosePos := FPos;
  Inc(FPos);
  if FBrackets.Count = 0 then
  begin
    AddText(']');
    Exit;
  end;
  LOpener := FBrackets.Last;
  if not LOpener.Active then
  begin
    FBrackets.Delete(FBrackets.Count - 1);
    AddText(']');
    Exit;
  end;

  LMatched := False;
  LSavePos := FPos;
  LTitle := '';
  // Inline link: [text](dest "title")
  if (FPos <= Length(FText)) and (FText[FPos] = '(') then
  begin
    Inc(FPos);
    SkipWhitespace(FText, FPos);
    if (FPos <= Length(FText)) and (FText[FPos] = ')') then
    begin
      LDest := '';
      Inc(FPos);
      LMatched := True;
    end
    else if ParseLinkDestination(FText, FPos, LDest) then
    begin
      LIndex := FPos;
      SkipWhitespace(FText, FPos);
      if (FPos > LIndex) and (FPos <= Length(FText)) and CharInSet(FText[FPos], ['"', '''', '(']) then
        if not ParseLinkTitle(FText, FPos, LTitle) then
          FPos := Length(FText) + 1; // forces failure below
      SkipWhitespace(FText, FPos);
      if (FPos <= Length(FText)) and (FText[FPos] = ')') then
      begin
        Inc(FPos);
        LMatched := True;
      end;
    end;
    if not LMatched then
      FPos := LSavePos;
  end;

  // Reference link: [text][label], [text][] or [text]
  if not LMatched then
  begin
    LLabel := Copy(FText, LOpener.TextStart, LClosePos - LOpener.TextStart);
    if (FPos <= Length(FText)) and (FText[FPos] = '[') then
    begin
      LLabelEnd := FPos + 1;
      while (LLabelEnd <= Length(FText)) and not CharInSet(FText[LLabelEnd], ['[', ']']) do
      begin
        if (FText[LLabelEnd] = '\') and (LLabelEnd < Length(FText)) then
          Inc(LLabelEnd);
        Inc(LLabelEnd);
      end;
      if (LLabelEnd <= Length(FText)) and (FText[LLabelEnd] = ']') then
      begin
        if LLabelEnd > FPos + 1 then
          LLabel := Copy(FText, FPos + 1, LLabelEnd - FPos - 1);
        if LookupReference(LLabel, LReference) then
        begin
          FPos := LLabelEnd + 1;
          LMatched := True;
        end
        else
          LLabel := ''; // full reference not found: not a link
      end
      else if LookupReference(LLabel, LReference) then
        LMatched := True;
    end
    else if LookupReference(LLabel, LReference) then
      LMatched := True;
    if LMatched then
    begin
      LDest := LReference.Url;
      LTitle := LReference.Title;
    end;
  end;

  if not LMatched then
  begin
    FBrackets.Delete(FBrackets.Count - 1);
    FPos := LSavePos;
    AddText(']');
    Exit;
  end;

  if LOpener.IsImage then
    LResult := TCWSHelpImage.Create(LDest, '', LTitle)
  else
    LResult := TCWSHelpLink.Create(LDest, LTitle);
  try
    LOpenerIndex := FContainer.IndexOfChild(LOpener.Node);
    while FContainer.ChildCount > LOpenerIndex + 1 do
      LResult.AddChild(FContainer.ExtractChild(LOpenerIndex + 1));
    ProcessEmphasis(LOpener.DelimBottom);
    FContainer.DeleteChild(LOpenerIndex);
  except
    LResult.Free;
    raise;
  end;
  AddNode(LResult);
  FBrackets.Delete(FBrackets.Count - 1);

  if LResult is TCWSHelpImage then
  begin
    LImage := TCWSHelpImage(LResult);
    MergeTextNodes(LImage);
    // TCWSHelpImage.PlainText returns Alt, so collect the children's text.
    LLabel := '';
    for LIndex := 0 to LImage.ChildCount - 1 do
      LLabel := LLabel + LImage.Children[LIndex].PlainText;
    LImage.Alt := LLabel;
    LImage.ClearChildren;
    if (FPos <= Length(FText)) and (FText[FPos] = '{') then
      TryParseImageAttributes(LImage);
  end
  else
    // Links may not contain other links: deactivate earlier link openers.
    for LIndex := 0 to FBrackets.Count - 1 do
      if not FBrackets[LIndex].IsImage then
        FBrackets[LIndex].Active := False;
end;

function TCWSHelpInlineParser.TryParseImageAttributes(AImage: TCWSHelpImage): Boolean;
var
  LEnd: Integer;
  LToken, LKey, LValue: string;
  LTokens: TArray<string>;
  LEquals: Integer;
  LNumber: Double;
begin
  LEnd := FPos + 1;
  while (LEnd <= Length(FText)) and not CharInSet(FText[LEnd], ['}', #10, '{']) do
    Inc(LEnd);
  if (LEnd > Length(FText)) or (FText[LEnd] <> '}') then
    Exit(False);
  LTokens := Copy(FText, FPos + 1, LEnd - FPos - 1).Split([' ', #9], TStringSplitOptions.ExcludeEmpty);
  for LToken in LTokens do
  begin
    LEquals := Pos('=', LToken);
    if LEquals = 0 then
      Continue;
    LKey := LowerCase(Copy(LToken, 1, LEquals - 1));
    LValue := Copy(LToken, LEquals + 1, MaxInt).DeQuotedString('"');
    if LValue.EndsWith('px', True) then
      LValue := Copy(LValue, 1, Length(LValue) - 2);
    if not TryStrToFloat(LValue, LNumber, TFormatSettings.Invariant) or (LNumber <= 0) then
      Continue;
    if LKey = 'width' then
      AImage.Width := LNumber
    else if LKey = 'height' then
      AImage.Height := LNumber;
  end;
  FPos := LEnd + 1;
  Result := True;
end;

procedure TCWSHelpInlineParser.HandleLessThan;
var
  LEnd, LScheme, LAt, LIndex: Integer;
  LContent: string;
  LIsUri, LIsEmail: Boolean;
  LLink: TCWSHelpLink;
begin
  // <br>, <br/>, <br /> become hard line breaks.
  if SameText(Copy(FText, FPos, 3), '<br') then
  begin
    LEnd := FPos + 3;
    SkipSpaces(FText, LEnd);
    if (LEnd <= Length(FText)) and (FText[LEnd] = '/') then
      Inc(LEnd);
    if (LEnd <= Length(FText)) and (FText[LEnd] = '>') then
    begin
      AddNode(TCWSHelpLineBreak.Create);
      FPos := LEnd + 1;
      Exit;
    end;
  end;

  LEnd := FPos + 1;
  while (LEnd <= Length(FText)) and (FText[LEnd] > ' ') and not CharInSet(FText[LEnd], ['<', '>']) do
    Inc(LEnd);
  if (LEnd <= Length(FText)) and (FText[LEnd] = '>') and (LEnd > FPos + 1) then
  begin
    LContent := Copy(FText, FPos + 1, LEnd - FPos - 1);
    // URI autolink: scheme of 2..32 chars followed by ':'
    LScheme := Pos(':', LContent);
    LIsUri := (LScheme >= 3) and (LScheme <= 33) and CharInSet(LContent[1], ['a'..'z', 'A'..'Z']);
    if LIsUri then
      for LIndex := 2 to LScheme - 1 do
        if not CharInSet(LContent[LIndex], ['a'..'z', 'A'..'Z', '0'..'9', '+', '.', '-']) then
        begin
          LIsUri := False;
          Break;
        end;
    LAt := Pos('@', LContent);
    LIsEmail := not LIsUri and (LAt > 1) and (LAt < Length(LContent)) and
      (Pos('.', Copy(LContent, LAt + 1, MaxInt)) > 0) and (Pos('\', LContent) = 0);
    if LIsUri or LIsEmail then
    begin
      if LIsEmail then
        LLink := TCWSHelpLink.Create('mailto:' + LContent, '')
      else
        LLink := TCWSHelpLink.Create(LContent, '');
      LLink.AddChild(TCWSHelpText.Create(LContent));
      AddNode(LLink);
      FPos := LEnd + 1;
      Exit;
    end;
  end;
  // Any other HTML is rendered as literal text.
  AddText('<');
  Inc(FPos);
end;

procedure TCWSHelpInlineParser.HandleEntity;
var
  LValue: string;
begin
  if TryDecodeEntity(FText, FPos, LValue) then
    AddText(LValue)
  else
  begin
    AddText('&');
    Inc(FPos);
  end;
end;

function TCWSHelpInlineParser.TryBareUrl: Boolean;
var
  LEnd, LIndex, LOpen, LClose, LPrefix: Integer;
  LUrl: string;
  LLink: TCWSHelpLink;
  LTrimmed: Boolean;
begin
  Result := False;
  if (FPos > 1) and (FText[FPos - 1].IsLetterOrDigit or (FText[FPos - 1] = '/')) then
    Exit;
  if SameText(Copy(FText, FPos, 8), 'https://') then
    LPrefix := 8
  else if SameText(Copy(FText, FPos, 7), 'http://') then
    LPrefix := 7
  else
    Exit;
  // No autolinks inside link text.
  for LIndex := 0 to FBrackets.Count - 1 do
    if not FBrackets[LIndex].IsImage then
      Exit;
  LEnd := FPos + LPrefix;
  while (LEnd <= Length(FText)) and not IsWhitespaceChar(FText[LEnd]) and (FText[LEnd] <> '<') do
    Inc(LEnd);
  LUrl := Copy(FText, FPos, LEnd - FPos);
  repeat
    LTrimmed := False;
    if (Length(LUrl) > LPrefix) and CharInSet(LUrl[Length(LUrl)],
      ['.', ',', ':', ';', '!', '?', '"', '''', '*', '_', '~']) then
    begin
      SetLength(LUrl, Length(LUrl) - 1);
      LTrimmed := True;
    end
    else if (Length(LUrl) > LPrefix) and (LUrl[Length(LUrl)] = ')') then
    begin
      LOpen := 0;
      LClose := 0;
      for LIndex := 1 to Length(LUrl) do
        if LUrl[LIndex] = '(' then
          Inc(LOpen)
        else if LUrl[LIndex] = ')' then
          Inc(LClose);
      if LClose > LOpen then
      begin
        SetLength(LUrl, Length(LUrl) - 1);
        LTrimmed := True;
      end;
    end;
  until not LTrimmed;
  if Length(LUrl) <= LPrefix then
    Exit;
  LLink := TCWSHelpLink.Create(LUrl, '');
  LLink.AddChild(TCWSHelpText.Create(LUrl));
  AddNode(LLink);
  Inc(FPos, Length(LUrl));
  Result := True;
end;

procedure TCWSHelpInlineParser.ProcessEmphasis(ABottom: Integer);
var
  LCloserIndex, LOpenerIndex, LUse, LIndex, LOpenerPos, LCloserPos: Integer;
  LCloser, LOpener: TDelimiter;
  LFound: Boolean;
  LParent, LWrapper: TCWSHelpNode;
  LOpenerNode, LCloserNode: TCWSHelpText;
begin
  LCloserIndex := ABottom;
  while LCloserIndex < FDelims.Count do
  begin
    LCloser := FDelims[LCloserIndex];
    if not LCloser.CanClose then
    begin
      Inc(LCloserIndex);
      Continue;
    end;

    LFound := False;
    LOpenerIndex := LCloserIndex - 1;
    while LOpenerIndex >= ABottom do
    begin
      LOpener := FDelims[LOpenerIndex];
      if (LOpener.Ch = LCloser.Ch) and LOpener.CanOpen then
      begin
        if LOpener.Ch = '~' then
          LFound := LOpener.Count = LCloser.Count
        else
          // "Rule of 3" from the CommonMark spec.
          LFound := not ((LOpener.CanClose or LCloser.CanOpen) and
            ((LOpener.OrigCount + LCloser.OrigCount) mod 3 = 0) and
            not ((LOpener.OrigCount mod 3 = 0) and (LCloser.OrigCount mod 3 = 0)));
        if LFound then
          Break;
      end;
      Dec(LOpenerIndex);
    end;

    if not LFound then
    begin
      if not LCloser.CanOpen then
        FDelims.Delete(LCloserIndex)
      else
        Inc(LCloserIndex);
      Continue;
    end;

    LOpener := FDelims[LOpenerIndex];
    if LOpener.Ch = '~' then
      LUse := LOpener.Count
    else if (LOpener.Count >= 2) and (LCloser.Count >= 2) then
      LUse := 2
    else
      LUse := 1;
    Dec(LOpener.Count, LUse);
    Dec(LCloser.Count, LUse);
    LOpenerNode := LOpener.Node;
    LCloserNode := LCloser.Node;
    LOpenerNode.Text := StringOfChar(LOpener.Ch, LOpener.Count);
    LCloserNode.Text := StringOfChar(LCloser.Ch, LCloser.Count);

    if LOpener.Ch = '~' then
      LWrapper := TCWSHelpStrikethrough.Create
    else if LUse = 2 then
      LWrapper := TCWSHelpStrong.Create
    else
      LWrapper := TCWSHelpEmphasis.Create;
    LParent := LOpenerNode.Parent;
    LOpenerPos := LParent.IndexOfChild(LOpenerNode);
    LCloserPos := LParent.IndexOfChild(LCloserNode);
    for LIndex := LOpenerPos + 1 to LCloserPos - 1 do
      LWrapper.AddChild(LParent.ExtractChild(LOpenerPos + 1));
    LParent.InsertChild(LOpenerPos + 1, LWrapper);

    for LIndex := LCloserIndex - 1 downto LOpenerIndex + 1 do
      FDelims.Delete(LIndex);
    LCloserIndex := LOpenerIndex + 1;

    if LOpener.Count = 0 then
    begin
      FDelims.Delete(LOpenerIndex);
      LParent.DeleteChild(LParent.IndexOfChild(LOpenerNode));
      Dec(LCloserIndex);
    end;
    if LCloser.Count = 0 then
    begin
      FDelims.Delete(LCloserIndex);
      LParent.DeleteChild(LParent.IndexOfChild(LCloserNode));
    end;
  end;
  while FDelims.Count > ABottom do
    FDelims.Delete(FDelims.Count - 1);
end;

class procedure TCWSHelpInlineParser.MergeTextNodes(ANode: TCWSHelpNode);
var
  LIndex: Integer;
  LChild, LPrevious: TCWSHelpNode;
begin
  LIndex := ANode.ChildCount - 1;
  while LIndex >= 0 do
  begin
    LChild := ANode.Children[LIndex];
    if LChild is TCWSHelpText then
    begin
      if TCWSHelpText(LChild).Text = '' then
        ANode.DeleteChild(LIndex)
      else if LIndex > 0 then
      begin
        LPrevious := ANode.Children[LIndex - 1];
        if LPrevious is TCWSHelpText then
        begin
          TCWSHelpText(LPrevious).Text := TCWSHelpText(LPrevious).Text + TCWSHelpText(LChild).Text;
          ANode.DeleteChild(LIndex);
        end;
      end;
    end
    else
      MergeTextNodes(LChild);
    Dec(LIndex);
  end;
end;

end.
