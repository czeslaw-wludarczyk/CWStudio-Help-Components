unit CWS.HelpEditor.Search;

{ Find and replace in texts. Plain text only, no regular expressions. Positions
  are 0-based and matches never overlap. No UI. }

interface

uses
  CWS.HelpEditor.Markdown;

type
  TCWSHelpSearchOptions = record
    /// One line.
    Text: string;
    MatchCase: Boolean;
    WholeWord: Boolean;
    constructor Create(const AText: string; AMatchCase: Boolean = False;
      AWholeWord: Boolean = False);
    class operator Equal(const A, B: TCWSHelpSearchOptions): Boolean;
  end;

  TCWSHelpSearch = class
  public
    /// <summary>Start of every match, in the order of the text.</summary>
    class function FindAll(const AText: string; const AOptions: TCWSHelpSearchOptions):
      TArray<Integer>; static;
    /// <summary>Index of the match that is exactly the selection, or -1.</summary>
    class function IndexOf(const AMatches: TArray<Integer>; const AOptions:
      TCWSHelpSearchOptions; ASelStart, ASelLength: Integer): Integer; static;
    /// <summary>Index of the match after (before) the selection without going round;
    /// -1 when there is none.</summary>
    class function Next(const AMatches: TArray<Integer>; const AOptions:
      TCWSHelpSearchOptions; ASelStart, ASelLength: Integer; ABackwards: Boolean): Integer;
      static;
    /// <summary>Replacements for all matches. ANewText is not searched again.</summary>
    class function ReplaceAll(const AText: string; const AOptions: TCWSHelpSearchOptions;
      const ANewText: string): TArray<TCWSHelpReplacement>; static;
  end;

implementation

uses
  Winapi.Windows, System.SysUtils, System.Character, System.Generics.Collections;

/// <summary>Upper case of the same length, so that positions stay the same; the
/// language of Windows does not matter (no Turkish i).</summary>
function FoldCase(const AText: string): string;
const
  Invariant = '';
begin
  if AText = '' then
    Exit('');
  SetLength(Result, Length(AText));
  if LCMapStringEx(Invariant, LCMAP_UPPERCASE, PChar(AText), Length(AText), PChar(Result),
    Length(Result), nil, nil, 0) <> Length(AText) then
    Result := AText;
end;

function IsWordChar(AChar: Char): Boolean;
begin
  Result := AChar.IsLetterOrDigit or (AChar = '_') or
    (AChar.GetUnicodeCategory = TUnicodeCategory.ucNonSpacingMark);
end;

/// <summary>A word does not go on before and behind the match.</summary>
function IsWholeWord(const AText: string; AStart, ALength: Integer): Boolean;
var
  LEnd: Integer;
begin
  LEnd := AStart + ALength; // both from 1
  Result := not ((AStart > 1) and IsWordChar(AText[AStart]) and
    IsWordChar(AText[AStart - 1])) and
    not ((LEnd <= Length(AText)) and IsWordChar(AText[LEnd]) and IsWordChar(AText[LEnd - 1]));
end;

{ TCWSHelpSearchOptions }

constructor TCWSHelpSearchOptions.Create(const AText: string; AMatchCase, AWholeWord: Boolean);
begin
  Text := AText;
  MatchCase := AMatchCase;
  WholeWord := AWholeWord;
end;

class operator TCWSHelpSearchOptions.Equal(const A, B: TCWSHelpSearchOptions): Boolean;
begin
  Result := (A.Text = B.Text) and (A.MatchCase = B.MatchCase) and (A.WholeWord = B.WholeWord);
end;

{ TCWSHelpSearch }

class function TCWSHelpSearch.FindAll(const AText: string;
  const AOptions: TCWSHelpSearchOptions): TArray<Integer>;
var
  LText, LFind: string;
  LPos: Integer;
  LList: TList<Integer>;
begin
  if (AOptions.Text = '') or (AText = '') then
    Exit(nil);
  LText := AText;
  LFind := AOptions.Text;
  if not AOptions.MatchCase then
  begin
    LText := FoldCase(LText);
    LFind := FoldCase(LFind);
  end;
  LList := TList<Integer>.Create;
  try
    LPos := Pos(LFind, LText);
    while LPos > 0 do
    begin
      if AOptions.WholeWord and not IsWholeWord(AText, LPos, Length(LFind)) then
        LPos := Pos(LFind, LText, LPos + 1)
      else
      begin
        LList.Add(LPos - 1);
        LPos := Pos(LFind, LText, LPos + Length(LFind));
      end;
    end;
    Result := LList.ToArray;
  finally
    LList.Free;
  end;
end;

class function TCWSHelpSearch.IndexOf(const AMatches: TArray<Integer>;
  const AOptions: TCWSHelpSearchOptions; ASelStart, ASelLength: Integer): Integer;
begin
  if (ASelLength <> Length(AOptions.Text)) or
    not TArray.BinarySearch<Integer>(AMatches, ASelStart, Result) then
    Result := -1;
end;

class function TCWSHelpSearch.Next(const AMatches: TArray<Integer>;
  const AOptions: TCWSHelpSearchOptions; ASelStart, ASelLength: Integer;
  ABackwards: Boolean): Integer;
begin
  // the index of the first match at or behind the position
  if ABackwards then
  begin
    TArray.BinarySearch<Integer>(AMatches, ASelStart, Result);
    Dec(Result);
  end
  else
  begin
    TArray.BinarySearch<Integer>(AMatches, ASelStart + ASelLength, Result);
    if Result > High(AMatches) then
      Result := -1;
  end;
end;

class function TCWSHelpSearch.ReplaceAll(const AText: string;
  const AOptions: TCWSHelpSearchOptions; const ANewText: string):
  TArray<TCWSHelpReplacement>;
var
  LMatches: TArray<Integer>;
  LIndex: Integer;
begin
  LMatches := FindAll(AText, AOptions);
  SetLength(Result, Length(LMatches));
  for LIndex := 0 to High(LMatches) do
    Result[LIndex] := TCWSHelpReplacement.Create(LMatches[LIndex], Length(AOptions.Text),
      ANewText);
end;

end.
