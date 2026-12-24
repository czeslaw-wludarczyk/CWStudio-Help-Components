unit CWS.HelpEditor.Links;

{ Changes the targets of links and images in Markdown text. The parser does not say
  where a link is in the text, so the possible places are replaced by markers first:
  a place whose marker comes back from the parser as a target is a link, one in a code
  block, a code span or behind a backslash is not. The result is parsed again and must
  differ from the old text in the wanted targets only. No UI. }

interface

uses
  CWS.HelpEditor.Markdown;

type
  /// <summary>The part of AUrl to replace; False = the target stays.</summary>
  TCWSHelpUrlFunc = reference to function(const AUrl: string; AIsImage: Boolean;
    out AChange: TCWSHelpReplacement): Boolean;

  TCWSHelpLinkState = (
    hlsNone,    // no target has to change
    hlsChanged,
    hlsFailed); // some target cannot be changed without changing something else

  TCWSHelpLinks = class
  public
    /// <summary>AReplacements give the new text, ACount is the number of links and
    /// images that change (a reference definition without a link counts as one).</summary>
    class function Update(const AText: string; const AFunc: TCWSHelpUrlFunc;
      out AReplacements: TArray<TCWSHelpReplacement>; out ACount: Integer):
      TCWSHelpLinkState; static;
    /// <summary>Path of AFile seen from the folder ADir, both from the root of the help
    /// with '/' separators.</summary>
    class function RelativePath(const ADir, AFile: string): string; static;
  end;

implementation

uses
  System.SysUtils, System.Generics.Collections,
  CWS.Help.Core.Document, CWS.Help.Core.Parser, CWS.Help.Core.InlineParser;

type
  TPlaceForm = (pfBare, pfAngle, pfAuto);

  /// <summary>A place in the text that may be the target of a link.</summary>
  TPlace = record
    Start: Integer; // from 0, without angle brackets
    Count: Integer;
    Form: TPlaceForm;
    IsDefinition: Boolean;
    Url: string;
    IsLink: Boolean;
    IsImage: Boolean;
    function Raw(const AText: string): string;
  end;

  TNodeAccess = class(TCWSHelpNode);

  TUpdater = record
  private
    FText: string;
    FFunc: TCWSHelpUrlFunc;
    FPlaces: TArray<TPlace>;
    FMarker: string;
    FCount: Integer;
    procedure FindPlaces;
    procedure AddPlace(var APos: Integer; AForm: TPlaceForm; AIsDefinition: Boolean);
    function MarkerOf(AIndex: Integer): string;
    procedure TestPlaces;
    function NewTarget(const APlace: TPlace; const AChange: TCWSHelpReplacement;
      out AReplacement: TCWSHelpReplacement): Boolean;
    function BuildReplacements(out AReplacements: TArray<TCWSHelpReplacement>): Boolean;
    function NewUrl(const AUrl: string; AIsImage: Boolean): string;
    function Same(AOld, ANew: TCWSHelpNode): Boolean;
  end;

function TPlace.Raw(const AText: string): string;
begin
  Result := AText.Substring(Start, Count);
end;

{ TUpdater }

/// <summary>Skips white space and line ends, and the marks of a quote behind them.</summary>
procedure SkipToTarget(const AText: string; var APos: Integer);
var
  LNewLine: Boolean;
begin
  LNewLine := False;
  while (APos <= Length(AText)) and (CharInSet(AText[APos], [' ', #9, #10]) or
    (LNewLine and (AText[APos] = '>'))) do
  begin
    LNewLine := LNewLine or (AText[APos] = #10);
    Inc(APos);
  end;
end;

/// <summary>Reads a destination as the parser does; APos goes behind it.</summary>
procedure TUpdater.AddPlace(var APos: Integer; AForm: TPlaceForm; AIsDefinition: Boolean);
var
  LPlace: TPlace;
  LEnd, LDepth: Integer;
  LChange: TCWSHelpReplacement;
begin
  LPlace := Default(TPlace);
  LPlace.Form := AForm;
  LPlace.IsDefinition := AIsDefinition;
  if AForm <> pfBare then
    Inc(APos); // the bracket
  LPlace.Start := APos - 1;
  LEnd := APos;
  LDepth := 0;
  while LEnd <= Length(FText) do
  begin
    if (FText[LEnd] = '\') and (LEnd < Length(FText)) and (AForm <> pfAuto) and
      (TCWSHelpInlineParser.Unescape(FText.Substring(LEnd - 1, 2)).Length = 1) then
    begin
      Inc(LEnd, 2);
      Continue;
    end;
    case FText[LEnd] of
      #10: Break;
      ' ', #9:
        if AForm <> pfAngle then
          Break;
      '<', '>':
        if AForm <> pfBare then
          Break;
      '(':
        Inc(LDepth);
      ')':
        if (AForm = pfBare) and (LDepth = 0) then
          Break
        else
          Dec(LDepth);
    end;
    Inc(LEnd);
  end;
  LPlace.Count := LEnd - APos;
  if LPlace.Count = 0 then
    Exit;
  if (AForm <> pfBare) and ((LEnd > Length(FText)) or (FText[LEnd] <> '>')) then
    Exit;
  APos := LEnd;
  LPlace.Url := LPlace.Raw(FText);
  if AForm <> pfAuto then
    LPlace.Url := TCWSHelpInlineParser.Unescape(LPlace.Url)
  else if TCWSHelpLinkTarget.Parse(LPlace.Url).Scheme = '' then
    Exit; // <br>
  if FFunc(LPlace.Url, False, LChange) or FFunc(LPlace.Url, True, LChange) then
    FPlaces := FPlaces + [LPlace];
end;

procedure TUpdater.FindPlaces;
var
  LPos, LTarget: Integer;
begin
  LPos := 1;
  while LPos <= Length(FText) do
  begin
    if (FText[LPos] = ']') and (LPos < Length(FText)) and
      CharInSet(FText[LPos + 1], ['(', ':']) then
    begin
      LTarget := LPos + 2;
      SkipToTarget(FText, LTarget);
      if (LTarget <= Length(FText)) and (FText[LTarget] = '<') then
        AddPlace(LTarget, pfAngle, FText[LPos + 1] = ':')
      else
        AddPlace(LTarget, pfBare, FText[LPos + 1] = ':');
      LPos := LTarget;
    end
    else if FText[LPos] = '<' then
      AddPlace(LPos, pfAuto, False)
    else
      Inc(LPos);
  end;
end;

function TUpdater.MarkerOf(AIndex: Integer): string;
begin
  Result := Format('topic:%s%dx', [FMarker, AIndex]);
end;

/// <summary>Asks the parser which places are targets and drops the others.</summary>
procedure TUpdater.TestPlaces;
var
  LItems: TArray<TCWSHelpReplacement>;
  LPlaces: TArray<TPlace>;
  LDocument: TCWSHelpDocument;
  LIndexes: TDictionary<string, Integer>;
  LIndex: Integer;
  LPlace: TPlace;
  LDump: string;
begin
  FMarker := 'cwslink';
  while FText.Contains(FMarker) do
    FMarker := FMarker + 'q';
  LPlaces := FPlaces;
  SetLength(LPlaces, Length(LPlaces)); // a copy of its own for the visitor
  LIndexes := TDictionary<string, Integer>.Create;
  try
    for LIndex := 0 to High(LPlaces) do
    begin
      LItems := LItems + [TCWSHelpReplacement.Create(LPlaces[LIndex].Start,
        LPlaces[LIndex].Count, MarkerOf(LIndex))];
      LIndexes.Add(MarkerOf(LIndex), LIndex);
    end;
    LDocument := TCWSHelpMarkdownParser.ParseText(TCWSHelpMarkdown.Apply(FText,
      TCWSHelpMarkdown.Merge(FText, LItems, 0, 0)));
    try
      LDocument.Walk(
        procedure(const ANode: TCWSHelpNode; var AContinue: Boolean)
        var
          LFound: Integer;
        begin
          if (ANode is TCWSHelpLink) and
            LIndexes.TryGetValue(TCWSHelpLink(ANode).Url, LFound) then
            LPlaces[LFound].IsLink := True
          else if (ANode is TCWSHelpImage) and
            LIndexes.TryGetValue(TCWSHelpImage(ANode).Source, LFound) then
            LPlaces[LFound].IsImage := True;
        end);
      LDump := LDocument.Dump;
    finally
      LDocument.Free;
    end;
  finally
    LIndexes.Free;
  end;
  FPlaces := nil;
  for LIndex := 0 to High(LPlaces) do
  begin
    LPlace := LPlaces[LIndex];
    // a definition that no link uses is not in the document at all
    if LPlace.IsLink or LPlace.IsImage or
      (LPlace.IsDefinition and not LDump.Contains(MarkerOf(LIndex))) then
      FPlaces := FPlaces + [LPlace];
  end;
end;

/// <summary>Escapes what the parser would read as something else.</summary>
function EscapeUrl(const AUrl: string): string;
var
  LChar: Char;
begin
  Result := '';
  for LChar in AUrl do
  begin
    if CharInSet(LChar, ['\', '(', ')', '<', '>', '|']) then
      Result := Result + '\';
    Result := Result + LChar;
  end;
  if TCWSHelpInlineParser.Unescape(Result) <> AUrl then
    Result := Result.Replace('&', '\&'); // an entity
end;

/// <summary>Position in ARaw of the character APosition of the unescaped text; -1 when
/// it is inside of an entity.</summary>
function RawPosition(const ARaw, AUrl: string; APosition: Integer): Integer;
var
  LIndex: Integer;
begin
  for LIndex := APosition to ARaw.Length do
    if (TCWSHelpInlineParser.Unescape(ARaw.Substring(0, LIndex)) =
      AUrl.Substring(0, APosition)) and
      (TCWSHelpInlineParser.Unescape(ARaw.Substring(LIndex)) = AUrl.Substring(APosition)) then
      Exit(LIndex);
  Result := -1;
end;

function TUpdater.NewTarget(const APlace: TPlace; const AChange: TCWSHelpReplacement;
  out AReplacement: TCWSHelpReplacement): Boolean;
var
  LRaw: string;
  LStart, LEnd: Integer;
begin
  if APlace.Form = pfAuto then
  begin
    // there are no escapes here; the check of the result finds what does not fit
    AReplacement := TCWSHelpReplacement.Create(APlace.Start + AChange.Start, AChange.Count,
      AChange.NewText);
    Exit(True);
  end;
  if (APlace.Form = pfBare) and AChange.NewText.Contains(' ') then
  begin
    AReplacement := TCWSHelpReplacement.Create(APlace.Start, APlace.Count, '<' +
      EscapeUrl(APlace.Url.Remove(AChange.Start, AChange.Count).Insert(AChange.Start,
      AChange.NewText)) + '>');
    Exit(True);
  end;
  LRaw := APlace.Raw(FText);
  LStart := RawPosition(LRaw, APlace.Url, AChange.Start);
  LEnd := RawPosition(LRaw, APlace.Url, AChange.Start + AChange.Count);
  Result := (LStart >= 0) and (LEnd >= LStart);
  if Result then
    AReplacement := TCWSHelpReplacement.Create(APlace.Start + LStart, LEnd - LStart,
      EscapeUrl(AChange.NewText));
end;

function TUpdater.BuildReplacements(out AReplacements: TArray<TCWSHelpReplacement>): Boolean;
var
  LPlace: TPlace;
  LChange, LItem: TCWSHelpReplacement;
begin
  Result := True;
  AReplacements := nil;
  for LPlace in FPlaces do
  begin
    // a definition for a link and an image with two wishes fails in the check
    if not FFunc(LPlace.Url, not LPlace.IsLink and LPlace.IsImage, LChange) then
      Continue;
    if not NewTarget(LPlace, LChange, LItem) then
      Exit(False);
    AReplacements := AReplacements + [LItem];
    if not LPlace.IsLink and not LPlace.IsImage then
      Inc(FCount);
  end;
end;

function TUpdater.NewUrl(const AUrl: string; AIsImage: Boolean): string;
var
  LChange: TCWSHelpReplacement;
begin
  Result := AUrl;
  if not FFunc(AUrl, AIsImage, LChange) then
    Exit;
  Result := AUrl.Remove(LChange.Start, LChange.Count).Insert(LChange.Start, LChange.NewText);
  Inc(FCount);
end;

/// <summary>Compares the old document with the new one, wanted targets included.</summary>
function TUpdater.Same(AOld, ANew: TCWSHelpNode): Boolean;
var
  LIndex: Integer;
begin
  Result := (AOld.ClassType = ANew.ClassType) and (AOld.ChildCount = ANew.ChildCount);
  if not Result then
    Exit;
  if AOld is TCWSHelpLink then
    Result := (TCWSHelpLink(ANew).Url = NewUrl(TCWSHelpLink(AOld).Url, False)) and
      (TCWSHelpLink(ANew).Title = TCWSHelpLink(AOld).Title)
  else if AOld is TCWSHelpImage then
    Result := (TCWSHelpImage(ANew).Source = NewUrl(TCWSHelpImage(AOld).Source, True)) and
      (TCWSHelpImage(ANew).Alt = TCWSHelpImage(AOld).Alt) and
      (TCWSHelpImage(ANew).Title = TCWSHelpImage(AOld).Title) and
      (TCWSHelpImage(ANew).Width = TCWSHelpImage(AOld).Width) and
      (TCWSHelpImage(ANew).Height = TCWSHelpImage(AOld).Height)
  else if not ((AOld is TCWSHelpText) and (AOld.Parent is TCWSHelpLink) and
    // <topic:id> shows its target
    (TCWSHelpText(AOld).Text = TCWSHelpLink(AOld.Parent).Url) and
    (TCWSHelpText(ANew).Text = TCWSHelpLink(ANew.Parent).Url)) then
    Result := TNodeAccess(AOld).DumpAttributes = TNodeAccess(ANew).DumpAttributes;
  LIndex := 0;
  while Result and (LIndex < AOld.ChildCount) do
  begin
    Result := Same(AOld[LIndex], ANew[LIndex]);
    Inc(LIndex);
  end;
end;

{ TCWSHelpLinks }

class function TCWSHelpLinks.Update(const AText: string; const AFunc: TCWSHelpUrlFunc;
  out AReplacements: TArray<TCWSHelpReplacement>; out ACount: Integer): TCWSHelpLinkState;
var
  LUpdater: TUpdater;
  LOld, LNew: TCWSHelpDocument;
  LBuilt: Boolean;
  LText: string;
begin
  AReplacements := nil;
  LUpdater := Default(TUpdater);
  LUpdater.FText := AText;
  LUpdater.FFunc := AFunc;
  LUpdater.FindPlaces;
  if LUpdater.FPlaces <> nil then
    LUpdater.TestPlaces;
  LBuilt := LUpdater.BuildReplacements(AReplacements);
  LText := AText;
  if LBuilt and (AReplacements <> nil) then
    LText := TCWSHelpMarkdown.Apply(AText,
      TCWSHelpMarkdown.Merge(AText, AReplacements, 0, 0));
  LOld := TCWSHelpMarkdownParser.ParseText(AText);
  try
    LNew := TCWSHelpMarkdownParser.ParseText(LText);
    try
      if not LUpdater.Same(LOld, LNew) or not LBuilt then
        Result := hlsFailed
      else if AReplacements = nil then
        Result := hlsNone
      else
        Result := hlsChanged;
    finally
      LNew.Free;
    end;
  finally
    LOld.Free;
  end;
  ACount := LUpdater.FCount;
  if Result <> hlsChanged then
    AReplacements := nil;
end;

class function TCWSHelpLinks.RelativePath(const ADir, AFile: string): string;
var
  LFrom, LTo: TArray<string>;
  LSame, LIndex: Integer;
begin
  LFrom := ADir.Split(['/'], TStringSplitOptions.ExcludeEmpty);
  LTo := AFile.Split(['/'], TStringSplitOptions.ExcludeEmpty);
  LSame := 0;
  while (LSame < Length(LFrom)) and (LSame < High(LTo)) and
    SameText(LFrom[LSame], LTo[LSame]) do
    Inc(LSame);
  Result := '';
  for LIndex := LSame to High(LFrom) do
    Result := Result + '../';
  Result := Result + string.Join('/', Copy(LTo, LSame, MaxInt));
end;

end.
