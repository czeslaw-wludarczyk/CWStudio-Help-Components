unit CWS.Help.Test.Viewer;

{ Tests of the framework independent viewer API: zoom steps, link parameters
  and the options of the contents tree. }

interface

uses
  CWS.Help.Test.Framework;

procedure RegisterViewerTests(ARunner: TTestRunner);

implementation

uses
  System.SysUtils, System.Classes,
  CWS.Help.Core.Document, CWS.Help.Core.Parser, CWS.Help.Core.Viewer;

procedure TestZoomLimits;
begin
  CheckEquals(25, CWSHelpClampZoom(-5), 'below the minimum');
  CheckEquals(25, CWSHelpClampZoom(25), 'minimum');
  CheckEquals(133, CWSHelpClampZoom(133), 'in range');
  CheckEquals(500, CWSHelpClampZoom(500), 'maximum');
  CheckEquals(500, CWSHelpClampZoom(MaxInt), 'above the maximum');
end;

procedure TestZoomSteps;
var
  LZoom, LCount: Integer;
begin
  CheckEquals(110, CWSHelpZoomIn(100), 'in: small step');
  CheckEquals(200, CWSHelpZoomIn(190), 'in: up to the border');
  CheckEquals(250, CWSHelpZoomIn(200), 'in: large step');
  CheckEquals(500, CWSHelpZoomIn(500), 'in: stays at the maximum');
  CheckEquals(200, CWSHelpZoomOut(250), 'out: large step');
  CheckEquals(190, CWSHelpZoomOut(200), 'out: small step');
  CheckEquals(25, CWSHelpZoomOut(30), 'out: clamped');
  LZoom := 100;
  LCount := 0;
  while LZoom < CWSHelpMaxZoom do
  begin
    LZoom := CWSHelpZoomIn(LZoom);
    Inc(LCount);
  end;
  CheckEquals(16, LCount, 'steps from 100 to 500');
  for LCount := 1 to 16 do
    LZoom := CWSHelpZoomOut(LZoom);
  CheckEquals(100, LZoom, 'same steps back');
end;

procedure TestLinkParams;
var
  LList: TStringList;
begin
  LList := TStringList.Create;
  try
    LList.Add('old');
    CWSHelpParseLinkParams('page=general&text=a%20b%3Dc&&flag&empty=', LList);
    CheckEquals(4, LList.Count, 'count');
    CheckEquals('general', LList.Values['page'], 'simple');
    CheckEquals('a b=c', LList.Values['text'], 'decoded after splitting');
    CheckEquals('flag=', LList[2], 'without value');
    CheckEquals('empty=', LList[3], 'empty value');
    CWSHelpParseLinkParams('a=1&b=2&A=3', LList);
    CheckEquals(2, LList.Count, 'duplicates');
    CheckEquals('3', LList.Values['a'], 'last one wins');
    CWSHelpParseLinkParams('', LList);
    CheckEquals(0, LList.Count, 'cleared');
    CWSHelpParseLinkParams(TCWSHelpLinkTarget.Parse('app:options?page=x').Params, LList);
    CheckEquals('page=x', LList[0], 'from a parsed link');
  finally
    LList.Free;
  end;
end;

type
  TChangeCounter = class
    Count: Integer;
    procedure Changed(Sender: TObject);
  end;

  /// <summary>Component that publishes the options, for the streaming test.</summary>
  TOptionsOwner = class(TComponent)
  private
    FTreeOptions: TCWSHelpTreeOptions;
    procedure SetTreeOptions(AValue: TCWSHelpTreeOptions);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property TreeOptions: TCWSHelpTreeOptions read FTreeOptions write SetTreeOptions;
  end;

procedure TChangeCounter.Changed(Sender: TObject);
begin
  Inc(Count);
end;

constructor TOptionsOwner.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FTreeOptions := TCWSHelpTreeOptions.Create(Self);
end;

destructor TOptionsOwner.Destroy;
begin
  FTreeOptions.Free;
  inherited;
end;

procedure TOptionsOwner.SetTreeOptions(AValue: TCWSHelpTreeOptions);
begin
  FTreeOptions.Assign(AValue);
end;

/// <summary>All published values, for comparisons.</summary>
function OptionsText(AOptions: TCWSHelpTreeOptions): string;
begin
  Result := Format('%s %d-%d %s %s %s %s %s %s %s %d %d', [
    BoolToStr(AOptions.ShowHeadings), AOptions.HeadingMinLevel, AOptions.HeadingMaxLevel,
    BoolToStr(AOptions.ExpandOnLoad), BoolToStr(AOptions.ExpandCurrent),
    BoolToStr(AOptions.ShowExpandButtons), BoolToStr(AOptions.ExpandGroupOnClick),
    BoolToStr(AOptions.SyncSelection), BoolToStr(AOptions.HotTrack),
    BoolToStr(AOptions.ShowHints), AOptions.Indent, AOptions.RowHeight]);
end;

const
  DefaultOptionsText = '-1 2-3 -1 -1 -1 -1 -1 -1 -1 0 0';
  OtherOptionsText = '0 4-6 0 0 0 0 0 0 0 10 40';

procedure SetOtherOptions(AOptions: TCWSHelpTreeOptions);
begin
  AOptions.ShowHeadings := False;
  AOptions.HeadingMaxLevel := 6;
  AOptions.HeadingMinLevel := 4;
  AOptions.ExpandOnLoad := False;
  AOptions.ExpandCurrent := False;
  AOptions.ShowExpandButtons := False;
  AOptions.ExpandGroupOnClick := False;
  AOptions.SyncSelection := False;
  AOptions.HotTrack := False;
  AOptions.ShowHints := False;
  AOptions.Indent := 10;
  AOptions.RowHeight := 40;
end;

procedure TestTreeOptionValues;
var
  LOptions: TCWSHelpTreeOptions;
begin
  LOptions := TCWSHelpTreeOptions.Create;
  try
    CheckEquals(DefaultOptionsText, OptionsText(LOptions), 'defaults');
    LOptions.HeadingMinLevel := 5;
    CheckEquals(5, LOptions.HeadingMaxLevel, 'the first level moves the last one');
    LOptions.HeadingMaxLevel := 0;
    CheckEquals(1, LOptions.HeadingMaxLevel, 'level: below the minimum');
    CheckEquals(1, LOptions.HeadingMinLevel, 'the last level moves the first one');
    LOptions.HeadingMinLevel := 99;
    CheckEquals(6, LOptions.HeadingMinLevel, 'level: above the maximum');
    LOptions.Indent := -3;
    CheckEquals(0, LOptions.Indent, 'negative indent');
    LOptions.RowHeight := MaxInt;
    CheckEquals(CWSHelpMaxTreeSize, LOptions.RowHeight, 'row height above the maximum');
  finally
    LOptions.Free;
  end;
end;

procedure TestTreeOptionChanges;
var
  LOptions, LOther: TCWSHelpTreeOptions;
  LCounter: TChangeCounter;
begin
  LOther := nil;
  LCounter := nil;
  LOptions := TCWSHelpTreeOptions.Create;
  try
    LOther := TCWSHelpTreeOptions.Create;
    LCounter := TChangeCounter.Create;
    LOptions.OnChange := LCounter.Changed;
    LOptions.ShowHeadings := False;
    LOptions.HeadingMinLevel := 4; // moves the last level too
    CheckEquals(2, LCounter.Count, 'one event for each change');
    LOptions.ShowHeadings := False;
    LOptions.Indent := -1;
    LOptions.BeginUpdate;
    LOptions.EndUpdate;
    CheckEquals(2, LCounter.Count, 'nothing changed');
    LOptions.BeginUpdate;
    LOptions.BeginUpdate;
    LOptions.Indent := 5;
    LOptions.HotTrack := False;
    LOptions.EndUpdate;
    CheckEquals(2, LCounter.Count, 'inside an update');
    LOptions.EndUpdate;
    CheckEquals(3, LCounter.Count, 'one event for the update');
    SetOtherOptions(LOther);
    CheckEquals(OtherOptionsText, OptionsText(LOther), 'all options changed');
    LOptions.Assign(LOther);
    CheckEquals(OtherOptionsText, OptionsText(LOptions), 'assigned');
    CheckEquals(4, LCounter.Count, 'one event for Assign');
    LOptions.Assign(LOther);
    CheckEquals(4, LCounter.Count, 'no event for the same options');
  finally
    LCounter.Free;
    LOther.Free;
    LOptions.Free;
  end;
end;

procedure TestTreeOptionStreaming;
var
  LSource, LTarget: TOptionsOwner;
  LStream, LText: TMemoryStream;
  LLines: TStringList;
begin
  LStream := nil;
  LText := nil;
  LLines := nil;
  LTarget := nil;
  LSource := TOptionsOwner.Create(nil);
  try
    LTarget := TOptionsOwner.Create(nil);
    LStream := TMemoryStream.Create;
    LText := TMemoryStream.Create;
    LLines := TStringList.Create;
    LStream.WriteComponent(LSource);
    LStream.Position := 0;
    ObjectBinaryToText(LStream, LText);
    LText.Position := 0;
    LLines.LoadFromStream(LText);
    CheckEquals(2, LLines.Count, 'defaults are not stored');
    SetOtherOptions(LSource.TreeOptions);
    LStream.Clear;
    LStream.WriteComponent(LSource);
    LStream.Position := 0;
    LStream.ReadComponent(LTarget);
    CheckEquals(OtherOptionsText, OptionsText(LTarget.TreeOptions), 'read again');
    // one bound at its default value
    LSource.TreeOptions.HeadingMinLevel := 1;
    LSource.TreeOptions.HeadingMaxLevel := 3;
    LStream.Clear;
    LStream.WriteComponent(LSource);
    LStream.Position := 0;
    LTarget.TreeOptions.Assign(LSource.TreeOptions);
    LStream.ReadComponent(LTarget);
    CheckEquals(OptionsText(LSource.TreeOptions), OptionsText(LTarget.TreeOptions),
      'levels 1 to 3');
  finally
    LLines.Free;
    LText.Free;
    LStream.Free;
    LTarget.Free;
    LSource.Free;
  end;
end;

procedure TestTreeOptionHeadings;
var
  LOptions, LOther: TCWSHelpTreeOptions;
  LDocument: TCWSHelpDocument;

  function Titles: string;
  var
    LHeading: TCWSHelpHeading;
  begin
    Result := '';
    for LHeading in LOptions.Headings(LDocument) do
      Result := Result + LHeading.PlainText + ' ';
    Result := Trim(Result);
  end;

begin
  LOther := nil;
  LDocument := nil;
  LOptions := TCWSHelpTreeOptions.Create;
  try
    LOther := TCWSHelpTreeOptions.Create;
    CheckEquals(0, Length(LOptions.Headings(nil)), 'no document');
    LDocument := TCWSHelpMarkdownParser.ParseText(
      '# Title'#10#10'## A'#10#10'### B'#10#10'#### C'#10#10'# D'#10#10'## E'#10);
    CheckEquals('A B E', Titles, 'default levels');
    LOptions.HeadingMinLevel := 1;
    CheckEquals('A B D E', Titles, 'level 1 without the title of the topic');
    LOptions.HeadingMaxLevel := 6;
    CheckEquals('A B C D E', Titles, 'all levels');
    Check(not LOptions.SameHeadings(LOther), 'other levels');
    LOptions.ShowHeadings := False;
    CheckEquals('', Titles, 'switched off');
    LOther.ShowHeadings := False;
    Check(LOptions.SameHeadings(LOther), 'none in both');
  finally
    LDocument.Free;
    LOther.Free;
    LOptions.Free;
  end;
end;

procedure RegisterViewerTests(ARunner: TTestRunner);
begin
  ARunner.Add('Viewer.ZoomLimits', TestZoomLimits);
  ARunner.Add('Viewer.ZoomSteps', TestZoomSteps);
  ARunner.Add('Viewer.LinkParams', TestLinkParams);
  ARunner.Add('Viewer.TreeOptionValues', TestTreeOptionValues);
  ARunner.Add('Viewer.TreeOptionChanges', TestTreeOptionChanges);
  ARunner.Add('Viewer.TreeOptionStreaming', TestTreeOptionStreaming);
  ARunner.Add('Viewer.TreeOptionHeadings', TestTreeOptionHeadings);
end;

end.
