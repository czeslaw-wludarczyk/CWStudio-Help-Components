unit CWS.Help.Core.Highlight;

{ Syntax highlighting for fenced code blocks: a registry of tokenizers keyed
  by language name / alias (first word of the fence info string) and
  built-in tokenizers for Pascal/Delphi, SQL, JSON, XML/HTML and INI.
  Unknown languages are not highlighted. RTL only.

  Tokens are 0-based, sorted and non-overlapping. Gaps between tokens
  (whitespace, unclassified characters) are plain text (htkText). Each
  Tokenize call creates a fresh tokenizer instance, so tokenizing is
  thread-safe; registering is not (register at start-up). }

interface

uses
  System.SysUtils, System.Generics.Collections,
  CWS.Help.Core.Types;

type
  TCWSHelpCodeToken = record
    Kind: TCWSHelpTokenKind;
    /// <summary>0-based offset into the code text.</summary>
    StartPos: Integer;
    Length: Integer;
    class function Create(AKind: TCWSHelpTokenKind; AStart, ALength: Integer): TCWSHelpCodeToken; static;
    function EndPos: Integer; inline;
  end;

  TCWSHelpCodeTokens = TArray<TCWSHelpCodeToken>;

  /// <summary>Base class of all tokenizers. Descendants implement Scan and
  /// call the protected helpers; one instance is used for one Tokenize call.</summary>
  TCWSHelpCodeTokenizer = class abstract
  private
    FTokens: TList<TCWSHelpCodeToken>;
  protected
    FText: string;
    /// <summary>Current 1-based position in FText.</summary>
    FPos: Integer;
    FLen: Integer;
    /// <summary>Scans FText from FPos = 1 to the end, adding tokens.</summary>
    procedure Scan; virtual; abstract;
    /// <summary>Adds a token for the 1-based range [AStart, AEnd).</summary>
    procedure AddToken(AKind: TCWSHelpTokenKind; AStart, AEnd: Integer);
    function CharAt(APos: Integer): Char; inline;
    function Peek(AOffset: Integer = 0): Char; inline;
    function StartsWith(const AText: string; ACaseSensitive: Boolean = True): Boolean;
    function IsIdentStart(AChar: Char): Boolean; virtual;
    function IsIdentChar(AChar: Char): Boolean; virtual;
    /// <summary>Advances FPos behind AEnd (or to the end of the text).</summary>
    procedure SkipPast(const AEnd: string);
    procedure SkipToLineEnd;
    procedure SkipIdent;
    /// <summary>Decimal number with optional fraction and exponent.</summary>
    procedure SkipDecimal;
  public
    constructor Create; virtual;
    destructor Destroy; override;
    function Tokenize(const ACode: string): TCWSHelpCodeTokens;
  end;

  TCWSHelpCodeTokenizerClass = class of TCWSHelpCodeTokenizer;

  /// <summary>Global language registry (case-insensitive aliases).</summary>
  TCWSHelpHighlighters = class abstract
  public
    /// <summary>Registers (or replaces) a tokenizer class for each alias.</summary>
    class procedure RegisterTokenizer(const AAliases: array of string;
      AClass: TCWSHelpCodeTokenizerClass); static;
    class procedure UnregisterAlias(const AAlias: string); static;
    /// <summary>Normalises a fence info string to a language key: first
    /// word, lower case, '{.lang}' and '.lang' forms accepted.</summary>
    class function LanguageKey(const AInfo: string): string; static;
    /// <summary>Tokenizer class for a language or info string; nil = none.</summary>
    class function Find(const ALanguage: string): TCWSHelpCodeTokenizerClass; static;
    class function IsSupported(const ALanguage: string): Boolean; static;
    /// <summary>Tokenizes ACode; returns an empty array for unknown languages.</summary>
    class function Tokenize(const ALanguage, ACode: string): TCWSHelpCodeTokens; static;
    /// <summary>All registered aliases, sorted.</summary>
    class function Languages: TArray<string>; static;
  end;

  TCWSHelpPascalTokenizer = class(TCWSHelpCodeTokenizer)
  protected
    procedure Scan; override;
  end;

  TCWSHelpSqlTokenizer = class(TCWSHelpCodeTokenizer)
  protected
    procedure Scan; override;
  end;

  TCWSHelpJsonTokenizer = class(TCWSHelpCodeTokenizer)
  protected
    procedure Scan; override;
  end;

  /// <summary>XML / HTML: tags ("&lt;name", "&gt;", "/&gt;"), attributes,
  /// attribute values (String), comments, CDATA (String), processing
  /// instructions and DOCTYPE (Directive), entities (Keyword).</summary>
  TCWSHelpXmlTokenizer = class(TCWSHelpCodeTokenizer)
  protected
    procedure Scan; override;
  end;

  /// <summary>INI: [section] = Tag, key = Attribute, '=' = Operator,
  /// value = String (Number when numeric), ';' / '#' comments.</summary>
  TCWSHelpIniTokenizer = class(TCWSHelpCodeTokenizer)
  protected
    procedure Scan; override;
  end;

/// <summary>Splits tokens of a multi-line text (lines separated by #10) into
/// per-line token lists with line-relative StartPos. Tokens crossing a line
/// break are split. Result has one entry per line.</summary>
function CWSHelpSplitTokensByLine(const ACode: string;
  const ATokens: TCWSHelpCodeTokens): TArray<TCWSHelpCodeTokens>;

const
  CWSHelpTokenKindNames: array[TCWSHelpTokenKind] of string = (
    'Text', 'Keyword', 'Identifier', 'String', 'Number', 'Comment', 'Operator',
    'Directive', 'Tag', 'Attribute', 'Type');

implementation

uses
  System.Math, System.Character;

type
  TWordMap = TDictionary<string, TCWSHelpTokenKind>;

var
  GRegistry: TDictionary<string, TCWSHelpCodeTokenizerClass>;
  GPascalWords: TWordMap;
  GSqlWords: TWordMap;

const
  PascalKeywords =
    'and array as asm begin case class const constructor destructor dispinterface div do ' +
    'downto else end except exports file finalization finally for function goto if ' +
    'implementation in inherited initialization inline interface is label library mod nil ' +
    'not object of or out packed procedure program property raise record repeat ' +
    'resourcestring set shl shr string then threadvar to try type unit until uses var while ' +
    'with xor absolute abstract assembler cdecl deprecated dynamic external forward helper ' +
    'implements message overload override platform private protected public published ' +
    'reintroduce reference safecall sealed static stdcall strict unsafe varargs virtual ' +
    'operator true false';
  PascalTypes =
    'integer cardinal shortint smallint longint int64 uint64 byte word longword nativeint ' +
    'nativeuint boolean bytebool wordbool longbool char ansichar widechar ansistring ' +
    'widestring unicodestring rawbytestring shortstring single double extended real currency ' +
    'comp pointer pchar pansichar pwidechar variant olevariant tbytes';
  SqlKeywords =
    'select from where insert into values update set delete create table alter drop index ' +
    'view and or not null is in like between join inner left right outer full cross on group ' +
    'by order having distinct as union all exists case when then else end primary key foreign ' +
    'references default constraint unique begin commit rollback transaction declare limit ' +
    'offset top asc desc with procedure function returns return if while trigger database ' +
    'schema grant revoke cast add column replace truncate exec execute true false';
  SqlTypes =
    'int integer bigint smallint tinyint varchar nvarchar char nchar text ntext date time ' +
    'datetime datetime2 timestamp decimal numeric float real double precision boolean bool bit ' +
    'blob clob money uuid uniqueidentifier varbinary binary serial';

function BuildWordMap(const AKeywords, ATypes: string): TWordMap;
var
  LWord: string;
begin
  Result := TWordMap.Create;
  for LWord in AKeywords.Split([' '], TStringSplitOptions.ExcludeEmpty) do
    Result.AddOrSetValue(LWord, htkKeyword);
  for LWord in ATypes.Split([' '], TStringSplitOptions.ExcludeEmpty) do
    Result.AddOrSetValue(LWord, htkType);
end;

function IsSpaceChar(AChar: Char): Boolean; inline;
begin
  Result := (AChar = ' ') or (AChar = #9) or (AChar = #10) or (AChar = #13) or (AChar = #12);
end;

function IsDigitChar(AChar: Char): Boolean; inline;
begin
  Result := (AChar >= '0') and (AChar <= '9');
end;

function IsHexChar(AChar: Char): Boolean; inline;
begin
  Result := IsDigitChar(AChar) or ((AChar >= 'a') and (AChar <= 'f')) or
    ((AChar >= 'A') and (AChar <= 'F'));
end;

{ TCWSHelpCodeToken }

class function TCWSHelpCodeToken.Create(AKind: TCWSHelpTokenKind; AStart,
  ALength: Integer): TCWSHelpCodeToken;
begin
  Result.Kind := AKind;
  Result.StartPos := AStart;
  Result.Length := ALength;
end;

function TCWSHelpCodeToken.EndPos: Integer;
begin
  Result := StartPos + Length;
end;

{ TCWSHelpCodeTokenizer }

constructor TCWSHelpCodeTokenizer.Create;
begin
  inherited Create;
  FTokens := TList<TCWSHelpCodeToken>.Create;
end;

destructor TCWSHelpCodeTokenizer.Destroy;
begin
  FTokens.Free;
  inherited;
end;

function TCWSHelpCodeTokenizer.Tokenize(const ACode: string): TCWSHelpCodeTokens;
begin
  FTokens.Clear;
  FText := ACode;
  FLen := Length(ACode);
  FPos := 1;
  if FLen > 0 then
    Scan;
  Result := FTokens.ToArray;
  FTokens.Clear;
  FText := '';
end;

procedure TCWSHelpCodeTokenizer.AddToken(AKind: TCWSHelpTokenKind; AStart, AEnd: Integer);
begin
  if AEnd > FLen + 1 then
    AEnd := FLen + 1;
  if (AEnd <= AStart) or (AKind = htkText) then
    Exit;
  FTokens.Add(TCWSHelpCodeToken.Create(AKind, AStart - 1, AEnd - AStart));
end;

function TCWSHelpCodeTokenizer.CharAt(APos: Integer): Char;
begin
  if (APos >= 1) and (APos <= FLen) then
    Result := FText[APos]
  else
    Result := #0;
end;

function TCWSHelpCodeTokenizer.Peek(AOffset: Integer): Char;
begin
  Result := CharAt(FPos + AOffset);
end;

function TCWSHelpCodeTokenizer.StartsWith(const AText: string; ACaseSensitive: Boolean): Boolean;
begin
  if FPos + Length(AText) - 1 > FLen then
    Exit(False);
  if ACaseSensitive then
    Result := CompareStr(Copy(FText, FPos, Length(AText)), AText) = 0
  else
    Result := SameText(Copy(FText, FPos, Length(AText)), AText);
end;

function TCWSHelpCodeTokenizer.IsIdentStart(AChar: Char): Boolean;
begin
  Result := (AChar = '_') or AChar.IsLetter;
end;

function TCWSHelpCodeTokenizer.IsIdentChar(AChar: Char): Boolean;
begin
  Result := (AChar = '_') or AChar.IsLetterOrDigit;
end;

procedure TCWSHelpCodeTokenizer.SkipPast(const AEnd: string);
var
  LFound: Integer;
begin
  LFound := Pos(AEnd, FText, FPos);
  if LFound = 0 then
    FPos := FLen + 1
  else
    FPos := LFound + Length(AEnd);
end;

procedure TCWSHelpCodeTokenizer.SkipToLineEnd;
begin
  while (FPos <= FLen) and (FText[FPos] <> #10) and (FText[FPos] <> #13) do
    Inc(FPos);
end;

procedure TCWSHelpCodeTokenizer.SkipIdent;
begin
  while (FPos <= FLen) and IsIdentChar(FText[FPos]) do
    Inc(FPos);
end;

procedure TCWSHelpCodeTokenizer.SkipDecimal;
begin
  while IsDigitChar(Peek) or (Peek = '_') do
    Inc(FPos);
  if (Peek = '.') and IsDigitChar(Peek(1)) then
  begin
    Inc(FPos);
    while IsDigitChar(Peek) do
      Inc(FPos);
  end;
  if CharInSet(Peek, ['e', 'E']) and (IsDigitChar(Peek(1)) or
    (CharInSet(Peek(1), ['+', '-']) and IsDigitChar(Peek(2)))) then
  begin
    Inc(FPos, 2);
    while IsDigitChar(Peek) do
      Inc(FPos);
  end;
end;

{ Word classification helpers }

function ClassifyWord(AMap: TWordMap; const AWord: string; ADefault: TCWSHelpTokenKind): TCWSHelpTokenKind;
begin
  if not AMap.TryGetValue(AWord.ToLower, Result) then
    Result := ADefault;
end;

/// Delphi naming convention: TFoo, IFoo, EFoo are types.
function LooksLikePascalType(const AWord: string): Boolean;
begin
  Result := (Length(AWord) >= 3) and CharInSet(AWord[1], ['T', 'I', 'E']) and
    AWord[2].IsUpper and (AWord[2] <> '_');
end;

{ TCWSHelpPascalTokenizer }

procedure TCWSHelpPascalTokenizer.Scan;
var
  LStart: Integer;
  LChar: Char;
  LWord: string;
  LKind: TCWSHelpTokenKind;
begin
  while FPos <= FLen do
  begin
    LStart := FPos;
    LChar := FText[FPos];
    if IsSpaceChar(LChar) then
      Inc(FPos)
    else if LChar = '{' then
    begin
      SkipPast('}');
      if CharAt(LStart + 1) = '$' then
        AddToken(htkDirective, LStart, FPos)
      else
        AddToken(htkComment, LStart, FPos);
    end
    else if (LChar = '(') and (Peek(1) = '*') then
    begin
      Inc(FPos, 2);
      SkipPast('*)');
      if CharAt(LStart + 2) = '$' then
        AddToken(htkDirective, LStart, FPos)
      else
        AddToken(htkComment, LStart, FPos);
    end
    else if (LChar = '/') and (Peek(1) = '/') then
    begin
      SkipToLineEnd;
      AddToken(htkComment, LStart, FPos);
    end
    else if (LChar = '''') or (LChar = '#') then
    begin
      // string literal: sequence of quoted parts and #nn / #$hh char codes
      while True do
      begin
        if Peek = '''' then
        begin
          Inc(FPos);
          while (FPos <= FLen) and (FText[FPos] <> #10) do
          begin
            if FText[FPos] = '''' then
            begin
              if Peek(1) = '''' then
                Inc(FPos, 2)
              else
              begin
                Inc(FPos);
                Break;
              end;
            end
            else
              Inc(FPos);
          end;
        end
        else if (Peek = '#') and (IsDigitChar(Peek(1)) or ((Peek(1) = '$') and IsHexChar(Peek(2)))) then
        begin
          Inc(FPos);
          if Peek = '$' then
          begin
            Inc(FPos);
            while IsHexChar(Peek) do
              Inc(FPos);
          end
          else
            while IsDigitChar(Peek) do
              Inc(FPos);
        end
        else
          Break;
      end;
      if FPos = LStart then
      begin
        // lone '#'
        Inc(FPos);
        AddToken(htkOperator, LStart, FPos);
      end
      else
        AddToken(htkString, LStart, FPos);
    end
    else if IsDigitChar(LChar) then
    begin
      SkipDecimal;
      AddToken(htkNumber, LStart, FPos);
    end
    else if (LChar = '$') and IsHexChar(Peek(1)) then
    begin
      Inc(FPos);
      while IsHexChar(Peek) or (Peek = '_') do
        Inc(FPos);
      AddToken(htkNumber, LStart, FPos);
    end
    else if (LChar = '%') and CharInSet(Peek(1), ['0', '1']) then
    begin
      Inc(FPos);
      while CharInSet(Peek, ['0', '1', '_']) do
        Inc(FPos);
      AddToken(htkNumber, LStart, FPos);
    end
    else if (LChar = '&') and IsIdentStart(Peek(1)) then
    begin
      Inc(FPos);
      SkipIdent;
      AddToken(htkIdentifier, LStart, FPos);
    end
    else if IsIdentStart(LChar) then
    begin
      SkipIdent;
      LWord := Copy(FText, LStart, FPos - LStart);
      LKind := ClassifyWord(GPascalWords, LWord, htkIdentifier);
      if (LKind = htkIdentifier) and LooksLikePascalType(LWord) then
        LKind := htkType;
      AddToken(LKind, LStart, FPos);
    end
    else if CharInSet(LChar, ['+', '-', '*', '/', '=', '<', '>', '^', '@', '.', ',', ';', ':',
      '(', ')', '[', ']', '&']) then
    begin
      Inc(FPos);
      if ((LChar = ':') and (Peek = '=')) or ((LChar = '<') and CharInSet(Peek, ['=', '>'])) or
        ((LChar = '>') and (Peek = '=')) or ((LChar = '.') and (Peek = '.')) then
        Inc(FPos);
      AddToken(htkOperator, LStart, FPos);
    end
    else
      Inc(FPos);
  end;
end;

{ TCWSHelpSqlTokenizer }

procedure TCWSHelpSqlTokenizer.Scan;
var
  LStart: Integer;
  LChar, LQuote: Char;
begin
  while FPos <= FLen do
  begin
    LStart := FPos;
    LChar := FText[FPos];
    if IsSpaceChar(LChar) then
      Inc(FPos)
    else if (LChar = '-') and (Peek(1) = '-') then
    begin
      SkipToLineEnd;
      AddToken(htkComment, LStart, FPos);
    end
    else if (LChar = '/') and (Peek(1) = '*') then
    begin
      Inc(FPos, 2);
      SkipPast('*/');
      AddToken(htkComment, LStart, FPos);
    end
    else if CharInSet(LChar, ['''', '"', '`']) then
    begin
      LQuote := LChar;
      Inc(FPos);
      while FPos <= FLen do
      begin
        if FText[FPos] = LQuote then
        begin
          if Peek(1) = LQuote then
            Inc(FPos, 2)
          else
          begin
            Inc(FPos);
            Break;
          end;
        end
        else
          Inc(FPos);
      end;
      if LQuote = '''' then
        AddToken(htkString, LStart, FPos)
      else
        AddToken(htkIdentifier, LStart, FPos);
    end
    else if IsDigitChar(LChar) or ((LChar = '.') and IsDigitChar(Peek(1))) then
    begin
      if LChar = '.' then
        Inc(FPos);
      SkipDecimal;
      AddToken(htkNumber, LStart, FPos);
    end
    else if IsIdentStart(LChar) then
    begin
      SkipIdent;
      AddToken(ClassifyWord(GSqlWords, Copy(FText, LStart, FPos - LStart), htkIdentifier),
        LStart, FPos);
    end
    else if CharInSet(LChar, ['+', '-', '*', '/', '%', '=', '<', '>', '!', '|', '.', ',', ';',
      ':', '(', ')', '[', ']', '@', '?']) then
    begin
      Inc(FPos);
      if ((LChar = '<') and CharInSet(Peek, ['=', '>'])) or ((LChar = '>') and (Peek = '=')) or
        ((LChar = '!') and (Peek = '=')) or ((LChar = '|') and (Peek = '|')) or
        ((LChar = ':') and (Peek = ':')) then
        Inc(FPos);
      AddToken(htkOperator, LStart, FPos);
    end
    else
      Inc(FPos);
  end;
end;

{ TCWSHelpJsonTokenizer }

procedure TCWSHelpJsonTokenizer.Scan;
var
  LStart, LLook: Integer;
  LChar: Char;
  LWord: string;

  function FollowedByColon: Boolean;
  begin
    LLook := FPos;
    while (LLook <= FLen) and IsSpaceChar(FText[LLook]) do
      Inc(LLook);
    Result := CharAt(LLook) = ':';
  end;

begin
  while FPos <= FLen do
  begin
    LStart := FPos;
    LChar := FText[FPos];
    if IsSpaceChar(LChar) then
      Inc(FPos)
    else if (LChar = '/') and (Peek(1) = '/') then
    begin
      SkipToLineEnd;
      AddToken(htkComment, LStart, FPos);
    end
    else if (LChar = '/') and (Peek(1) = '*') then
    begin
      Inc(FPos, 2);
      SkipPast('*/');
      AddToken(htkComment, LStart, FPos);
    end
    else if (LChar = '"') or (LChar = '''') then
    begin
      Inc(FPos);
      while (FPos <= FLen) and (FText[FPos] <> #10) do
      begin
        if FText[FPos] = '\' then
          Inc(FPos, 2)
        else if FText[FPos] = LChar then
        begin
          Inc(FPos);
          Break;
        end
        else
          Inc(FPos);
      end;
      if FPos > FLen + 1 then
        FPos := FLen + 1;
      if FollowedByColon then
        AddToken(htkAttribute, LStart, FPos)
      else
        AddToken(htkString, LStart, FPos);
    end
    else if IsDigitChar(LChar) or ((LChar = '-') and IsDigitChar(Peek(1))) then
    begin
      Inc(FPos);
      SkipDecimal;
      AddToken(htkNumber, LStart, FPos);
    end
    else if IsIdentStart(LChar) or (LChar = '$') then
    begin
      Inc(FPos);
      SkipIdent;
      LWord := Copy(FText, LStart, FPos - LStart);
      if (LWord = 'true') or (LWord = 'false') or (LWord = 'null') then
        AddToken(htkKeyword, LStart, FPos)
      else if FollowedByColon then
        AddToken(htkAttribute, LStart, FPos)
      else
        AddToken(htkIdentifier, LStart, FPos);
    end
    else if CharInSet(LChar, ['{', '}', '[', ']', ':', ',']) then
    begin
      Inc(FPos);
      AddToken(htkOperator, LStart, FPos);
    end
    else
      Inc(FPos);
  end;
end;

{ TCWSHelpXmlTokenizer }

procedure TCWSHelpXmlTokenizer.Scan;
var
  LStart: Integer;
  LChar, LQuote: Char;

  function IsNameChar(AChar: Char): Boolean;
  begin
    Result := (AChar <> #0) and not IsSpaceChar(AChar) and
      not CharInSet(AChar, ['<', '>', '/', '=', '"', '''']);
  end;

  procedure ScanTag;
  begin
    // FPos is on '<'
    Inc(FPos);
    if Peek = '/' then
      Inc(FPos);
    while IsNameChar(Peek) do
      Inc(FPos);
    AddToken(htkTag, LStart, FPos);
    while FPos <= FLen do
    begin
      LStart := FPos;
      LChar := FText[FPos];
      if IsSpaceChar(LChar) then
        Inc(FPos)
      else if LChar = '>' then
      begin
        Inc(FPos);
        AddToken(htkTag, LStart, FPos);
        Exit;
      end
      else if (LChar = '/') and (Peek(1) = '>') then
      begin
        Inc(FPos, 2);
        AddToken(htkTag, LStart, FPos);
        Exit;
      end
      else if LChar = '=' then
      begin
        Inc(FPos);
        AddToken(htkOperator, LStart, FPos);
        // attribute value
        while (FPos <= FLen) and IsSpaceChar(FText[FPos]) do
          Inc(FPos);
        LStart := FPos;
        if CharInSet(Peek, ['"', '''']) then
        begin
          LQuote := Peek;
          Inc(FPos);
          while (FPos <= FLen) and (FText[FPos] <> LQuote) do
            Inc(FPos);
          if FPos <= FLen then
            Inc(FPos);
        end
        else
          while IsNameChar(Peek) or (Peek = '/') and (Peek(1) <> '>') do
            Inc(FPos);
        AddToken(htkString, LStart, FPos);
      end
      else if LChar = '<' then
        Exit // malformed: a new tag starts
      else if IsNameChar(LChar) then
      begin
        while IsNameChar(Peek) do
          Inc(FPos);
        AddToken(htkAttribute, LStart, FPos);
      end
      else
        Inc(FPos);
    end;
  end;

begin
  while FPos <= FLen do
  begin
    LStart := FPos;
    LChar := FText[FPos];
    if StartsWith('<!--') then
    begin
      Inc(FPos, 4);
      SkipPast('-->');
      AddToken(htkComment, LStart, FPos);
    end
    else if StartsWith('<![CDATA[') then
    begin
      Inc(FPos, 9);
      SkipPast(']]>');
      AddToken(htkString, LStart, FPos);
    end
    else if StartsWith('<?') then
    begin
      Inc(FPos, 2);
      SkipPast('?>');
      AddToken(htkDirective, LStart, FPos);
    end
    else if StartsWith('<!') then
    begin
      Inc(FPos, 2);
      SkipPast('>');
      AddToken(htkDirective, LStart, FPos);
    end
    else if (LChar = '<') and (IsIdentStart(Peek(1)) or ((Peek(1) = '/') and IsIdentStart(Peek(2)))) then
      ScanTag
    else if LChar = '&' then
    begin
      Inc(FPos);
      while (FPos <= FLen) and (FPos - LStart < 12) and (IsIdentChar(FText[FPos]) or
        (FText[FPos] = '#')) do
        Inc(FPos);
      if Peek = ';' then
      begin
        Inc(FPos);
        AddToken(htkKeyword, LStart, FPos);
      end;
    end
    else
      Inc(FPos);
  end;
end;

{ TCWSHelpIniTokenizer }

procedure TCWSHelpIniTokenizer.Scan;
var
  LStart, LEnd, LValueStart: Integer;
  LValue: string;
  LNumber: Double;
  LKind: TCWSHelpTokenKind;
begin
  while FPos <= FLen do
  begin
    // at line start
    while (FPos <= FLen) and ((FText[FPos] = ' ') or (FText[FPos] = #9)) do
      Inc(FPos);
    LStart := FPos;
    if FPos > FLen then
      Break;
    case FText[FPos] of
      #10, #13:
        Inc(FPos);
      ';', '#':
        begin
          SkipToLineEnd;
          AddToken(htkComment, LStart, FPos);
        end;
      '[':
        begin
          while (FPos <= FLen) and not CharInSet(FText[FPos], [']', #10, #13]) do
            Inc(FPos);
          if Peek = ']' then
            Inc(FPos);
          AddToken(htkTag, LStart, FPos);
          SkipToLineEnd;
        end;
    else
      // key
      while (FPos <= FLen) and not CharInSet(FText[FPos], ['=', ':', #10, #13]) do
        Inc(FPos);
      LEnd := FPos;
      while (LEnd > LStart) and CharInSet(FText[LEnd - 1], [' ', #9]) do
        Dec(LEnd);
      if CharInSet(Peek, ['=', ':']) then
      begin
        AddToken(htkAttribute, LStart, LEnd);
        AddToken(htkOperator, FPos, FPos + 1);
        Inc(FPos);
        while (FPos <= FLen) and ((FText[FPos] = ' ') or (FText[FPos] = #9)) do
          Inc(FPos);
        LValueStart := FPos;
        SkipToLineEnd;
        LEnd := FPos;
        while (LEnd > LValueStart) and CharInSet(FText[LEnd - 1], [' ', #9]) do
          Dec(LEnd);
        LValue := Copy(FText, LValueStart, LEnd - LValueStart);
        if TryStrToFloat(LValue, LNumber, TFormatSettings.Invariant) then
          LKind := htkNumber
        else if SameText(LValue, 'true') or SameText(LValue, 'false') then
          LKind := htkKeyword
        else
          LKind := htkString;
        AddToken(LKind, LValueStart, LEnd);
      end
      else
        AddToken(htkAttribute, LStart, LEnd);
    end;
  end;
end;

{ TCWSHelpHighlighters }

class procedure TCWSHelpHighlighters.RegisterTokenizer(const AAliases: array of string;
  AClass: TCWSHelpCodeTokenizerClass);
var
  LAlias: string;
begin
  for LAlias in AAliases do
    GRegistry.AddOrSetValue(LAlias.Trim.ToLower, AClass);
end;

class procedure TCWSHelpHighlighters.UnregisterAlias(const AAlias: string);
begin
  GRegistry.Remove(AAlias.Trim.ToLower);
end;

class function TCWSHelpHighlighters.LanguageKey(const AInfo: string): string;
var
  LSpace: Integer;
begin
  Result := AInfo.Trim;
  if Result.StartsWith('{') then
    Result := Result.Substring(1).TrimLeft;
  LSpace := Result.IndexOfAny([' ', #9, '}', ',']);
  if LSpace >= 0 then
    Result := Result.Substring(0, LSpace);
  if Result.StartsWith('.') then
    Result := Result.Substring(1);
  if Result.StartsWith('language-') then
    Result := Result.Substring(9);
  Result := Result.ToLower;
end;

class function TCWSHelpHighlighters.Find(const ALanguage: string): TCWSHelpCodeTokenizerClass;
begin
  if not GRegistry.TryGetValue(LanguageKey(ALanguage), Result) then
    Result := nil;
end;

class function TCWSHelpHighlighters.IsSupported(const ALanguage: string): Boolean;
begin
  Result := Find(ALanguage) <> nil;
end;

class function TCWSHelpHighlighters.Tokenize(const ALanguage, ACode: string): TCWSHelpCodeTokens;
var
  LClass: TCWSHelpCodeTokenizerClass;
  LTokenizer: TCWSHelpCodeTokenizer;
begin
  Result := nil;
  LClass := Find(ALanguage);
  if LClass = nil then
    Exit;
  LTokenizer := LClass.Create;
  try
    Result := LTokenizer.Tokenize(ACode);
  finally
    LTokenizer.Free;
  end;
end;

class function TCWSHelpHighlighters.Languages: TArray<string>;
begin
  Result := GRegistry.Keys.ToArray;
  TArray.Sort<string>(Result);
end;

{ CWSHelpSplitTokensByLine }

function CWSHelpSplitTokensByLine(const ACode: string;
  const ATokens: TCWSHelpCodeTokens): TArray<TCWSHelpCodeTokens>;
var
  LLineStarts: TList<Integer>;
  LLists: TArray<TList<TCWSHelpCodeToken>>;
  LIndex, LLine, LStart, LEnd, LLineEnd: Integer;
  LToken: TCWSHelpCodeToken;
begin
  LLineStarts := TList<Integer>.Create;
  try
    LLineStarts.Add(0);
    for LIndex := 1 to Length(ACode) do
      if ACode[LIndex] = #10 then
        LLineStarts.Add(LIndex); // 0-based start of the next line
    SetLength(LLists, LLineStarts.Count);
    try
      for LIndex := 0 to High(LLists) do
        LLists[LIndex] := TList<TCWSHelpCodeToken>.Create;
      LLine := 0;
      for LToken in ATokens do
      begin
        LStart := LToken.StartPos;
        LEnd := LToken.EndPos;
        while (LLine + 1 < LLineStarts.Count) and (LLineStarts[LLine + 1] <= LStart) do
          Inc(LLine);
        while LStart < LEnd do
        begin
          if LLine + 1 < LLineStarts.Count then
            LLineEnd := LLineStarts[LLine + 1] - 1 // position of the #10
          else
            LLineEnd := Length(ACode);
          if LStart < LLineEnd then
            LLists[LLine].Add(TCWSHelpCodeToken.Create(LToken.Kind, LStart - LLineStarts[LLine],
              Min(LEnd, LLineEnd) - LStart));
          if LEnd <= LLineEnd then
            Break;
          if LLine + 1 >= LLineStarts.Count then
            Break;
          Inc(LLine);
          LStart := LLineStarts[LLine];
        end;
      end;
      SetLength(Result, Length(LLists));
      for LIndex := 0 to High(LLists) do
        Result[LIndex] := LLists[LIndex].ToArray;
    finally
      for LIndex := 0 to High(LLists) do
        LLists[LIndex].Free;
    end;
  finally
    LLineStarts.Free;
  end;
end;

initialization
  GRegistry := TDictionary<string, TCWSHelpCodeTokenizerClass>.Create;
  GPascalWords := BuildWordMap(PascalKeywords, PascalTypes);
  GSqlWords := BuildWordMap(SqlKeywords, SqlTypes);
  TCWSHelpHighlighters.RegisterTokenizer(['pascal', 'delphi', 'pas', 'objectpascal', 'dpr',
    'freepascal', 'fpc'], TCWSHelpPascalTokenizer);
  TCWSHelpHighlighters.RegisterTokenizer(['sql', 'mysql', 'tsql', 'pgsql', 'postgresql',
    'postgres', 'sqlite', 'plsql', 'firebird', 'interbase'], TCWSHelpSqlTokenizer);
  TCWSHelpHighlighters.RegisterTokenizer(['json', 'jsonc', 'json5'], TCWSHelpJsonTokenizer);
  TCWSHelpHighlighters.RegisterTokenizer(['xml', 'html', 'htm', 'xhtml', 'svg', 'xaml', 'xsd',
    'xsl', 'xslt', 'plist', 'dproj', 'groupproj'], TCWSHelpXmlTokenizer);
  TCWSHelpHighlighters.RegisterTokenizer(['ini', 'cfg', 'conf', 'properties', 'toml', 'reg'],
    TCWSHelpIniTokenizer);

finalization
  GSqlWords.Free;
  GPascalWords.Free;
  GRegistry.Free;

end.
