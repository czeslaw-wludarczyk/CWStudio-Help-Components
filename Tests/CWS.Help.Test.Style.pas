unit CWS.Help.Test.Style;

{ Style sheet tests: presets, JSON round trip, partial loading, change
  notification and font resolution. }

interface

uses
  CWS.Help.Test.Framework;

procedure RegisterStyleTests(ARunner: TTestRunner);

implementation

uses
  System.SysUtils, System.UITypes,
  CWS.Help.Core.Types, CWS.Help.Core.Style;

type
  TChangeCounter = class
  private
    FCount: Integer;
  public
    procedure Handle(ASender: TObject);
    property Count: Integer read FCount;
  end;

procedure TChangeCounter.Handle(ASender: TObject);
begin
  Inc(FCount);
end;

procedure TestJsonRoundTrip;
var
  LSource, LTarget: TCWSHelpStyleSheet;
  LJson: string;
begin
  LSource := TCWSHelpStyleSheet.Create;
  LTarget := TCWSHelpStyleSheet.Create;
  try
    LSource.LoadPreset(hspDark);
    LSource.H1.FontSize := 33.5;
    LSource.Link.FontStyles := [hfsUnderline, hfsBold];
    LSource.BlockQuote.BorderSides := [hbsLeft, hbsRight];
    LSource.CodeBlock.Padding.SetAll(1, 2, 3, 4);
    LSource.Body.Color := $80123456;
    LSource.ListIndent := 31;
    LJson := LSource.SaveToJSON;
    LTarget.LoadFromJSON(LJson);
    CheckEquals(LJson, LTarget.SaveToJSON, 'JSON round trip');
    CheckFloat(33.5, LTarget.H1.FontSize, 'H1 size');
    Check(LTarget.Link.FontStyles = [hfsUnderline, hfsBold], 'Link styles');
    Check(LTarget.BlockQuote.BorderSides = [hbsLeft, hbsRight], 'Border sides');
    CheckFloat(3, LTarget.CodeBlock.Padding.Right, 'Padding right');
    Check(LTarget.Body.Color = $80123456, 'Body colour with alpha');
    Check(LTarget.Body.BackColor = LSource.Body.BackColor, 'Dark background');
    CheckFloat(31, LTarget.ListIndent, 'ListIndent');
  finally
    LTarget.Free;
    LSource.Free;
  end;
end;

procedure TestPartialJson;
var
  LSheet: TCWSHelpStyleSheet;
  LH2Size: Single;
begin
  LSheet := TCWSHelpStyleSheet.Create;
  try
    LH2Size := LSheet.H2.FontSize;
    LSheet.LoadFromJSON('{"H1": {"FontSize": 30, "Color": "#FF0000", "Margin": 4}}');
    CheckFloat(30, LSheet.H1.FontSize, 'H1 size');
    Check(LSheet.H1.Color = $FFFF0000, 'H1 colour');
    CheckFloat(4, LSheet.H1.Margin.Bottom, 'Margin shorthand');
    CheckFloat(LH2Size, LSheet.H2.FontSize, 'H2 untouched');
    Check(hfsBold in LSheet.H1.FontStyles, 'H1 bold kept');
  finally
    LSheet.Free;
  end;
end;

procedure TestInvalidJson;
var
  LSheet: TCWSHelpStyleSheet;

  procedure ExpectError(const AJson: string);
  var
    LRaised: Boolean;
  begin
    LRaised := False;
    try
      LSheet.LoadFromJSON(AJson);
    except
      on ECWSHelpStyleError do
        LRaised := True;
    end;
    Check(LRaised, 'ECWSHelpStyleError expected for ' + AJson);
  end;

begin
  LSheet := TCWSHelpStyleSheet.Create;
  try
    ExpectError('not json');
    ExpectError('[1, 2]');
    ExpectError('{"H1": 5}');
    ExpectError('{"H1": {"Color": "blue"}}');
    ExpectError('{"H1": {"FontStyles": ["Fancy"]}}');
    ExpectError('{"H1": {"Padding": [1, 2]}}');
  finally
    LSheet.Free;
  end;
end;

procedure TestChangeNotification;
var
  LSheet: TCWSHelpStyleSheet;
  LCounter: TChangeCounter;
begin
  LSheet := TCWSHelpStyleSheet.Create;
  LCounter := TChangeCounter.Create;
  try
    LSheet.OnChange := LCounter.Handle;
    LSheet.H1.FontSize := 40;
    CheckEquals(1, LCounter.Count, 'single change');
    LSheet.H1.FontSize := 40;
    CheckEquals(1, LCounter.Count, 'same value does not notify');
    LSheet.BeginUpdate;
    try
      LSheet.H2.FontSize := 41;
      LSheet.Body.Padding.Left := 3;
      LSheet.ListIndent := 10;
    finally
      LSheet.EndUpdate;
    end;
    CheckEquals(2, LCounter.Count, 'batched change');
    LSheet.LoadPreset(hspDark);
    CheckEquals(3, LCounter.Count, 'preset change');
  finally
    LCounter.Free;
    LSheet.Free;
  end;
end;

procedure TestAssign;
var
  LSource, LTarget: TCWSHelpStyleSheet;
begin
  LSource := TCWSHelpStyleSheet.Create;
  LTarget := TCWSHelpStyleSheet.Create;
  try
    LSource.LoadPreset(hspDark);
    LSource.TableCell.Padding.SetAll(9, 8, 7, 6);
    LTarget.Assign(LSource);
    CheckEquals(LSource.SaveToJSON, LTarget.SaveToJSON, 'Assign copies everything');
  finally
    LTarget.Free;
    LSource.Free;
  end;
end;

procedure TestResolveFont;
var
  LSheet: TCWSHelpStyleSheet;
  LBase, LFont: TCWSHelpFont;
begin
  LSheet := TCWSHelpStyleSheet.Create;
  try
    LBase := TCWSHelpFont.Create('Base', 10, [hfsItalic], TAlphaColors.Black);
    LFont := LSheet.Link.ResolveFont(LBase);
    Check(LFont.Color = LSheet.Link.Color, 'link colour');
    CheckEquals('Base', LFont.Family, 'family inherited');
    Check(hfsItalic in LFont.Styles, 'styles inherited');
    LFont := LSheet.InlineCode.ResolveFont(LBase);
    CheckFloat(9, LFont.Size, 'inline code scale');
    CheckEquals(CWSHelpDefaultMonoFamily, LFont.Family, 'mono family');
    Check(LFont.Color = TAlphaColors.Black, 'colour inherited');
    LFont := LSheet.H1.ResolveFont(LBase);
    CheckFloat(20, LFont.Size, 'H1 absolute size');
    Check(hfsBold in LFont.Styles, 'H1 bold');
  finally
    LSheet.Free;
  end;
end;

procedure TestColorHelpers;
var
  LColor: TAlphaColor;
begin
  Check(CWSHelpTryStringToColor('#123', LColor) and (LColor = $FF112233), '#RGB');
  Check(CWSHelpTryStringToColor('80FF0000', LColor) and (LColor = $80FF0000), 'AARRGGBB');
  Check(CWSHelpTryStringToColor('#00ff00', LColor) and (LColor = $FF00FF00), '#RRGGBB');
  Check(not CWSHelpTryStringToColor('zz', LColor), 'invalid');
  CheckEquals('#FF0969DA', CWSHelpColorToString($FF0969DA), 'format');
  Check(CWSHelpIsNullColor(TAlphaColors.Null), 'null colour');
end;

procedure RegisterStyleTests(ARunner: TTestRunner);
begin
  ARunner.Add('Style.JsonRoundTrip', TestJsonRoundTrip);
  ARunner.Add('Style.PartialJson', TestPartialJson);
  ARunner.Add('Style.InvalidJson', TestInvalidJson);
  ARunner.Add('Style.ChangeNotification', TestChangeNotification);
  ARunner.Add('Style.Assign', TestAssign);
  ARunner.Add('Style.ResolveFont', TestResolveFont);
  ARunner.Add('Style.ColorHelpers', TestColorHelpers);
end;

end.
