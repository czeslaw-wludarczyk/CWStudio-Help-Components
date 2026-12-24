unit CWS.HelpEditor.Markdown;

{ Markdown editing commands of the help editor as pure functions: they get the
  text and the selection and return one replacement, so the editor can apply it
  as a single undoable step. Texts use LF line ends, positions are 0-based.
  No UI. }

interface

type
  TCWSHelpTextEdit = record
    /// Range that is replaced.
    Start: Integer;
    Count: Integer;
    NewText: string;
    /// Selection afterwards.
    SelStart: Integer;
    SelLength: Integer;
  end;

  /// <summary>One of several replacements in the same text.</summary>
  TCWSHelpReplacement = record
    Start: Integer;
    Count: Integer;
    NewText: string;
    constructor Create(AStart, ACount: Integer; const ANewText: string);
  end;

  TCWSHelpListKind = (hlkBullets, hlkNumbers);

  TCWSHelpMarkdown = class
  private
    class procedure LineRange(const AText: string; var AStart, ACount: Integer); static;
    class function EditLines(const AText: string; AStart, ACount: Integer;
      const ALines: TArray<string>): TCWSHelpTextEdit; static;
    class function LinesOf(const AText: string; var AStart, ACount: Integer): TArray<string>;
      static;
  public
    /// <summary>Adds or removes AMark ("**", "*", "`") around the selection, or
    /// around the word at the caret.</summary>
    class function ToggleMark(const AText: string; ASelStart, ASelLength: Integer;
      const AMark: string): TCWSHelpTextEdit; static;
    /// <summary>Inline code, or a fenced block for several lines.</summary>
    class function ToggleCode(const AText: string; ASelStart, ASelLength: Integer):
      TCWSHelpTextEdit; static;
    /// <summary>Heading of ALevel; the same level again gives normal text.</summary>
    class function ToggleHeading(const AText: string; ASelStart, ASelLength,
      ALevel: Integer): TCWSHelpTextEdit; static;
    class function ToggleList(const AText: string; ASelStart, ASelLength: Integer;
      AKind: TCWSHelpListKind): TCWSHelpTextEdit; static;
    /// <summary>Tab / Shift+Tab: two spaces at the caret or before every
    /// selected line.</summary>
    class function Indent(const AText: string; ASelStart, ASelLength: Integer):
      TCWSHelpTextEdit; static;
    class function Unindent(const AText: string; ASelStart, ASelLength: Integer):
      TCWSHelpTextEdit; static;
    /// <summary>Link with the selection (or ACaption) as its text. The caption is
    /// selected afterwards, the target when ATarget is a placeholder.</summary>
    class function InsertLink(const AText: string; ASelStart, ASelLength: Integer;
      const ACaption, ATarget: string; ASelectTarget: Boolean = False):
      TCWSHelpTextEdit; static;
    class function InsertImage(const AText: string; ASelStart, ASelLength: Integer;
      const ACaption, ATarget: string): TCWSHelpTextEdit; static;
    /// <summary>Table with ARows body rows, separated by empty lines.</summary>
    class function InsertTable(const AText: string; ASelStart, ASelLength, AColumns,
      ARows: Integer): TCWSHelpTextEdit; static;
    /// <summary>One edit for all replacements (ascending, not overlapping). The
    /// selection stays at the text where it is.</summary>
    class function Merge(const AText: string;
      const AReplacements: TArray<TCWSHelpReplacement>; ASelStart, ASelLength: Integer):
      TCWSHelpTextEdit; static;
    /// <summary>Applies an edit (used by tests).</summary>
    class function Apply(const AText: string; const AEdit: TCWSHelpTextEdit): string; static;
    class function EscapeCaption(const AText: string): string; static;
    /// <summary>Link destination; in angle brackets when it needs them.</summary>
    class function EscapeTarget(const ATarget: string): string; static;
  end;

implementation

uses
  System.SysUtils, System.Character, System.Math;

const
  IndentText = '  ';

{ TCWSHelpReplacement }

constructor TCWSHelpReplacement.Create(AStart, ACount: Integer; const ANewText: string);
begin
  Start := AStart;
  Count := ACount;
  NewText := ANewText;
end;

{ Helpers }

/// <summary>0-based access; #10 outside of the text.</summary>
function CharAt(const AText: string; AIndex: Integer): Char;
begin
  if (AIndex >= 0) and (AIndex < Length(AText)) then
    Result := AText[AIndex + 1]
  else
    Result := #10;
end;

function RunBefore(const AText: string; AIndex: Integer; AMark: Char): Integer;
begin
  Result := 0;
  while CharAt(AText, AIndex - 1 - Result) = AMark do
    Inc(Result);
end;

function RunAfter(const AText: string; AIndex: Integer; AMark: Char): Integer;
begin
  Result := 0;
  while CharAt(AText, AIndex + Result) = AMark do
    Inc(Result);
end;

function IsMarked(ARun, AMarkLength: Integer; AMark: Char): Boolean;
begin
  // *** is bold and italic: a single * is there when the run is odd
  if (AMark = '*') and (AMarkLength = 1) then
    Result := Odd(ARun)
  else
    Result := ARun >= AMarkLength;
end;

function IsWordChar(AChar: Char): Boolean;
begin
  Result := AChar.IsLetterOrDigit or (AChar = '_');
end;

class function TCWSHelpMarkdown.Merge(const AText: string;
  const AReplacements: TArray<TCWSHelpReplacement>; ASelStart, ASelLength: Integer):
  TCWSHelpTextEdit;

  /// <summary>A position inside of a replaced text goes to its end.</summary>
  function NewPosition(APosition: Integer): Integer;
  var
    LItem: TCWSHelpReplacement;
    LShift: Integer;
  begin
    LShift := 0;
    for LItem in AReplacements do
    begin
      if LItem.Start >= APosition then
        Break;
      if LItem.Start + LItem.Count > APosition then
        Exit(LItem.Start + LShift + LItem.NewText.Length);
      Inc(LShift, LItem.NewText.Length - LItem.Count);
    end;
    Result := APosition + LShift;
  end;

var
  LBuilder: TStringBuilder;
  LItem: TCWSHelpReplacement;
  LPos: Integer;
begin
  Result := Default(TCWSHelpTextEdit);
  Result.SelStart := NewPosition(ASelStart);
  Result.SelLength := Max(0, NewPosition(ASelStart + ASelLength) - Result.SelStart);
  if AReplacements = nil then
    Exit;
  Result.Start := AReplacements[0].Start;
  LPos := Result.Start;
  LBuilder := TStringBuilder.Create;
  try
    for LItem in AReplacements do
    begin
      LBuilder.Append(AText, LPos, LItem.Start - LPos).Append(LItem.NewText);
      LPos := LItem.Start + LItem.Count;
    end;
    Result.NewText := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
  Result.Count := LPos - Result.Start;
end;

class function TCWSHelpMarkdown.Apply(const AText: string;
  const AEdit: TCWSHelpTextEdit): string;
begin
  Result := Copy(AText, 1, AEdit.Start) + AEdit.NewText +
    Copy(AText, AEdit.Start + AEdit.Count + 1, MaxInt);
end;

class function TCWSHelpMarkdown.EscapeCaption(const AText: string): string;
begin
  Result := AText.Replace('\', '\\').Replace('[', '\[').Replace(']', '\]').Replace(#10, ' ');
end;

class function TCWSHelpMarkdown.EscapeTarget(const ATarget: string): string;
begin
  if ATarget.IndexOfAny([' ', '(', ')']) >= 0 then
    Result := '<' + ATarget + '>'
  else
    Result := ATarget;
end;

{ Lines }

class procedure TCWSHelpMarkdown.LineRange(const AText: string; var AStart, ACount: Integer);
var
  LEnd: Integer;
begin
  LEnd := AStart + ACount;
  // a selection that ends at the start of a line does not include that line
  if (ACount > 0) and (CharAt(AText, LEnd - 1) = #10) then
    Dec(LEnd);
  while (AStart > 0) and (CharAt(AText, AStart - 1) <> #10) do
    Dec(AStart);
  while (LEnd < Length(AText)) and (CharAt(AText, LEnd) <> #10) do
    Inc(LEnd);
  ACount := LEnd - AStart;
end;

class function TCWSHelpMarkdown.LinesOf(const AText: string;
  var AStart, ACount: Integer): TArray<string>;
begin
  LineRange(AText, AStart, ACount);
  // the sentinel keeps an empty last line, string.Split drops it
  Result := (Copy(AText, AStart + 1, ACount) + #10 + '.').Split([#10]);
  SetLength(Result, Length(Result) - 1);
end;

class function TCWSHelpMarkdown.EditLines(const AText: string; AStart, ACount: Integer;
  const ALines: TArray<string>): TCWSHelpTextEdit;
begin
  Result.Start := AStart;
  Result.Count := ACount;
  Result.NewText := string.Join(#10, ALines);
  if Length(ALines) = 1 then
  begin
    Result.SelStart := AStart + Length(Result.NewText);
    Result.SelLength := 0;
  end
  else
  begin
    Result.SelStart := AStart;
    Result.SelLength := Length(Result.NewText);
  end;
end;

{ Commands }

class function TCWSHelpMarkdown.ToggleMark(const AText: string; ASelStart, ASelLength: Integer;
  const AMark: string): TCWSHelpTextEdit;
var
  LSelected: string;
  LLength, LCaret, LOutside, LInside: Integer;
begin
  LLength := Length(AMark);
  LCaret := ASelStart;
  // white space next to a mark would switch it off
  while (ASelLength > 0) and CharAt(AText, ASelStart).IsWhiteSpace do
  begin
    Inc(ASelStart);
    Dec(ASelLength);
  end;
  while (ASelLength > 0) and CharAt(AText, ASelStart + ASelLength - 1).IsWhiteSpace do
    Dec(ASelLength);
  if (ASelLength = 0) and (LCaret = ASelStart) then
  begin
    while IsWordChar(CharAt(AText, ASelStart - 1)) do
      Dec(ASelStart);
    ASelLength := LCaret - ASelStart;
    while IsWordChar(CharAt(AText, ASelStart + ASelLength)) do
      Inc(ASelLength);
  end;
  LSelected := Copy(AText, ASelStart + 1, ASelLength);
  LOutside := Min(RunBefore(AText, ASelStart, AMark[1]),
    RunAfter(AText, ASelStart + ASelLength, AMark[1]));
  LInside := 0;
  if ASelLength >= 2 * LLength then
    LInside := Min(RunAfter(LSelected, 0, AMark[1]),
      RunBefore(LSelected, ASelLength, AMark[1]));
  if LInside * 2 >= ASelLength then
    LInside := 0; // the selection has nothing but marks

  if IsMarked(LInside, LLength, AMark[1]) then
  begin
    Result.Start := ASelStart;
    Result.Count := ASelLength;
    Result.NewText := Copy(LSelected, LLength + 1, ASelLength - 2 * LLength);
    Result.SelStart := ASelStart;
    Result.SelLength := Length(Result.NewText);
  end
  else if IsMarked(LOutside, LLength, AMark[1]) then
  begin
    Result.Start := ASelStart - LLength;
    Result.Count := ASelLength + 2 * LLength;
    Result.NewText := LSelected;
    Result.SelStart := Result.Start;
    Result.SelLength := ASelLength;
  end
  else
  begin
    Result.Start := ASelStart;
    Result.Count := ASelLength;
    Result.NewText := AMark + LSelected + AMark;
    Result.SelStart := ASelStart + LLength;
    Result.SelLength := ASelLength;
  end;
end;

class function TCWSHelpMarkdown.ToggleCode(const AText: string;
  ASelStart, ASelLength: Integer): TCWSHelpTextEdit;
var
  LLines: TArray<string>;
begin
  if Copy(AText, ASelStart + 1, ASelLength).Trim([#10]).IndexOf(#10) < 0 then
    Exit(ToggleMark(AText, ASelStart, ASelLength, '`'));
  LLines := LinesOf(AText, ASelStart, ASelLength);
  if LLines[0].StartsWith('```') and (LLines[High(LLines)].Trim = '```') then
    Result := EditLines(AText, ASelStart, ASelLength, Copy(LLines, 1, Length(LLines) - 2))
  else
    Result := EditLines(AText, ASelStart, ASelLength,
      TArray<string>.Create('```') + LLines + TArray<string>.Create('```'));
end;

class function TCWSHelpMarkdown.ToggleHeading(const AText: string; ASelStart, ASelLength,
  ALevel: Integer): TCWSHelpTextEdit;
var
  LLines: TArray<string>;
  LIndex, LLevel: Integer;
begin
  LLines := LinesOf(AText, ASelStart, ASelLength);
  for LIndex := 0 to High(LLines) do
  begin
    if (LLines[LIndex] = '') and (Length(LLines) > 1) then
      Continue;
    LLevel := RunAfter(LLines[LIndex], 0, '#');
    if (LLevel > 6) or not CharInSet(CharAt(LLines[LIndex], LLevel), [' ', #10]) then
      LLevel := 0;
    if LLevel > 0 then
      LLines[LIndex] := LLines[LIndex].Substring(LLevel).TrimLeft;
    if LLevel <> ALevel then
      LLines[LIndex] := StringOfChar('#', ALevel) + ' ' + LLines[LIndex];
  end;
  Result := EditLines(AText, ASelStart, ASelLength, LLines);
end;

/// <summary>Length of a list marker after the indentation, 0 = none.</summary>
function ListMarker(const ALine: string; out AIndent: Integer; out AKind: TCWSHelpListKind):
  Integer;
begin
  AIndent := 0;
  while CharAt(ALine, AIndent) = ' ' do
    Inc(AIndent);
  AKind := hlkBullets;
  if CharInSet(CharAt(ALine, AIndent), ['-', '*', '+']) and
    (CharAt(ALine, AIndent + 1) = ' ') then
    Exit(2);
  AKind := hlkNumbers;
  Result := 0;
  while CharInSet(CharAt(ALine, AIndent + Result), ['0'..'9']) do
    Inc(Result);
  if (Result > 0) and CharInSet(CharAt(ALine, AIndent + Result), ['.', ')']) and
    (CharAt(ALine, AIndent + Result + 1) = ' ') then
    Inc(Result, 2)
  else
    Result := 0;
end;

class function TCWSHelpMarkdown.ToggleList(const AText: string; ASelStart, ASelLength: Integer;
  AKind: TCWSHelpListKind): TCWSHelpTextEdit;
var
  LLines: TArray<string>;
  LIndex, LIndent, LLength, LNumber: Integer;
  LKind: TCWSHelpListKind;
  LRemove: Boolean;
  LMarker: string;
begin
  LLines := LinesOf(AText, ASelStart, ASelLength);
  LRemove := True;
  for LIndex := 0 to High(LLines) do
    if (LLines[LIndex].Trim <> '') or (Length(LLines) = 1) then
      LRemove := LRemove and (ListMarker(LLines[LIndex], LIndent, LKind) > 0) and
        (LKind = AKind);
  LNumber := 0;
  for LIndex := 0 to High(LLines) do
  begin
    if (LLines[LIndex].Trim = '') and (Length(LLines) > 1) then
      Continue;
    LLength := ListMarker(LLines[LIndex], LIndent, LKind);
    LMarker := '';
    if not LRemove then
      if AKind = hlkBullets then
        LMarker := '- '
      else
      begin
        Inc(LNumber);
        LMarker := LNumber.ToString + '. ';
      end;
    LLines[LIndex] := Copy(LLines[LIndex], 1, LIndent) + LMarker +
      LLines[LIndex].Substring(LIndent + LLength);
  end;
  Result := EditLines(AText, ASelStart, ASelLength, LLines);
end;

class function TCWSHelpMarkdown.Indent(const AText: string;
  ASelStart, ASelLength: Integer): TCWSHelpTextEdit;
var
  LLines: TArray<string>;
  LIndex: Integer;
begin
  if Pos(#10, Copy(AText, ASelStart + 1, ASelLength)) = 0 then
  begin
    Result.Start := ASelStart;
    Result.Count := ASelLength;
    Result.NewText := IndentText;
    Result.SelStart := ASelStart + Length(IndentText);
    Result.SelLength := 0;
    Exit;
  end;
  LLines := LinesOf(AText, ASelStart, ASelLength);
  for LIndex := 0 to High(LLines) do
    if LLines[LIndex] <> '' then
      LLines[LIndex] := IndentText + LLines[LIndex];
  Result := EditLines(AText, ASelStart, ASelLength, LLines);
  Result.SelStart := ASelStart;
  Result.SelLength := Length(Result.NewText);
end;

class function TCWSHelpMarkdown.Unindent(const AText: string;
  ASelStart, ASelLength: Integer): TCWSHelpTextEdit;
var
  LLines: TArray<string>;
  LIndex, LRemove, LCaret: Integer;
begin
  LCaret := ASelStart;
  LRemove := 0;
  LLines := LinesOf(AText, ASelStart, ASelLength);
  for LIndex := 0 to High(LLines) do
  begin
    if CharAt(LLines[LIndex], 0) = #9 then
      LRemove := 1
    else
      LRemove := Min(RunAfter(LLines[LIndex], 0, ' '), Length(IndentText));
    LLines[LIndex] := LLines[LIndex].Substring(LRemove);
  end;
  Result := EditLines(AText, ASelStart, ASelLength, LLines);
  if Length(LLines) = 1 then
    Result.SelStart := Max(ASelStart, LCaret - LRemove);
end;

class function TCWSHelpMarkdown.InsertLink(const AText: string; ASelStart, ASelLength: Integer;
  const ACaption, ATarget: string; ASelectTarget: Boolean): TCWSHelpTextEdit;
var
  LCaption: string;
begin
  LCaption := Copy(AText, ASelStart + 1, ASelLength).Replace(#10, ' ');
  if LCaption.Trim = '' then
    LCaption := EscapeCaption(ACaption);
  Result.Start := ASelStart;
  Result.Count := ASelLength;
  Result.NewText := '[' + LCaption + '](' + EscapeTarget(ATarget) + ')';
  Result.SelStart := ASelStart + 1;
  Result.SelLength := Length(LCaption);
  if ASelectTarget then
  begin
    Inc(Result.SelStart, Length(LCaption) + 2);
    Result.SelLength := Length(ATarget);
  end;
end;

class function TCWSHelpMarkdown.InsertImage(const AText: string; ASelStart,
  ASelLength: Integer; const ACaption, ATarget: string): TCWSHelpTextEdit;
begin
  Result := InsertLink(AText, ASelStart, ASelLength, ACaption, ATarget);
  Result.NewText := '!' + Result.NewText;
  Inc(Result.SelStart);
end;

class function TCWSHelpMarkdown.InsertTable(const AText: string; ASelStart, ASelLength,
  AColumns, ARows: Integer): TCWSHelpTextEdit;
const
  FirstCaption = 'Column 1';
var
  LBefore, LAfter, LHeader, LRule, LRow, LTable: string;
  LIndex, LCaret: Integer;
begin
  // the table goes behind the caret line; nothing is replaced
  LCaret := ASelStart + ASelLength;
  while CharAt(AText, LCaret) <> #10 do
    Inc(LCaret);
  LBefore := '';
  if (LCaret > 0) and (CharAt(AText, LCaret - 1) <> #10) then
    LBefore := #10#10
  else if (LCaret > 1) and (CharAt(AText, LCaret - 2) <> #10) then
    LBefore := #10;
  LAfter := '';
  if (LCaret + 1 < Length(AText)) and (CharAt(AText, LCaret + 1) <> #10) then
    LAfter := #10;
  LHeader := '|';
  LRule := '|';
  LRow := '|';
  for LIndex := 1 to AColumns do
  begin
    LHeader := LHeader + ' Column ' + LIndex.ToString + ' |';
    LRule := LRule + '----------|';
    LRow := LRow + '          |';
  end;
  LTable := LHeader + #10 + LRule;
  for LIndex := 1 to ARows do
    LTable := LTable + #10 + LRow;
  Result.Start := LCaret;
  Result.Count := 0;
  Result.NewText := LBefore + LTable + LAfter;
  if LCaret >= Length(AText) then
    Result.NewText := Result.NewText + #10;
  Result.SelStart := LCaret + Length(LBefore) + 2;
  Result.SelLength := Length(FirstCaption);
end;

end.
