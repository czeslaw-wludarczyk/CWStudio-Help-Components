unit CWS.Help.Test.Layout;

{ Layout engine tests with a fake fixed-pitch canvas
  (char width = 0.6 * size, ascent 0.8 * size, descent 0.2 * size). }

interface

uses
  CWS.Help.Test.Framework;

procedure RegisterLayoutTests(ARunner: TTestRunner);

implementation

uses
  System.SysUtils, System.Types, System.UITypes, System.Diagnostics,
  CWS.Help.Core.Types, CWS.Help.Core.Document, CWS.Help.Core.Parser, CWS.Help.Core.Style,
  CWS.Help.Core.Canvas, CWS.Help.Core.Layout.Types, CWS.Help.Core.Layout,
  CWS.Help.Test.FakeCanvas;

type
  /// Owns document, style sheet, layout and fake canvas of one test.
  TFixture = class
  private
    FDocument: TCWSHelpDocument;
    FSheet: TCWSHelpStyleSheet;
    FLayout: TCWSHelpLayout;
    FCanvasObject: TFakeCanvas;
    FCanvas: ICWSHelpCanvas;
  public
    constructor Create(const AMarkdown: string; AWidth: Single;
      const AProvider: ICWSHelpImageProvider = nil; AWrapCode: Boolean = False);
    destructor Destroy; override;
    function Data: TCWSHelpLayoutData;
    function FindRun(const AText: string): TCWSHelpRun;
    property Layout: TCWSHelpLayout read FLayout;
    property Sheet: TCWSHelpStyleSheet read FSheet;
    property Canvas: TFakeCanvas read FCanvasObject;
  end;

/// Style sheet with simple metrics: body 10pt, line height 1, no page padding.
procedure SetupTestSheet(ASheet: TCWSHelpStyleSheet);
var
  LLevel: Integer;
begin
  ASheet.BeginUpdate;
  try
    ASheet.Body.FontFamily := 'Fake';
    ASheet.Body.FontSize := 10;
    ASheet.Body.LineHeight := 1;
    ASheet.Body.Padding.SetAll(0, 0, 0, 0);
    ASheet.Paragraph.Margin.SetAll(0, 0, 0, 10);
    for LLevel := 1 to 6 do
    begin
      ASheet.HeadingStyle(LLevel).LineHeight := 1;
      ASheet.HeadingStyle(LLevel).Margin.SetAll(0, 10, 0, 10);
      ASheet.HeadingStyle(LLevel).Padding.SetAll(0, 0, 0, 0);
      ASheet.HeadingStyle(LLevel).BorderWidth := 0;
    end;
    ASheet.InlineCode.FontFamily := 'FakeMono';
    ASheet.CodeBlock.FontFamily := 'FakeMono';
    ASheet.CodeBlock.FontSize := 10;
    ASheet.CodeBlock.LineHeight := 1;
    ASheet.CodeBlock.Padding.SetAll(10, 10, 10, 10);
    ASheet.Table.BorderWidth := 1;
    ASheet.TableCell.Padding.SetAll(10, 5, 10, 5);
    ASheet.TableCell.LineHeight := 1;
    ASheet.ListIndent := 20;
    ASheet.ListItemSpacing := 0;
    ASheet.ListMarker.Padding.SetAll(0, 0, 6, 0);
  finally
    ASheet.EndUpdate;
  end;
end;

{ TFixture }

constructor TFixture.Create(const AMarkdown: string; AWidth: Single;
  const AProvider: ICWSHelpImageProvider; AWrapCode: Boolean);
begin
  inherited Create;
  FDocument := TCWSHelpMarkdownParser.ParseText(AMarkdown);
  FSheet := TCWSHelpStyleSheet.Create;
  SetupTestSheet(FSheet);
  FCanvasObject := TFakeCanvas.Create;
  FCanvas := FCanvasObject;
  FLayout := TCWSHelpLayout.Create;
  FLayout.ImageProvider := AProvider;
  FLayout.WrapCodeBlocks := AWrapCode;
  FLayout.Build(FDocument, FSheet, FCanvas, AWidth);
end;

destructor TFixture.Destroy;
begin
  FLayout.Free;
  FCanvas := nil;
  FSheet.Free;
  FDocument.Free;
  inherited;
end;

function TFixture.Data: TCWSHelpLayoutData;
begin
  Result := FLayout.DisplayList;
end;

function TFixture.FindRun(const AText: string): TCWSHelpRun;
var
  LIndex: Integer;
begin
  for LIndex := 0 to Data.RunCount - 1 do
    if Data.Runs[LIndex].Text = AText then
      Exit(Data.Runs[LIndex]);
  Fail('Run not found: "' + AText + '"');
  Result := Default(TCWSHelpRun);
end;

{ Tests }

procedure TestWordWrap;
var
  LFixture: TFixture;
begin
  LFixture := TFixture.Create('aaaa bbbb cccc dddd', 60);
  try
    CheckEquals(2, LFixture.Data.LineCount, 'line count');
    CheckEquals('aaaa bbbb', LFixture.Data.Runs[0].Text, 'first line');
    CheckEquals('cccc dddd', LFixture.Data.Runs[1].Text, 'second line');
    CheckFloat(10, LFixture.Data.Runs[1].Rect.Top, 'second line top');
    CheckFloat(54, LFixture.Data.Runs[0].Rect.Width, 'run width');
    CheckEquals('aaaa bbbb cccc dddd'#10, LFixture.Layout.PlainText, 'plain text keeps wrap space');
    CheckFloat(20, LFixture.Layout.ContentHeight, 'content height');
  finally
    LFixture.Free;
  end;
end;

procedure TestLongWordBreak;
var
  LFixture: TFixture;
begin
  LFixture := TFixture.Create('abcdefghijkl', 30);
  try
    CheckEquals(3, LFixture.Data.LineCount, 'line count');
    CheckEquals('abcde', LFixture.Data.Runs[0].Text, 'piece 1');
    CheckEquals('fghij', LFixture.Data.Runs[1].Text, 'piece 2');
    CheckEquals('kl', LFixture.Data.Runs[2].Text, 'piece 3');
    CheckEquals('abcdefghijkl'#10, LFixture.Layout.PlainText, 'no extra chars');
  finally
    LFixture.Free;
  end;
end;

procedure TestMixedStylesBaseline;
var
  LFixture: TFixture;
  LIndex: Integer;
  LCode: TCWSHelpRun;
begin
  LFixture := TFixture.Create('a **b** `c`', 500);
  try
    CheckEquals(1, LFixture.Data.LineCount, 'single line');
    CheckEquals(4, LFixture.Data.RunCount, 'run count');
    for LIndex := 0 to LFixture.Data.RunCount - 1 do
      CheckFloat(8, LFixture.Data.Runs[LIndex].Baseline, 'common baseline');
    Check(hfsBold in LFixture.FindRun('b').Font.Styles, 'bold run');
    LCode := LFixture.FindRun('c');
    CheckFloat(9, LCode.Font.Size, 'code size');
    CheckFloat(8 - 7.2, LCode.Rect.Top, 'code top aligned on baseline');
    CheckFloat(LFixture.FindRun('b').Rect.Right + 6, LCode.Rect.Left, 'code after space');
  finally
    LFixture.Free;
  end;
end;

procedure TestListIndentation;
var
  LFixture: TFixture;
  LMarker, LContent: TCWSHelpRun;
begin
  LFixture := TFixture.Create('- one'#10'- two', 500);
  try
    LMarker := LFixture.Data.Runs[0];
    LContent := LFixture.FindRun('one');
    CheckEquals(#$2022, LMarker.Text, 'bullet');
    CheckFloat(20, LContent.Rect.Left, 'content indent');
    CheckFloat(14, LMarker.Rect.Right, 'marker right edge');
    CheckFloat(LContent.Baseline, LMarker.Baseline, 'marker baseline');
    CheckFloat(10, LFixture.FindRun('two').Rect.Top, 'tight list item');
    CheckEquals(#$2022' one'#10#$2022' two'#10, LFixture.Layout.PlainText, 'plain text');
  finally
    LFixture.Free;
  end;

  LFixture := TFixture.Create('- a'#10'  - b'#10'    - c', 500);
  try
    CheckFloat(40, LFixture.FindRun('b').Rect.Left, 'nested indent');
    CheckFloat(60, LFixture.FindRun('c').Rect.Left, 'second level indent');
    CheckEquals(#$25E6, LFixture.Data.Runs[2].Text, 'level 2 bullet');
  finally
    LFixture.Free;
  end;

  LFixture := TFixture.Create('9. x'#10'10. y', 500);
  try
    CheckEquals('9.', LFixture.Data.Runs[0].Text, 'number marker');
    CheckEquals('10.', LFixture.Data.Runs[2].Text, 'second number');
    CheckFloat(14, LFixture.Data.Runs[2].Rect.Right, 'numbers right aligned');
  finally
    LFixture.Free;
  end;

  LFixture := TFixture.Create('- [x] done'#10'- [ ] todo', 500);
  try
    CheckEquals('[x] done'#10'[ ] todo'#10, LFixture.Layout.PlainText, 'task plain text');
    CheckFloat(20, LFixture.FindRun('done').Rect.Left, 'task content indent');
  finally
    LFixture.Free;
  end;
end;

procedure TestTableColumns;
var
  LFixture: TFixture;
  LIndex: Integer;
begin
  LFixture := TFixture.Create('| a | bbbbbbbbbb |'#10'|---|---|'#10'| c | d |', 500);
  try
    CheckFloat(11, LFixture.FindRun('a').Rect.Left, 'col 1 x');
    CheckFloat(38, LFixture.FindRun('bbbbbbbbbb').Rect.Left, 'col 2 x');
    CheckFloat(11, LFixture.FindRun('c').Rect.Left, 'row 2 col 1 x');
    CheckFloat(38, LFixture.FindRun('d').Rect.Left, 'row 2 col 2 x');
    CheckFloat(27, LFixture.FindRun('c').Rect.Top, 'row 2 top');
    CheckFloat(43, LFixture.Layout.ContentHeight, 'table height');
    CheckEquals('a'#9'bbbbbbbbbb'#10'c'#9'd'#10, LFixture.Layout.PlainText, 'table plain text');
  finally
    LFixture.Free;
  end;

  // Narrow: columns shrink, content wraps, nothing overflows.
  LFixture := TFixture.Create('| a long header | bbbbbbbbbbbbbbbbbbbb |'#10'|---|---|'#10'| c | d |', 80);
  try
    for LIndex := 0 to LFixture.Data.RunCount - 1 do
      Check(LFixture.Data.Runs[LIndex].Rect.Right <= 80.01, 'run inside table width');
    CheckFloat(80, LFixture.Layout.ContentWidth, 'no horizontal overflow');
    Check(LFixture.Data.LineCount > 4, 'cells wrapped');
  finally
    LFixture.Free;
  end;

  // Alignment.
  LFixture := TFixture.Create('| left | right |'#10'|:---|---:|'#10'| x | y |', 500);
  try
    // col 2 natural width = 5 chars (30) + 20 padding; "y" right aligned.
    CheckFloat(LFixture.FindRun('right').Rect.Right, LFixture.FindRun('y').Rect.Right, 'right aligned');
  finally
    LFixture.Free;
  end;
end;

procedure TestAnchors;
var
  LFixture: TFixture;
  LY: Single;
begin
  LFixture := TFixture.Create('# A'#10#10'para'#10#10'## B {#bee}', 500);
  try
    Check(LFixture.Layout.GetAnchorY('a', LY), 'anchor a');
    CheckFloat(0, LY, 'anchor a y');
    Check(LFixture.Layout.GetAnchorY('#BEE', LY), 'anchor bee (case-insensitive, # prefix)');
    CheckFloat(50, LY, 'anchor bee y');
    CheckFloat(LFixture.Data.Bands[2].Top, LY, 'anchor = band top');
    Check(not LFixture.Layout.GetAnchorY('zzz', LY), 'missing anchor');
  finally
    LFixture.Free;
  end;
end;

procedure TestHitTest;
var
  LFixture: TFixture;
  LHit: TCWSHelpHitInfo;
  LLink: TCWSHelpRun;
begin
  LFixture := TFixture.Create('click [here](topic:x#y "Go") now'#10#10'[web](https://e.org)', 500);
  try
    LLink := LFixture.FindRun('here');
    CheckFloat(36, LLink.Rect.Left, 'link x');
    LHit := LFixture.Layout.HitTest(PointF(48, 5));
    Check(LHit.Kind = hhkLink, 'link hit');
    Check(LHit.Link.Kind = hlkInternalTopic, 'topic link');
    CheckEquals('x', LHit.Link.Topic, 'topic');
    CheckEquals('y', LHit.Link.Anchor, 'anchor');
    CheckEquals('Go', LHit.LinkTitle, 'title');
    CheckEquals(8, LHit.TextPos, 'text pos inside link');
    LHit := LFixture.Layout.HitTest(PointF(10, 5));
    Check(LHit.Kind = hhkText, 'plain text hit');
    LHit := LFixture.Layout.HitTest(PointF(400, 5));
    Check(LHit.Kind = hhkNone, 'right of text');
    LHit := LFixture.Layout.HitTest(PointF(5, 25));
    Check((LHit.Kind = hhkLink) and (LHit.Link.Kind = hlkExternal), 'second paragraph link');
    LHit := LFixture.Layout.HitTest(PointF(10, 900));
    Check(LHit.Kind = hhkNone, 'below content');
    CheckEquals(17, LHit.TextPos, 'nearest pos in last line');
    CheckEquals(2, LFixture.Data.LinkCount, 'link count');
  finally
    LFixture.Free;
  end;
end;

procedure TestSelection;
var
  LFixture: TFixture;
  LRects: TArray<TRectF>;
begin
  LFixture := TFixture.Create('Hello world'#10#10'Second para', 500);
  try
    CheckEquals('Hello world'#10'Second para'#10, LFixture.Layout.PlainText, 'plain text');
    LFixture.Layout.SetSelection(6, 18);
    CheckEquals('world'#10'Second', LFixture.Layout.SelectedText, 'selection');
    LFixture.Layout.SetSelection(18, 6);
    CheckEquals('world'#10'Second', LFixture.Layout.SelectedText, 'reversed selection');
    CheckEquals(6, LFixture.Layout.TextPosAtPoint(PointF(37, 5)), 'pos at point');
    CheckEquals(7, LFixture.Layout.TextPosAtPoint(PointF(40, 5)), 'pos rounds to nearest');
    CheckEquals(18, LFixture.Layout.TextPosAtPoint(PointF(37, 25)), 'pos second paragraph');
    CheckEquals(12, LFixture.Layout.TextPosAtPoint(PointF(-50, 25)), 'left of line');
    CheckEquals(11, LFixture.Layout.TextPosAtPoint(PointF(300, 5)), 'right of line');
    LFixture.Layout.SelectWordAt(8);
    CheckEquals('world', LFixture.Layout.SelectedText, 'word selection');
    LFixture.Layout.SelectAll;
    CheckEquals(LFixture.Layout.PlainText, LFixture.Layout.SelectedText, 'select all');
    LFixture.Layout.ClearSelection;
    Check(not LFixture.Layout.HasSelection, 'cleared');
    LRects := LFixture.Layout.RangeRects(TCWSHelpTextRange.Create(6, 18));
    CheckEquals(2, Length(LRects), 'range rects');
    CheckFloat(36, LRects[0].Left, 'range start x');
    CheckFloat(66, LRects[0].Right, 'range end x on first line');
    CheckFloat(36, LRects[1].Right, 'range end x on second line');
    CheckFloat(36, LFixture.Layout.CaretRect(6).Left, 'caret x');
  finally
    LFixture.Free;
  end;
end;

procedure TestFindText;
var
  LFixture: TFixture;
  LRanges: TArray<TCWSHelpTextRange>;
begin
  LFixture := TFixture.Create('Foo bar foo FOO food', 500);
  try
    LRanges := LFixture.Layout.FindText('foo');
    CheckEquals(4, Length(LRanges), 'case-insensitive');
    CheckEquals(8, LRanges[1].StartPos, 'second hit start');
    CheckEquals(11, LRanges[1].EndPos, 'second hit end');
    CheckEquals(2, Length(LFixture.Layout.FindText('foo', [hfoMatchCase])), 'match case');
    CheckEquals(3, Length(LFixture.Layout.FindText('foo', [hfoWholeWord])), 'whole word');
    CheckEquals(0, Length(LFixture.Layout.FindText('')), 'empty needle');
    LFixture.Layout.Highlights := LRanges;
    LFixture.Canvas.ResetCounters;
    LFixture.Layout.Paint(LFixture.Canvas, RectF(0, 0, 500, 100), PointF(0, 0));
    CheckEquals(4, LFixture.Canvas.FillCount, 'highlights painted');
  finally
    LFixture.Free;
  end;
end;

procedure TestCodeBlockWidth;
const
  Code = '```'#10'0123456789012345678901234567890123456789'#10'```';
var
  LFixture: TFixture;
begin
  LFixture := TFixture.Create(Code, 100);
  try
    CheckEquals(1, LFixture.Data.LineCount, 'no wrap');
    CheckFloat(260, LFixture.Layout.ContentWidth, 'needed width reported');
  finally
    LFixture.Free;
  end;
  LFixture := TFixture.Create(Code, 100, nil, True);
  try
    CheckEquals(4, LFixture.Data.LineCount, 'wrapped');
    CheckFloat(100, LFixture.Layout.ContentWidth, 'fits');
    CheckEquals('0123456789012345678901234567890123456789'#10, LFixture.Layout.PlainText, 'code text');
  finally
    LFixture.Free;
  end;
  LFixture := TFixture.Create('```'#10'a'#10#10'  b'#10'```', 500);
  try
    CheckEquals(3, LFixture.Data.LineCount, 'empty code line kept');
    CheckEquals('a'#10#10'  b'#10, LFixture.Layout.PlainText, 'spaces preserved');
    CheckFloat(10, LFixture.FindRun('  b').Rect.Left, 'code padding');
  finally
    LFixture.Free;
  end;
end;

procedure TestImages;
var
  LFixture: TFixture;
  LRun: TCWSHelpRun;
  LProvider: ICWSHelpImageProvider;
begin
  LProvider := TFakeImageProvider.Create;
  LFixture := TFixture.Create('![x](400x200.png)'#10#10'![y](400x200.png){width=50}'#10#10 +
    '![alt text](missing.png)', 200, LProvider);
  try
    CheckEquals(3, LFixture.Data.RunCount, 'image runs');
    LRun := LFixture.Data.Runs[0];
    Check(LRun.Kind = hrkImage, 'image kind');
    Check(LRun.Image <> nil, 'image resolved');
    CheckFloat(200, LRun.Rect.Width, 'scaled to fit width');
    CheckFloat(100, LRun.Rect.Height, 'aspect kept');
    LRun := LFixture.Data.Runs[1];
    CheckFloat(50, LRun.Rect.Width, 'width attribute');
    CheckFloat(25, LRun.Rect.Height, 'height from aspect');
    LRun := LFixture.Data.Runs[2];
    Check(LRun.Image = nil, 'missing image');
    CheckFloat(64, LRun.Rect.Width, 'placeholder width');
    CheckFloat(22, LRun.Rect.Height, 'placeholder height');
    Check(LFixture.Layout.HitTest(PointF(100, 50)).Kind = hhkImage, 'image hit');
    LFixture.Canvas.ResetCounters;
    LFixture.Layout.Paint(LFixture.Canvas, RectF(0, 0, 200, 1000), PointF(0, 0));
    CheckEquals(2, LFixture.Canvas.ImageCount, 'images drawn');
    CheckEquals(0, LFixture.Canvas.ClipDepth, 'clip balanced');
  finally
    LFixture.Free;
  end;
end;

procedure TestPaintClipping;
var
  LMarkdown: TStringBuilder;
  LIndex: Integer;
  LFixture: TFixture;
begin
  LMarkdown := TStringBuilder.Create;
  try
    for LIndex := 1 to 100 do
      LMarkdown.Append('para ').Append(LIndex).Append(#10#10);
    LFixture := TFixture.Create(LMarkdown.ToString, 300);
  finally
    LMarkdown.Free;
  end;
  try
    CheckEquals(100, LFixture.Data.BandCount, 'bands');
    LFixture.Layout.Paint(LFixture.Canvas, RectF(0, 0, 300, 50), PointF(0, 0));
    Check(LFixture.Canvas.DrawTextCount <= 4, 'only visible runs drawn: ' +
      IntToStr(LFixture.Canvas.DrawTextCount));
    CheckEquals('para 1', LFixture.Canvas.DrawnTexts[0], 'first visible run');
    LFixture.Canvas.ResetCounters;
    LFixture.Layout.Paint(LFixture.Canvas, RectF(0, 1000, 300, 1030), PointF(0, -1000));
    CheckEquals('para 51', LFixture.Canvas.DrawnTexts[0], 'scrolled');
    LFixture.Canvas.ResetCounters;
    LFixture.Layout.Paint(LFixture.Canvas, RectF(0, 0, 300, LFixture.Layout.ContentHeight), PointF(0, 0));
    CheckEquals(100, LFixture.Canvas.DrawTextCount, 'full paint');
  finally
    LFixture.Free;
  end;
end;

procedure TestCallout;
var
  LFixture: TFixture;
  LIndex: Integer;
  LFound: Boolean;
begin
  LFixture := TFixture.Create('> [!TIP]'#10'> Body text'#10#10'> [!NOTE] Custom'#10'> x', 500);
  try
    LFixture.FindRun('Tip');
    LFixture.FindRun('Custom');
    Check(hfsBold in LFixture.FindRun('Tip').Font.Styles, 'title bold');
    Check(LFixture.FindRun('Tip').Font.Color = LFixture.Sheet.CalloutTip.BorderColor, 'title accent');
    LFound := False;
    for LIndex := 0 to LFixture.Data.DecorationCount - 1 do
      if LFixture.Data.Decorations[LIndex].Color = LFixture.Sheet.CalloutTip.BackColor then
        LFound := True;
    Check(LFound, 'callout background');
    // Content is inside border (4) + padding (12).
    CheckFloat(16, LFixture.FindRun('Body text').Rect.Left, 'content inset');
  finally
    LFixture.Free;
  end;
end;

procedure TestRelayout;
var
  LFixture: TFixture;
begin
  LFixture := TFixture.Create('aaaa bbbb cccc dddd', 60);
  try
    LFixture.Layout.SetSelection(5, 14);
    CheckEquals('bbbb cccc', LFixture.Layout.SelectedText, 'before');
    LFixture.Layout.Relayout(500);
    CheckEquals(1, LFixture.Data.LineCount, 'one line after widening');
    CheckEquals('bbbb cccc', LFixture.Layout.SelectedText, 'selection kept');
    CheckFloat(500, LFixture.Layout.AvailableWidth, 'width');
  finally
    LFixture.Free;
  end;
end;

procedure TestHoverAndCaption;
var
  LDocument: TCWSHelpDocument;
  LSheet: TCWSHelpStyleSheet;
  LLayout: TCWSHelpLayout;
  LCanvas: ICWSHelpCanvas;
begin
  LDocument := TCWSHelpMarkdownParser.ParseText('> [!CAUTION]'#10'> [a](b)');
  LSheet := TCWSHelpStyleSheet.Create;
  LLayout := TCWSHelpLayout.Create;
  try
    LCanvas := TFakeCanvas.Create;
    LLayout.CalloutCaption[hckCaution] := 'Uwaga';
    LLayout.Build(LDocument, LSheet, LCanvas, 300);
    Check(Pos('Uwaga', LLayout.PlainText) = 1, 'custom caption');
    LLayout.HoverLinkIndex := 0;
    LLayout.Paint(LCanvas, RectF(0, 0, 300, 300), PointF(0, 0));
    LLayout.Clear;
    Check(not LLayout.IsBuilt, 'cleared');
  finally
    LLayout.Free;
    LSheet.Free;
    LDocument.Free;
  end;
end;

procedure TestPerformance;
var
  LMarkdown: TStringBuilder;
  LIndex: Integer;
  LWatch: TStopwatch;
  LDocument: TCWSHelpDocument;
  LSheet: TCWSHelpStyleSheet;
  LLayout: TCWSHelpLayout;
  LCanvas: ICWSHelpCanvas;
  LParseMs, LLayoutMs, LRelayoutMs: Int64;
  LText: string;
begin
  LMarkdown := TStringBuilder.Create;
  try
    LIndex := 0;
    while LIndex < 2000 do
    begin
      LMarkdown.Append('## Section ').Append(LIndex).Append(#10#10);
      LMarkdown.Append('Some *emphasis*, **strong** text with `code` and a [link](topic:t').Append(LIndex)
        .Append(') that is long enough to wrap over several lines in a narrow viewer window.'#10);
      LMarkdown.Append('Second line of the same paragraph with more words to measure.'#10#10);
      LMarkdown.Append('- item one'#10'- item two with **bold**'#10'  - nested item'#10#10);
      LMarkdown.Append('| Col A | Col B |'#10'|---|:-:|'#10'| 1 | two |'#10#10);
      LMarkdown.Append('```pascal'#10'procedure Foo;'#10'begin'#10'end;'#10'```'#10#10);
      Inc(LIndex, 20);
    end;
    LText := LMarkdown.ToString;
  finally
    LMarkdown.Free;
  end;
  LWatch := TStopwatch.StartNew;
  LDocument := TCWSHelpMarkdownParser.ParseText(LText);
  LParseMs := LWatch.ElapsedMilliseconds;
  LSheet := TCWSHelpStyleSheet.Create;
  LLayout := TCWSHelpLayout.Create;
  try
    LCanvas := TFakeCanvas.Create;
    LWatch := TStopwatch.StartNew;
    LLayout.Build(LDocument, LSheet, LCanvas, 600);
    LLayoutMs := LWatch.ElapsedMilliseconds;
    LWatch := TStopwatch.StartNew;
    LLayout.Relayout(400);
    LRelayoutMs := LWatch.ElapsedMilliseconds;
    Check(LLayout.ContentHeight > 1000, 'laid out');
    Writeln(Format('      perf: %d lines, parse %d ms, layout %d ms, relayout %d ms',
      [Length(LText.Split([#10])), LParseMs, LLayoutMs, LRelayoutMs]));
    Check(LParseMs + LLayoutMs < 2000, 'parse + layout under 2 s');
  finally
    LLayout.Free;
    LSheet.Free;
    LDocument.Free;
  end;
end;

procedure RegisterLayoutTests(ARunner: TTestRunner);
begin
  ARunner.Add('Layout.WordWrap', TestWordWrap);
  ARunner.Add('Layout.LongWordBreak', TestLongWordBreak);
  ARunner.Add('Layout.MixedStylesBaseline', TestMixedStylesBaseline);
  ARunner.Add('Layout.ListIndentation', TestListIndentation);
  ARunner.Add('Layout.TableColumns', TestTableColumns);
  ARunner.Add('Layout.Anchors', TestAnchors);
  ARunner.Add('Layout.HitTest', TestHitTest);
  ARunner.Add('Layout.Selection', TestSelection);
  ARunner.Add('Layout.FindText', TestFindText);
  ARunner.Add('Layout.CodeBlockWidth', TestCodeBlockWidth);
  ARunner.Add('Layout.Images', TestImages);
  ARunner.Add('Layout.PaintClipping', TestPaintClipping);
  ARunner.Add('Layout.Callout', TestCallout);
  ARunner.Add('Layout.Relayout', TestRelayout);
  ARunner.Add('Layout.HoverAndCaption', TestHoverAndCaption);
  ARunner.Add('Layout.Performance', TestPerformance);
end;

end.
