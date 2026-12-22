unit CWS.Help.Test.Viewer;

{ Tests of the framework independent viewer API: zoom steps and link parameters. }

interface

uses
  CWS.Help.Test.Framework;

procedure RegisterViewerTests(ARunner: TTestRunner);

implementation

uses
  System.SysUtils, System.Classes,
  CWS.Help.Core.Document, CWS.Help.Core.Viewer;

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

procedure RegisterViewerTests(ARunner: TTestRunner);
begin
  ARunner.Add('Viewer.ZoomLimits', TestZoomLimits);
  ARunner.Add('Viewer.ZoomSteps', TestZoomSteps);
  ARunner.Add('Viewer.LinkParams', TestLinkParams);
end;

end.
