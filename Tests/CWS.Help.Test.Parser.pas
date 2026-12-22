unit CWS.Help.Test.Parser;

{ Parser tests: each construct is checked by comparing AST debug dumps. }

interface

uses
  CWS.Help.Test.Framework;

procedure RegisterParserTests(ARunner: TTestRunner);

implementation

uses
  System.SysUtils, System.StrUtils, System.Diagnostics, System.IOUtils,
  CWS.Help.Core.Document, CWS.Help.Core.Parser;

function DumpOf(const AMarkdown: string): string;
var
  LDocument: TCWSHelpDocument;
begin
  LDocument := TCWSHelpMarkdownParser.ParseText(AMarkdown);
  try
    Result := LDocument.Dump;
  finally
    LDocument.Free;
  end;
end;

procedure CheckDump(const AMarkdown: string; const AExpected: array of string);
begin
  CheckEquals(Lines(AExpected), DumpOf(AMarkdown), 'Markdown: ' + AMarkdown);
end;

procedure TestAtxHeadings;
begin
  CheckDump('# H1'#10'## H2 ##'#10'###### H6'#10'#NoHeading'#10'####### seven', [
    'Document',
    '  Heading level=1 id="h1"',
    '    Text "H1"',
    '  Heading level=2 id="h2"',
    '    Text "H2"',
    '  Heading level=6 id="h6"',
    '    Text "H6"',
    '  Paragraph',
    '    Text "#NoHeading"',
    '    SoftBreak',
    '    Text "####### seven"']);
end;

procedure TestSetextHeadings;
begin
  CheckDump('Title'#10'====='#10#10'Sub'#10'---', [
    'Document',
    '  Heading level=1 id="title"',
    '    Text "Title"',
    '  Heading level=2 id="sub"',
    '    Text "Sub"']);
end;

procedure TestBreaks;
begin
  CheckDump('a  '#10'b\'#10'c'#10'   d', [
    'Document',
    '  Paragraph',
    '    Text "a"',
    '    LineBreak',
    '    Text "b"',
    '    LineBreak',
    '    Text "c"',
    '    SoftBreak',
    '    Text "d"']);
end;

procedure TestEmphasis;
begin
  CheckDump('*a* **b** _c_ __d__ ***e*** ~~f~~ snake_case_x', [
    'Document',
    '  Paragraph',
    '    Emphasis',
    '      Text "a"',
    '    Text " "',
    '    Strong',
    '      Text "b"',
    '    Text " "',
    '    Emphasis',
    '      Text "c"',
    '    Text " "',
    '    Strong',
    '      Text "d"',
    '    Text " "',
    '    Emphasis',
    '      Strong',
    '        Text "e"',
    '    Text " "',
    '    Strikethrough',
    '      Text "f"',
    '    Text " snake_case_x"']);
  CheckDump('**bold *nested* text** and * not', [
    'Document',
    '  Paragraph',
    '    Strong',
    '      Text "bold "',
    '      Emphasis',
    '        Text "nested"',
    '      Text " text"',
    '    Text " and * not"']);
  CheckDump('~single~ ~~~triple~~~', [
    'Document',
    '  Paragraph',
    '    Text "~single~ ~~~triple~~~"']);
end;

procedure TestCodeSpans;
begin
  CheckDump('use `a  b` and `` x`y `` or `open', [
    'Document',
    '  Paragraph',
    '    Text "use "',
    '    InlineCode "a  b"',
    '    Text " and "',
    '    InlineCode "x`y"',
    '    Text " or `open"']);
  CheckDump('`*no* [link](x)`', [
    'Document',
    '  Paragraph',
    '    InlineCode "*no* [link](x)"']);
end;

procedure TestCodeBlocks;
begin
  CheckDump('```pascal'#10'begin'#10'  x;'#10'end;'#10'```'#10'~~~'#10'raw'#10'~~~~'#10 +
    '    indented'#10#10'    more', [
    'Document',
    '  CodeBlock info="pascal" "begin\n  x;\nend;"',
    '  CodeBlock "raw"',
    '  CodeBlock "indented\n\nmore"']);
  // Unclosed fence runs to the end of the document; indented code cannot
  // interrupt a paragraph.
  CheckDump('para'#10'    not code'#10#10'```'#10'open', [
    'Document',
    '  Paragraph',
    '    Text "para"',
    '    SoftBreak',
    '    Text "not code"',
    '  CodeBlock "open"']);
end;

procedure TestBlockQuotes;
begin
  CheckDump('> a'#10'> b'#10'lazy'#10#10'> outer'#10'> > inner', [
    'Document',
    '  BlockQuote',
    '    Paragraph',
    '      Text "a"',
    '      SoftBreak',
    '      Text "b"',
    '      SoftBreak',
    '      Text "lazy"',
    '  BlockQuote',
    '    Paragraph',
    '      Text "outer"',
    '    BlockQuote',
    '      Paragraph',
    '        Text "inner"']);
end;

procedure TestNestedLists;
begin
  CheckDump('- a'#10'- b'#10'  - c'#10'- d', [
    'Document',
    '  List bullet tight',
    '    ListItem',
    '      Paragraph',
    '        Text "a"',
    '    ListItem',
    '      Paragraph',
    '        Text "b"',
    '      List bullet tight',
    '        ListItem',
    '          Paragraph',
    '            Text "c"',
    '    ListItem',
    '      Paragraph',
    '        Text "d"']);
end;

procedure TestOrderedAndLooseLists;
begin
  CheckDump('3. x'#10'4. y', [
    'Document',
    '  List ordered start=3 tight',
    '    ListItem',
    '      Paragraph',
    '        Text "x"',
    '    ListItem',
    '      Paragraph',
    '        Text "y"']);
  CheckDump('- a'#10#10'- b', [
    'Document',
    '  List bullet loose',
    '    ListItem',
    '      Paragraph',
    '        Text "a"',
    '    ListItem',
    '      Paragraph',
    '        Text "b"']);
  CheckDump('1. item'#10#10'   continued'#10'2. next', [
    'Document',
    '  List ordered start=1 loose',
    '    ListItem',
    '      Paragraph',
    '        Text "item"',
    '      Paragraph',
    '        Text "continued"',
    '    ListItem',
    '      Paragraph',
    '        Text "next"']);
  // Different bullet char starts a new list.
  CheckDump('- a'#10'+ b', [
    'Document',
    '  List bullet tight',
    '    ListItem',
    '      Paragraph',
    '        Text "a"',
    '  List bullet tight',
    '    ListItem',
    '      Paragraph',
    '        Text "b"']);
end;

procedure TestListInterruptsParagraph;
begin
  CheckDump('para'#10'- item'#10#10'text'#10'2. no', [
    'Document',
    '  Paragraph',
    '    Text "para"',
    '  List bullet tight',
    '    ListItem',
    '      Paragraph',
    '        Text "item"',
    '  Paragraph',
    '    Text "text"',
    '    SoftBreak',
    '    Text "2. no"']);
end;

procedure TestTaskList;
begin
  CheckDump('- [ ] todo'#10'- [x] done'#10'- [y] none', [
    'Document',
    '  List bullet tight',
    '    ListItem task=unchecked',
    '      Paragraph',
    '        Text "todo"',
    '    ListItem task=checked',
    '      Paragraph',
    '        Text "done"',
    '    ListItem',
    '      Paragraph',
    '        Text "[y] none"']);
end;

procedure TestListWithBlocks;
begin
  CheckDump('- > q'#10'  > r'#10'- ```'#10'  code'#10'  ```', [
    'Document',
    '  List bullet tight',
    '    ListItem',
    '      BlockQuote',
    '        Paragraph',
    '          Text "q"',
    '          SoftBreak',
    '          Text "r"',
    '    ListItem',
    '      CodeBlock "code"']);
end;

procedure TestThematicBreaks;
begin
  CheckDump('a'#10#10'***'#10#10'- - -'#10'___', [
    'Document',
    '  Paragraph',
    '    Text "a"',
    '  ThematicBreak',
    '  ThematicBreak',
    '  ThematicBreak']);
end;

procedure TestLinks;
begin
  CheckDump('[t](http://x.com "T") [a](#sec) [b](topic:intro#s) [c](app:open?id=5) ' +
    '[d](<file name.md>) <https://auto.link> <me@x.org>', [
    'Document',
    '  Paragraph',
    '    Link url="http://x.com" kind=external title="T"',
    '      Text "t"',
    '    Text " "',
    '    Link url="#sec" kind=anchor',
    '      Text "a"',
    '    Text " "',
    '    Link url="topic:intro#s" kind=topic',
    '      Text "b"',
    '    Text " "',
    '    Link url="app:open?id=5" kind=app',
    '      Text "c"',
    '    Text " "',
    '    Link url="file name.md" kind=other',
    '      Text "d"',
    '    Text " "',
    '    Link url="https://auto.link" kind=external',
    '      Text "https://auto.link"',
    '    Text " "',
    '    Link url="mailto:me@x.org" kind=external',
    '      Text "me@x.org"']);
  CheckDump('*[a](u)* [*b*](v) [no link] [x]()', [
    'Document',
    '  Paragraph',
    '    Emphasis',
    '      Link url="u" kind=other',
    '        Text "a"',
    '    Text " "',
    '    Link url="v" kind=other',
    '      Emphasis',
    '        Text "b"',
    '    Text " [no link] "',
    '    Link url="" kind=other',
    '      Text "x"']);
end;

procedure TestReferenceLinks;
begin
  CheckDump('[x][ref] and [ref] and [Ref][] and [y][missing]'#10#10'[ref]: http://r.com ''Title''', [
    'Document',
    '  Paragraph',
    '    Link url="http://r.com" kind=external title="Title"',
    '      Text "x"',
    '    Text " and "',
    '    Link url="http://r.com" kind=external title="Title"',
    '      Text "ref"',
    '    Text " and "',
    '    Link url="http://r.com" kind=external title="Title"',
    '      Text "Ref"',
    '    Text " and [y][missing]"']);
end;

procedure TestBareUrls;
begin
  CheckDump('see https://example.com/x. and (http://a.b/c)', [
    'Document',
    '  Paragraph',
    '    Text "see "',
    '    Link url="https://example.com/x" kind=external',
    '      Text "https://example.com/x"',
    '    Text ". and ("',
    '    Link url="http://a.b/c" kind=external',
    '      Text "http://a.b/c"',
    '    Text ")"']);
end;

procedure TestImages;
begin
  CheckDump('![alt *t*](img.png "tt"){width=300 height=200} ![x](a.png){width=50px} ![y](b.png)', [
    'Document',
    '  Paragraph',
    '    Image src="img.png" alt="alt t" title="tt" width=300 height=200',
    '    Text " "',
    '    Image src="a.png" alt="x" width=50',
    '    Text " "',
    '    Image src="b.png" alt="y"']);
  CheckDump('[![logo](l.png)](https://x.org)', [
    'Document',
    '  Paragraph',
    '    Link url="https://x.org" kind=external',
    '      Image src="l.png" alt="logo"']);
end;

procedure TestTables;
begin
  CheckDump('| A | B | C |'#10'|:--|:-:|--:|'#10'| 1 | **2** | 3 |'#10'| x |', [
    'Document',
    '  Table columns=3 align=lcr',
    '    TableRow header',
    '      TableCell align=left',
    '        Text "A"',
    '      TableCell align=center',
    '        Text "B"',
    '      TableCell align=right',
    '        Text "C"',
    '    TableRow',
    '      TableCell align=left',
    '        Text "1"',
    '      TableCell align=center',
    '        Strong',
    '          Text "2"',
    '      TableCell align=right',
    '        Text "3"',
    '    TableRow',
    '      TableCell align=left',
    '        Text "x"',
    '      TableCell align=center',
    '      TableCell align=right']);
  CheckDump('intro'#10'a | b'#10'--- | ---'#10'c \| d | e'#10#10'after', [
    'Document',
    '  Paragraph',
    '    Text "intro"',
    '  Table columns=2 align=dd',
    '    TableRow header',
    '      TableCell',
    '        Text "a"',
    '      TableCell',
    '        Text "b"',
    '    TableRow',
    '      TableCell',
    '        Text "c | d"',
    '      TableCell',
    '        Text "e"',
    '  Paragraph',
    '    Text "after"']);
  // Header/delimiter cell count mismatch: not a table.
  CheckDump('| a | b |'#10'|---|', [
    'Document',
    '  Paragraph',
    '    Text "| a | b |"',
    '    SoftBreak',
    '    Text "|---|"']);
end;

procedure TestCallouts;
begin
  CheckDump('> [!WARNING] Be careful'#10'> text'#10#10'> [!note]'#10'> x'#10#10'> [!FOO]'#10'> y', [
    'Document',
    '  Callout kind=Warning title="Be careful"',
    '    Paragraph',
    '      Text "text"',
    '  Callout kind=Note',
    '    Paragraph',
    '      Text "x"',
    '  BlockQuote',
    '    Paragraph',
    '      Text "[!FOO]"',
    '      SoftBreak',
    '      Text "y"']);
  CheckDump('> [!TIP]'#10'>'#10'> - one'#10'> - two', [
    'Document',
    '  Callout kind=Tip',
    '    List bullet tight',
    '      ListItem',
    '        Paragraph',
    '          Text "one"',
    '      ListItem',
    '        Paragraph',
    '          Text "two"']);
end;

procedure TestHeadingIds;
const
  Polish = 'Za'#$017C#$00F3#$0142#$0107' g'#$0119#$015B'l'#$0105;
  PolishSlug = 'za'#$017C#$00F3#$0142#$0107'-g'#$0119#$015B'l'#$0105;
begin
  CheckDump('# Intro'#10'## Intro'#10'## Other {#custom}'#10'# ' + Polish + #10'## custom'#10 +
    '### Hello, World! -- 2.0'#10'#  ', [
    'Document',
    '  Heading level=1 id="intro"',
    '    Text "Intro"',
    '  Heading level=2 id="intro-1"',
    '    Text "Intro"',
    '  Heading level=2 id="custom" explicit',
    '    Text "Other"',
    '  Heading level=1 id="' + PolishSlug + '"',
    '    Text "' + Polish + '"',
    '  Heading level=2 id="custom-1"',
    '    Text "custom"',
    '  Heading level=3 id="hello-world-20"',
    '    Text "Hello, World! -- 2.0"',
    '  Heading level=1 id="section"']);
end;

procedure TestEscapesAndEntities;
begin
  CheckDump('\*not\* &amp; &copy; &#65; &#x42; &unknown; \q', [
    'Document',
    '  Paragraph',
    '    Text "*not* & '#$00A9' A B &unknown; \\q"']);
end;

procedure TestInlineHtml;
begin
  CheckDump('a<br>b<br />c <span>x</span>', [
    'Document',
    '  Paragraph',
    '    Text "a"',
    '    LineBreak',
    '    Text "b"',
    '    LineBreak',
    '    Text "c <span>x</span>"']);
end;

procedure TestNormalization;
begin
  CheckDump(#9'code'#13#10#13#10'a'#13'b'#13#10, [
    'Document',
    '  CodeBlock "code"',
    '  Paragraph',
    '    Text "a"',
    '    SoftBreak',
    '    Text "b"']);
  CheckDump('', ['Document']);
  CheckDump(#10#10'   '#10, ['Document']);
end;

procedure TestLinkTargets;
var
  LTarget: TCWSHelpLinkTarget;
begin
  LTarget := TCWSHelpLinkTarget.Parse('topic:intro#s');
  Check(LTarget.Kind = hlkInternalTopic, 'topic kind');
  CheckEquals('intro', LTarget.Topic, 'topic name');
  CheckEquals('s', LTarget.Anchor, 'topic anchor');
  LTarget := TCWSHelpLinkTarget.Parse('topic://setup');
  CheckEquals('setup', LTarget.Topic, 'topic:// form');
  LTarget := TCWSHelpLinkTarget.Parse('app://open?id=5&x=1');
  Check(LTarget.Kind = hlkApp, 'app kind');
  CheckEquals('open', LTarget.Action, 'app action');
  CheckEquals('id=5&x=1', LTarget.Params, 'app params');
  LTarget := TCWSHelpLinkTarget.Parse('#x');
  Check(LTarget.Kind = hlkAnchor, 'anchor kind');
  CheckEquals('x', LTarget.Anchor, 'anchor id');
  Check(TCWSHelpLinkTarget.Parse('HTTPS://X.org').Kind = hlkExternal, 'https upper case');
  Check(TCWSHelpLinkTarget.Parse('mailto:a@b.c').Kind = hlkExternal, 'mailto');
  Check(TCWSHelpLinkTarget.Parse('C:\docs\a.md').Kind = hlkOther, 'drive letter is not a scheme');
  Check(TCWSHelpLinkTarget.Parse('ftp://x').Kind = hlkOther, 'ftp is other');
  Check(TCWSHelpLinkTarget.Parse('page.md#a').Kind = hlkOther, 'relative path');
end;

procedure TestDocumentHelpers;
var
  LDocument: TCWSHelpDocument;
  LCount: Integer;
begin
  LDocument := TCWSHelpMarkdownParser.ParseText('## Sub'#10'# Main *title*'#10'text');
  try
    CheckEquals('Main title', LDocument.Title, 'Title');
    Check(LDocument.FindHeading('SUB') <> nil, 'FindHeading case-insensitive');
    Check(LDocument.FindHeading('nope') = nil, 'FindHeading missing');
    LCount := 0;
    LDocument.Walk(
      procedure(const ANode: TCWSHelpNode; var AContinue: Boolean)
      begin
        Inc(LCount);
      end);
    CheckEquals(9, LCount, 'Walk visits all nodes');
    CheckEquals('text', LDocument.LastChild.PlainText, 'PlainText');
  finally
    LDocument.Free;
  end;
end;

procedure TestFuzz;
const
  Alphabet = '*_`[]()!<>#-+ |~\&:x1'#10'  ';
var
  LSeed: Cardinal;
  LIteration, LIndex, LLength: Integer;
  LText: string;
  LDocument: TCWSHelpDocument;

  function NextRandom(AMax: Integer): Integer;
  begin
    LSeed := LSeed * 1103515245 + 12345;
    Result := Integer((LSeed shr 16) mod Cardinal(AMax));
  end;

begin
  LSeed := 42;
  for LIteration := 1 to 1500 do
  begin
    LLength := NextRandom(120);
    SetLength(LText, LLength);
    for LIndex := 1 to LLength do
      LText[LIndex] := Alphabet[1 + NextRandom(Length(Alphabet))];
    LDocument := TCWSHelpMarkdownParser.ParseText(LText);
    try
      Check(LDocument.Dump <> '', 'dump');
    finally
      LDocument.Free;
    end;
  end;
end;

procedure TestPathologicalInput;
var
  LDocument: TCWSHelpDocument;
  LWatch: TStopwatch;
begin
  LWatch := TStopwatch.StartNew;
  LDocument := TCWSHelpMarkdownParser.ParseText(StringOfChar('*', 5000) + ' x ' +
    StringOfChar('_', 5000) + #10#10 + StringOfChar('[', 3000) + StringOfChar(']', 3000) + #10#10 +
    StringOfChar('>', 300) + ' deep' + #10#10 + DupeString('- ', 200) + 'nested');
  try
    Check(LDocument.ChildCount = 4, 'blocks');
  finally
    LDocument.Free;
  end;
  Check(LWatch.ElapsedMilliseconds < 3000, 'pathological input parsed quickly: ' +
    IntToStr(LWatch.ElapsedMilliseconds) + ' ms');
end;

procedure TestSampleDocument;
var
  LFileName: string;
  LDocument: TCWSHelpDocument;
  LCallouts, LTables, LTasks, LImages, LLinks: Integer;
begin
  LFileName := ExpandFileName(ExtractFilePath(ParamStr(0)) + '..\..\Samples\Content\example.md');
  Check(FileExists(LFileName), 'sample exists: ' + LFileName);
  LDocument := TCWSHelpMarkdownParser.ParseText(TFile.ReadAllText(LFileName, TEncoding.UTF8));
  try
    LCallouts := 0;
    LTables := 0;
    LTasks := 0;
    LImages := 0;
    LLinks := 0;
    LDocument.Walk(
      procedure(const ANode: TCWSHelpNode; var AContinue: Boolean)
      begin
        case ANode.Kind of
          hnkCallout: Inc(LCallouts);
          hnkTable: Inc(LTables);
          hnkImage: Inc(LImages);
          hnkLink: Inc(LLinks);
          hnkListItem:
            if TCWSHelpListItem(ANode).TaskState <> htsNone then
              Inc(LTasks);
        end;
      end);
    CheckEquals(5, LCallouts, 'callouts');
    CheckEquals(2, LTables, 'tables');
    CheckEquals(3, LTasks, 'task items');
    CheckEquals(3, LImages, 'images');
    CheckEquals(12, LLinks, 'links');
    Check(LDocument.FindHeading('tables') <> nil, 'explicit id');
    Check(LDocument.FindHeading('same-title-1') <> nil, 'unique slug');
  finally
    LDocument.Free;
  end;
end;

procedure RegisterParserTests(ARunner: TTestRunner);
begin
  ARunner.Add('Parser.SampleDocument', TestSampleDocument);
  ARunner.Add('Parser.PathologicalInput', TestPathologicalInput);
  ARunner.Add('Parser.AtxHeadings', TestAtxHeadings);
  ARunner.Add('Parser.SetextHeadings', TestSetextHeadings);
  ARunner.Add('Parser.Breaks', TestBreaks);
  ARunner.Add('Parser.Emphasis', TestEmphasis);
  ARunner.Add('Parser.CodeSpans', TestCodeSpans);
  ARunner.Add('Parser.CodeBlocks', TestCodeBlocks);
  ARunner.Add('Parser.BlockQuotes', TestBlockQuotes);
  ARunner.Add('Parser.NestedLists', TestNestedLists);
  ARunner.Add('Parser.OrderedAndLooseLists', TestOrderedAndLooseLists);
  ARunner.Add('Parser.ListInterruptsParagraph', TestListInterruptsParagraph);
  ARunner.Add('Parser.TaskList', TestTaskList);
  ARunner.Add('Parser.ListWithBlocks', TestListWithBlocks);
  ARunner.Add('Parser.ThematicBreaks', TestThematicBreaks);
  ARunner.Add('Parser.Links', TestLinks);
  ARunner.Add('Parser.ReferenceLinks', TestReferenceLinks);
  ARunner.Add('Parser.BareUrls', TestBareUrls);
  ARunner.Add('Parser.Images', TestImages);
  ARunner.Add('Parser.Tables', TestTables);
  ARunner.Add('Parser.Callouts', TestCallouts);
  ARunner.Add('Parser.HeadingIds', TestHeadingIds);
  ARunner.Add('Parser.EscapesAndEntities', TestEscapesAndEntities);
  ARunner.Add('Parser.InlineHtml', TestInlineHtml);
  ARunner.Add('Parser.Normalization', TestNormalization);
  ARunner.Add('Parser.LinkTargets', TestLinkTargets);
  ARunner.Add('Parser.DocumentHelpers', TestDocumentHelpers);
  ARunner.Add('Parser.Fuzz', TestFuzz);
end;

end.
