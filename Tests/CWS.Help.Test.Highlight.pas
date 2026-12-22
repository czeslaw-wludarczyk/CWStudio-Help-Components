unit CWS.Help.Test.Highlight;

{ Syntax highlighting: tokenizers per language, registry, line splitting,
  token styles in the style sheet and coloured code runs in the layout. }

interface

uses
  CWS.Help.Test.Framework;

procedure RegisterHighlightTests(ARunner: TTestRunner);

implementation

uses
  System.SysUtils, System.Types, System.UITypes,
  CWS.Help.Core.Types, CWS.Help.Core.Document, CWS.Help.Core.Parser, CWS.Help.Core.Style,
  CWS.Help.Core.Canvas, CWS.Help.Core.Layout.Types, CWS.Help.Core.Layout,
  CWS.Help.Core.Highlight, CWS.Help.Test.FakeCanvas;

/// "Kind:text Kind:text ..." for all tokens (gaps are not listed).
function DumpTokens(const ALanguage, ACode: string): string;
var
  LToken: TCWSHelpCodeToken;
  LParts: TArray<string>;
begin
  LParts := nil;
  for LToken in TCWSHelpHighlighters.Tokenize(ALanguage, ACode) do
    LParts := LParts + [CWSHelpTokenKindNames[LToken.Kind] + ':' +
      Copy(ACode, LToken.StartPos + 1, LToken.Length)];
  Result := string.Join(' ', LParts);
end;

procedure TestPascal;
begin
  CheckEquals(
    'Keyword:unit Identifier:Foo Operator:; Comment:// c Directive:{$IFDEF X} Identifier:x ' +
    'Operator::= Number:$FF Operator:+ Number:1.5e3 Operator:; Identifier:s Operator::= ' +
    'String:''it''''s''#13#10 Operator:; Type:TFoo Operator:( Identifier:Self Operator:) ' +
    'Operator:. Identifier:Run Operator:; Comment:(* c *) Comment:{ c } Keyword:END Type:Integer',
    DumpTokens('pascal', 'unit Foo; // c'#10'{$IFDEF X} x := $FF + 1.5e3; s := ''it''''s''#13#10; ' +
    'TFoo(Self).Run; (* c *) { c } END Integer'), 'pascal tokens');
  CheckEquals('Directive:(*$R+*) Identifier:&begin Operator:.. Number:%101 Operator:<> Identifier:'#$0105'b',
    DumpTokens('delphi', '(*$R+*) &begin .. %101 <> '#$0105'b'), 'delphi alias, unicode ident');
end;

procedure TestSql;
begin
  CheckEquals(
    'Keyword:SELECT Identifier:id Operator:, Identifier:"Full Name" Keyword:FROM Identifier:users ' +
    'Keyword:WHERE Identifier:age Operator:>= Number:18 Keyword:and Identifier:city Operator:= ' +
    'String:''O''''Neil'' Comment:-- c',
    DumpTokens('sql', 'SELECT id, "Full Name" FROM users WHERE age >= 18 and city = ''O''''Neil'' -- c'),
    'select');
  CheckEquals(
    'Keyword:CREATE Keyword:TABLE Identifier:t Operator:( Identifier:x Type:INT Operator:, ' +
    'Identifier:y Type:varchar Operator:( Number:10 Operator:) Operator:) Comment:/* b'#10'c */',
    DumpTokens('mysql', 'CREATE TABLE t (x INT, y varchar(10)) /* b'#10'c */'), 'create table');
end;

procedure TestJson;
begin
  CheckEquals(
    'Operator:{ Attribute:"name" Operator:: String:"a\"b" Operator:, Attribute:"n" Operator:: ' +
    'Number:-1.5e2 Operator:, Attribute:"ok" Operator:: Keyword:true Operator:, Attribute:"a" ' +
    'Operator:: Operator:[ Keyword:null Operator:] Operator:} Comment:// c',
    DumpTokens('json', '{"name": "a\"b", "n": -1.5e2, "ok": true, "a" : [null]} // c'), 'json');
end;

procedure TestXml;
begin
  CheckEquals(
    'Directive:<?xml version="1.0"?> Comment:<!-- c --> Tag:<a Attribute:href Operator:= ' +
    'String:"x y" Attribute:disabled Tag:> Keyword:&amp; Tag:<b Tag:/> Tag:</a Tag:> ' +
    'String:<![CDATA[<x>]]> Directive:<!DOCTYPE html>',
    DumpTokens('html', '<?xml version="1.0"?><!-- c --><a href="x y" disabled>T &amp; <b/></a>' +
    '<![CDATA[<x>]]><!DOCTYPE html>'), 'xml');
  CheckEquals('Tag:<p Attribute:class Operator:= String:big Tag:> Tag:</p Tag:>',
    DumpTokens('xml', '<p class=big>x</p>'), 'unquoted attribute value');
end;

procedure TestIni;
begin
  CheckEquals(
    'Comment:; comment Tag:[Section] Attribute:Key Operator:= String:Some value Attribute:Count ' +
    'Operator:= Number:10 Comment:# other Attribute:Flag Operator:: Keyword:true',
    DumpTokens('ini', '; comment'#10'[Section]'#10'  Key = Some value  '#10'Count=10'#13#10 +
    '# other'#10'Flag: true'), 'ini');
end;

procedure TestRegistry;
begin
  Check(TCWSHelpHighlighters.Find('Delphi') = TCWSHelpPascalTokenizer, 'alias case-insensitive');
  Check(TCWSHelpHighlighters.Find('{.pascal}') = TCWSHelpPascalTokenizer, 'pandoc form');
  Check(TCWSHelpHighlighters.Find('language-json') = TCWSHelpJsonTokenizer, 'language- prefix');
  Check(TCWSHelpHighlighters.Find('sql title="x"') = TCWSHelpSqlTokenizer, 'info string');
  Check(TCWSHelpHighlighters.Find('cobol') = nil, 'unknown');
  Check(not TCWSHelpHighlighters.IsSupported(''), 'empty');
  CheckEquals(0, Length(TCWSHelpHighlighters.Tokenize('cobol', 'MOVE A TO B')), 'generic fallback');
  TCWSHelpHighlighters.RegisterTokenizer(['mylang'], TCWSHelpIniTokenizer);
  try
    Check(TCWSHelpHighlighters.IsSupported('MyLang'), 'custom alias');
  finally
    TCWSHelpHighlighters.UnregisterAlias('mylang');
  end;
  Check(not TCWSHelpHighlighters.IsSupported('mylang'), 'unregistered');
  Check(Length(TCWSHelpHighlighters.Languages) >= 10, 'languages');
end;

procedure TestSplitByLine;
var
  LCode: string;
  LLines: TArray<TCWSHelpCodeTokens>;
begin
  LCode := 'a (* x'#10'y *) b'#10#10'c';
  LLines := CWSHelpSplitTokensByLine(LCode, TCWSHelpHighlighters.Tokenize('pascal', LCode));
  CheckEquals(4, Length(LLines), 'line count');
  CheckEquals(2, Length(LLines[0]), 'line 0 tokens');
  Check(LLines[0][1].Kind = htkComment, 'comment kind');
  CheckEquals(2, LLines[0][1].StartPos, 'comment start');
  CheckEquals(4, LLines[0][1].Length, 'comment part 1');
  CheckEquals(0, LLines[1][0].StartPos, 'continuation start');
  CheckEquals(4, LLines[1][0].Length, 'comment part 2');
  CheckEquals(5, LLines[1][1].StartPos, 'b');
  CheckEquals(0, Length(LLines[2]), 'empty line');
  CheckEquals(0, LLines[3][0].StartPos, 'c');
end;

procedure TestStyleJsonRoundTrip;
var
  LSource, LTarget: TCWSHelpStyleSheet;
  LKind: TCWSHelpTokenKind;
begin
  LSource := TCWSHelpStyleSheet.Create;
  LTarget := TCWSHelpStyleSheet.Create;
  try
    Check(LSource.TokenStyle(htkText) = nil, 'no style for plain text');
    Check(LSource.TokenStyle(htkKeyword) = LSource.CodeKeyword, 'keyword style');
    Check(LSource.TokenStyle(htkType) = LSource.CodeType, 'type style');
    Check(hfsBold in LSource.CodeKeyword.FontStyles, 'keywords bold');
    Check(hfsItalic in LSource.CodeComment.FontStyles, 'comments italic');
    for LKind := htkKeyword to High(TCWSHelpTokenKind) do
      if LKind <> htkIdentifier then
        Check(not CWSHelpIsNullColor(LSource.TokenStyle(LKind).Color),
          'light colour ' + CWSHelpTokenKindNames[LKind]);
    LSource.LoadPreset(hspDark);
    CheckEquals('#FFFF7B72', CWSHelpColorToString(LSource.CodeKeyword.Color), 'dark keyword');
    LSource.CodeString.Color := $FF112233;
    LSource.CodeNumber.FontStyles := [hfsUnderline];
    LTarget.LoadFromJSON(LSource.SaveToJSON);
    CheckEquals(LSource.SaveToJSON, LTarget.SaveToJSON, 'round trip');
    Check(LTarget.CodeString.Color = $FF112233, 'string colour');
    Check(LTarget.CodeNumber.FontStyles = [hfsUnderline], 'number styles');
    LTarget.LoadFromJSON('{"CodeComment": {"Color": "#00FF00", "FontStyles": []}}');
    Check(LTarget.CodeComment.Color = $FF00FF00, 'partial token style');
    Check(LTarget.CodeComment.FontStyles = [], 'styles cleared');
    Check(LTarget.CodeKeyword.Color = LSource.CodeKeyword.Color, 'others untouched');
  finally
    LTarget.Free;
    LSource.Free;
  end;
end;

type
  TCodeFixture = class
  private
    FDocument: TCWSHelpDocument;
    FSheet: TCWSHelpStyleSheet;
    FLayout: TCWSHelpLayout;
    FCanvas: ICWSHelpCanvas;
  public
    constructor Create(const AMarkdown: string; AHighlight: Boolean);
    destructor Destroy; override;
    function FindRun(const AText: string): TCWSHelpRun;
    property Layout: TCWSHelpLayout read FLayout;
    property Sheet: TCWSHelpStyleSheet read FSheet;
  end;

constructor TCodeFixture.Create(const AMarkdown: string; AHighlight: Boolean);
begin
  inherited Create;
  FDocument := TCWSHelpMarkdownParser.ParseText(AMarkdown);
  FSheet := TCWSHelpStyleSheet.Create;
  FSheet.CodeBlock.FontFamily := 'FakeMono';
  FSheet.CodeBlock.FontSize := 10;
  FSheet.CodeBlock.Color := $FF000001;
  FSheet.Body.Padding.SetAll(0, 0, 0, 0);
  FSheet.CodeBlock.Padding.SetAll(0, 0, 0, 0);
  FCanvas := TFakeCanvas.Create;
  FLayout := TCWSHelpLayout.Create;
  FLayout.HighlightCode := AHighlight;
  FLayout.Build(FDocument, FSheet, FCanvas, 600);
end;

destructor TCodeFixture.Destroy;
begin
  FLayout.Free;
  FCanvas := nil;
  FSheet.Free;
  FDocument.Free;
  inherited;
end;

function TCodeFixture.FindRun(const AText: string): TCWSHelpRun;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FLayout.DisplayList.RunCount - 1 do
    if FLayout.DisplayList.Runs[LIndex].Text = AText then
      Exit(FLayout.DisplayList.Runs[LIndex]);
  Fail('Run not found: "' + AText + '"');
  Result := Default(TCWSHelpRun);
end;

procedure TestLayoutHighlight;
var
  LFixture: TCodeFixture;
  LRun: TCWSHelpRun;
  LPlain: string;
begin
  LFixture := TCodeFixture.Create('```pascal'#10'begin x := 1; end;'#10'  // done'#10'```', True);
  try
    LRun := LFixture.FindRun('begin');
    Check(LRun.Font.Color = LFixture.Sheet.CodeKeyword.Color, 'keyword colour');
    Check(hfsBold in LRun.Font.Styles, 'keyword bold');
    CheckEquals('FakeMono', LRun.Font.Family, 'code font kept');
    CheckFloat(0, LRun.Rect.Left, 'first run at left');
    LRun := LFixture.FindRun(' x ');
    Check(LRun.Font.Color = $FF000001, 'identifier inherits code colour');
    LRun := LFixture.FindRun('1');
    Check(LRun.Font.Color = LFixture.Sheet.CodeNumber.Color, 'number colour');
    CheckFloat(11 * 0.6 * 10, LRun.Rect.Left, 'runs placed consecutively');
    LRun := LFixture.FindRun('// done');
    Check(hfsItalic in LRun.Font.Styles, 'comment italic');
    LPlain := LFixture.Layout.PlainText;
    CheckEquals('begin x := 1; end;'#10'  // done'#10, LPlain, 'plain text unchanged');
  finally
    LFixture.Free;
  end;
  LFixture := TCodeFixture.Create('```pascal'#10'begin x := 1; end;'#10'```', False);
  try
    LRun := LFixture.FindRun('begin x := 1; end;');
    Check(LRun.Font.Color = $FF000001, 'HighlightCode = False');
  finally
    LFixture.Free;
  end;
  LFixture := TCodeFixture.Create('```cobol'#10'MOVE A TO B'#10'```', True);
  try
    LFixture.FindRun('MOVE A TO B');
  finally
    LFixture.Free;
  end;
end;

procedure TestLayoutHighlightWrap;
var
  LDocument: TCWSHelpDocument;
  LSheet: TCWSHelpStyleSheet;
  LLayout: TCWSHelpLayout;
  LCanvas: ICWSHelpCanvas;
  LText: string;
  LIndex: Integer;
begin
  LDocument := TCWSHelpMarkdownParser.ParseText('```sql'#10'SELECT aaaa, bbbb FROM cccc'#10'```');
  LSheet := TCWSHelpStyleSheet.Create;
  LLayout := TCWSHelpLayout.Create;
  try
    LSheet.CodeBlock.FontFamily := 'FakeMono';
    LSheet.CodeBlock.FontSize := 10;
    LSheet.Body.Padding.SetAll(0, 0, 0, 0);
    LSheet.CodeBlock.Padding.SetAll(0, 0, 0, 0);
    LCanvas := TFakeCanvas.Create;
    LLayout.WrapCodeBlocks := True;
    LLayout.Build(LDocument, LSheet, LCanvas, 60); // 10 chars per line
    LText := '';
    for LIndex := 0 to LLayout.DisplayList.RunCount - 1 do
      LText := LText + LLayout.DisplayList.Runs[LIndex].Text + '|';
    CheckEquals('SELECT| aaa|a|,| bbbb |FR|OM| cccc|', LText, 'spans split at wrap points');
    Check(LLayout.DisplayList.LineCount = 3, 'three lines');
  finally
    LLayout.Free;
    LCanvas := nil;
    LSheet.Free;
    LDocument.Free;
  end;
end;

procedure RegisterHighlightTests(ARunner: TTestRunner);
begin
  ARunner.Add('Highlight.Pascal', TestPascal);
  ARunner.Add('Highlight.Sql', TestSql);
  ARunner.Add('Highlight.Json', TestJson);
  ARunner.Add('Highlight.Xml', TestXml);
  ARunner.Add('Highlight.Ini', TestIni);
  ARunner.Add('Highlight.Registry', TestRegistry);
  ARunner.Add('Highlight.SplitByLine', TestSplitByLine);
  ARunner.Add('Highlight.StyleJsonRoundTrip', TestStyleJsonRoundTrip);
  ARunner.Add('Highlight.Layout', TestLayoutHighlight);
  ARunner.Add('Highlight.LayoutWrap', TestLayoutHighlightWrap);
end;

end.
