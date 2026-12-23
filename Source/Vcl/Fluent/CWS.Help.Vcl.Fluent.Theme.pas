unit CWS.Help.Vcl.Fluent.Theme;

{ Colours of the CWStudio Components Library (VCL) for the help controls, and
  how the skin learns that they changed.

  The library has two independent colour units with the same variables:

    CWSFluentColors       one callback for the whole application
                          (FluentOnThemeChange). It belongs to the application
                          and is not touched here.
    CWSFluentColorsMulti  a list of listeners (RegisterThemeChange). Used here,
                          which takes nothing from the application.

  TCWSHelpFluentTheme reads both and uses the one the application works with:
  CWSFluentColorsMulti once its theme was applied (its variables are empty
  before), otherwise CWSFluentColors; when both are in use, the one that changed
  last. ColorSource fixes the choice.

  Changes are found by comparing the few variables that are used with the values
  read last: after a notification of CWSFluentColorsMulti, and four times a
  second while a skin exists. So assignments to single variables (an accent of
  the application) are found too. Refresh does it at once. }

interface

uses
  System.Classes, System.UITypes, System.Generics.Collections,
  Winapi.Windows, Winapi.Messages, Vcl.Graphics, Vcl.ExtCtrls;

type
  /// <summary>Colour unit of the library the skin reads.</summary>
  TCWSHelpFluentColorSource = (fcsAuto, fcsFluentColors, fcsFluentColorsMulti);

  /// <summary>The variables of the library that are used (without the prefix fl).</summary>
  TCWSHelpFluentTokens = record
    NeutralBackground1: TColor;
    NeutralBackground1Hover: TColor;
    NeutralBackground2: TColor;
    NeutralBackground2Hover: TColor;
    NeutralBackground2Selected: TColor;
    NeutralBackground3: TColor;
    NeutralBackground3Hover: TColor;
    NeutralBackground3Selected: TColor;
    NeutralBackground5: TColor;
    NeutralBackground6: TColor;
    NeutralForeground1: TColor;
    NeutralForeground3: TColor;
    NeutralForegroundDisabled: TColor;
    NeutralStroke1: TColor;
    NeutralStroke2: TColor;
    NeutralStroke3: TColor;
    NeutralStrokeAccessible: TColor;
    CompoundBrandBackground: TColor;
    CompoundBrandStroke: TColor;
    BrandForegroundLink: TColor;
    BrandForegroundLinkHover: TColor;
    StatusSuccessBackground2: TColor;
    StatusSuccessForeground1: TColor;
    StatusWarningBackground2: TColor;
    StatusWarningForeground1: TColor;
    StatusDangerBackground2: TColor;
    StatusDangerForeground1: TColor;
    PaletteYellowBackground3: TColor;
    class function FromFluentColors: TCWSHelpFluentTokens; static;
    class function FromFluentColorsMulti: TCWSHelpFluentTokens; static;
    function SameAs(const AOther: TCWSHelpFluentTokens): Boolean;
  end;

  /// <summary>The tokens by their role in the help controls.</summary>
  TCWSHelpFluentPalette = record
    IsDark: Boolean;
    /// <summary>Behind the text of the viewer.</summary>
    Surface: TColor;
    /// <summary>Toolbar, left panel and window caption.</summary>
    Panel: TColor;
    Text: TColor;
    TextDim: TColor;
    TextDisabled: TColor;
    Divider: TColor;
    /// <summary>A hovered button or row and a selected row.</summary>
    SubtleHover: TColor;
    SubtlePressed: TColor;
    /// <summary>A selected row under the pointer.</summary>
    SubtleSelectedHover: TColor;
    Input: TColor;
    InputHover: TColor;
    InputFocused: TColor;
    InputStroke: TColor;
    /// <summary>Bottom line of an edit without the focus.</summary>
    InputEdge: TColor;
    /// <summary>Accent of fills: pills, the line of a focused edit.</summary>
    Accent: TColor;
    AccentEdge: TColor;
    AccentText: TColor;
    AccentTextHover: TColor;
    Neutral: TColor;
    InlineCode: TColor;
    CodeBlock: TColor;
    TableHeader: TColor;
    Success: TColor;
    SuccessBack: TColor;
    Warning: TColor;
    WarningBack: TColor;
    Danger: TColor;
    DangerBack: TColor;
    Marker: TColor;
    ScrollThumb: TColor;
    ScrollTrack: TColor;
    class function FromTokens(const ATokens: TCWSHelpFluentTokens): TCWSHelpFluentPalette; static;
  end;

  /// <summary>Watches the colours of the library (one object for all skins).</summary>
  TCWSHelpFluentTheme = class
  private class var
    FInstance: TCWSHelpFluentTheme;
    FColorSource: TCWSHelpFluentColorSource;
  private
    FWindow: HWND;
    FTimer: TTimer;
    FListeners: TList<TNotifyEvent>;
    FSingle: TCWSHelpFluentTokens;
    FMulti: TCWSHelpFluentTokens;
    FUsesMulti: Boolean;
    FTokens: TCWSHelpFluentTokens;
    FPalette: TCWSHelpFluentPalette;
    constructor CreateTheme;
    procedure MultiThemeChanged;
    procedure TimerTick(Sender: TObject);
    procedure WndProc(var AMessage: TMessage);
    procedure Read(AFirst: Boolean);
    class procedure SetColorSource(AValue: TCWSHelpFluentColorSource); static;
  public
    destructor Destroy; override;
    class function Instance: TCWSHelpFluentTheme; static;
    class procedure ReleaseInstance; static;
    procedure AddListener(const AListener: TNotifyEvent);
    /// <summary>Safe after ReleaseInstance (skins of forms that Application frees).</summary>
    class procedure RemoveListener(const AListener: TNotifyEvent); static;
    /// <summary>Compares the colours now and tells the listeners about a change.</summary>
    procedure Refresh;
    property Palette: TCWSHelpFluentPalette read FPalette;
    class property ColorSource: TCWSHelpFluentColorSource read FColorSource write SetColorSource;
  end;

/// <summary>AColor over ABackground with AOpacity (0..1).</summary>
function CWSHelpBlend(AColor, ABackground: TColor; AOpacity: Single): TColor;

implementation

uses
  System.SysUtils,
  CWSFluentColors, CWSFluentColorsMulti;

const
  PollInterval = 250;
  WM_THEMECHECK = WM_USER + 1;

function CWSHelpBlend(AColor, ABackground: TColor; AOpacity: Single): TColor;
var
  LFore, LBack: Cardinal;

  function Mix(AFore, ABack: Byte): Byte;
  begin
    Result := Round(ABack + (AFore - ABack) * AOpacity);
  end;

begin
  LFore := ColorToRGB(AColor);
  LBack := ColorToRGB(ABackground);
  Result := TColor(RGB(Mix(GetRValue(LFore), GetRValue(LBack)),
    Mix(GetGValue(LFore), GetGValue(LBack)), Mix(GetBValue(LFore), GetBValue(LBack))));
end;

{ TCWSHelpFluentTokens }

class function TCWSHelpFluentTokens.FromFluentColors: TCWSHelpFluentTokens;
begin
  Result.NeutralBackground1 := CWSFluentColors.flNeutralBackground1;
  Result.NeutralBackground1Hover := CWSFluentColors.flNeutralBackground1Hover;
  Result.NeutralBackground2 := CWSFluentColors.flNeutralBackground2;
  Result.NeutralBackground2Hover := CWSFluentColors.flNeutralBackground2Hover;
  Result.NeutralBackground2Selected := CWSFluentColors.flNeutralBackground2Selected;
  Result.NeutralBackground3 := CWSFluentColors.flNeutralBackground3;
  Result.NeutralBackground3Hover := CWSFluentColors.flNeutralBackground3Hover;
  Result.NeutralBackground3Selected := CWSFluentColors.flNeutralBackground3Selected;
  Result.NeutralBackground5 := CWSFluentColors.flNeutralBackground5;
  Result.NeutralBackground6 := CWSFluentColors.flNeutralBackground6;
  Result.NeutralForeground1 := CWSFluentColors.flNeutralForeground1;
  Result.NeutralForeground3 := CWSFluentColors.flNeutralForeground3;
  Result.NeutralForegroundDisabled := CWSFluentColors.flNeutralForegroundDisabled;
  Result.NeutralStroke1 := CWSFluentColors.flNeutralStroke1;
  Result.NeutralStroke2 := CWSFluentColors.flNeutralStroke2;
  Result.NeutralStroke3 := CWSFluentColors.flNeutralStroke3;
  Result.NeutralStrokeAccessible := CWSFluentColors.flNeutralStrokeAccessible;
  Result.CompoundBrandBackground := CWSFluentColors.flCompoundBrandBackground;
  Result.CompoundBrandStroke := CWSFluentColors.flCompoundBrandStroke;
  Result.BrandForegroundLink := CWSFluentColors.flBrandForegroundLink;
  Result.BrandForegroundLinkHover := CWSFluentColors.flBrandForegroundLinkHover;
  Result.StatusSuccessBackground2 := CWSFluentColors.flStatusSuccessBackground2;
  Result.StatusSuccessForeground1 := CWSFluentColors.flStatusSuccessForeground1;
  Result.StatusWarningBackground2 := CWSFluentColors.flStatusWarningBackground2;
  Result.StatusWarningForeground1 := CWSFluentColors.flStatusWarningForeground1;
  Result.StatusDangerBackground2 := CWSFluentColors.flStatusDangerBackground2;
  Result.StatusDangerForeground1 := CWSFluentColors.flStatusDangerForeground1;
  Result.PaletteYellowBackground3 := CWSFluentColors.flPaletteYellowBackground3;
end;

class function TCWSHelpFluentTokens.FromFluentColorsMulti: TCWSHelpFluentTokens;
begin
  Result.NeutralBackground1 := CWSFluentColorsMulti.flNeutralBackground1;
  Result.NeutralBackground1Hover := CWSFluentColorsMulti.flNeutralBackground1Hover;
  Result.NeutralBackground2 := CWSFluentColorsMulti.flNeutralBackground2;
  Result.NeutralBackground2Hover := CWSFluentColorsMulti.flNeutralBackground2Hover;
  Result.NeutralBackground2Selected := CWSFluentColorsMulti.flNeutralBackground2Selected;
  Result.NeutralBackground3 := CWSFluentColorsMulti.flNeutralBackground3;
  Result.NeutralBackground3Hover := CWSFluentColorsMulti.flNeutralBackground3Hover;
  Result.NeutralBackground3Selected := CWSFluentColorsMulti.flNeutralBackground3Selected;
  Result.NeutralBackground5 := CWSFluentColorsMulti.flNeutralBackground5;
  Result.NeutralBackground6 := CWSFluentColorsMulti.flNeutralBackground6;
  Result.NeutralForeground1 := CWSFluentColorsMulti.flNeutralForeground1;
  Result.NeutralForeground3 := CWSFluentColorsMulti.flNeutralForeground3;
  Result.NeutralForegroundDisabled := CWSFluentColorsMulti.flNeutralForegroundDisabled;
  Result.NeutralStroke1 := CWSFluentColorsMulti.flNeutralStroke1;
  Result.NeutralStroke2 := CWSFluentColorsMulti.flNeutralStroke2;
  Result.NeutralStroke3 := CWSFluentColorsMulti.flNeutralStroke3;
  Result.NeutralStrokeAccessible := CWSFluentColorsMulti.flNeutralStrokeAccessible;
  Result.CompoundBrandBackground := CWSFluentColorsMulti.flCompoundBrandBackground;
  Result.CompoundBrandStroke := CWSFluentColorsMulti.flCompoundBrandStroke;
  Result.BrandForegroundLink := CWSFluentColorsMulti.flBrandForegroundLink;
  Result.BrandForegroundLinkHover := CWSFluentColorsMulti.flBrandForegroundLinkHover;
  Result.StatusSuccessBackground2 := CWSFluentColorsMulti.flStatusSuccessBackground2;
  Result.StatusSuccessForeground1 := CWSFluentColorsMulti.flStatusSuccessForeground1;
  Result.StatusWarningBackground2 := CWSFluentColorsMulti.flStatusWarningBackground2;
  Result.StatusWarningForeground1 := CWSFluentColorsMulti.flStatusWarningForeground1;
  Result.StatusDangerBackground2 := CWSFluentColorsMulti.flStatusDangerBackground2;
  Result.StatusDangerForeground1 := CWSFluentColorsMulti.flStatusDangerForeground1;
  Result.PaletteYellowBackground3 := CWSFluentColorsMulti.flPaletteYellowBackground3;
end;

function TCWSHelpFluentTokens.SameAs(const AOther: TCWSHelpFluentTokens): Boolean;
begin
  Result := CompareMem(@Self, @AOther, SizeOf(Self)); // TColor only, no gaps
end;

{ TCWSHelpFluentPalette }

class function TCWSHelpFluentPalette.FromTokens(
  const ATokens: TCWSHelpFluentTokens): TCWSHelpFluentPalette;
var
  LRgb: Cardinal;
  LDark: Boolean;

  function Pick(ALight, ADark: TColor): TColor;
  begin
    if LDark then
      Exit(ADark);
    Exit(ALight);
  end;

begin
  Result := Default(TCWSHelpFluentPalette);
  LRgb := ColorToRGB(ATokens.NeutralBackground1);
  LDark := GetRValue(LRgb) * 0.299 + GetGValue(LRgb) * 0.587 +
    GetBValue(LRgb) * 0.114 < 127.5;
  Result.IsDark := LDark;
  Result.Surface := ATokens.NeutralBackground1;
  // one step below the surface, as the window background of WinUI is
  Result.Panel := Pick(ATokens.NeutralBackground3, ATokens.NeutralBackground2);
  Result.Text := ATokens.NeutralForeground1;
  Result.TextDim := ATokens.NeutralForeground3;
  Result.TextDisabled := ATokens.NeutralForegroundDisabled;
  Result.Divider := Pick(ATokens.NeutralStroke2, ATokens.NeutralStroke3);
  Result.SubtleHover := Pick(ATokens.NeutralBackground3Hover, ATokens.NeutralBackground2Selected);
  Result.SubtlePressed := CWSHelpBlend(Result.SubtleHover, Result.Panel, 0.6);
  Result.SubtleSelectedHover := Pick(ATokens.NeutralBackground3Selected,
    ATokens.NeutralBackground2Hover);
  Result.Input := ATokens.NeutralBackground1;
  Result.InputHover := Pick(ATokens.NeutralBackground2, ATokens.NeutralBackground6);
  Result.InputFocused := Pick(ATokens.NeutralBackground1, ATokens.NeutralBackground2);
  Result.InputStroke := Pick(ATokens.NeutralStroke1, ATokens.NeutralStroke3);
  Result.InputEdge := ATokens.NeutralStrokeAccessible;
  Result.Accent := ATokens.CompoundBrandBackground;
  Result.AccentEdge := ATokens.CompoundBrandStroke;
  Result.AccentText := ATokens.BrandForegroundLink;
  Result.AccentTextHover := ATokens.BrandForegroundLinkHover;
  Result.Neutral := Pick(ATokens.NeutralBackground3, ATokens.NeutralBackground6);
  Result.InlineCode := Pick(ATokens.NeutralBackground5, ATokens.NeutralBackground1Hover);
  Result.CodeBlock := ATokens.NeutralBackground2; // dark: below the surface, keeps the contrast
  Result.TableHeader := Pick(ATokens.NeutralBackground3, ATokens.NeutralBackground2);
  Result.Success := ATokens.StatusSuccessForeground1;
  Result.Warning := ATokens.StatusWarningForeground1;
  Result.Danger := ATokens.StatusDangerForeground1;
  if Result.IsDark then
  begin
    Result.SuccessBack := CWSHelpBlend(ATokens.StatusSuccessBackground2, Result.Surface, 0.5);
    Result.WarningBack := CWSHelpBlend(ATokens.StatusWarningBackground2, Result.Surface, 0.4);
    Result.DangerBack := CWSHelpBlend(ATokens.StatusDangerBackground2, Result.Surface, 0.5);
  end
  else
  begin
    Result.SuccessBack := CWSHelpBlend(ATokens.StatusSuccessBackground2, Result.Surface, 0.35);
    Result.WarningBack := CWSHelpBlend(ATokens.StatusWarningBackground2, Result.Surface, 0.35);
    Result.DangerBack := CWSHelpBlend(ATokens.StatusDangerBackground2, Result.Surface, 0.35);
  end;
  Result.Marker := ATokens.PaletteYellowBackground3;
  Result.ScrollThumb := ATokens.NeutralForeground1;
  Result.ScrollTrack := Pick(ATokens.NeutralBackground3, ATokens.NeutralBackground6);
end;

{ TCWSHelpFluentTheme }

class function TCWSHelpFluentTheme.Instance: TCWSHelpFluentTheme;
begin
  if FInstance = nil then
    FInstance := TCWSHelpFluentTheme.CreateTheme;
  Result := FInstance;
end;

class procedure TCWSHelpFluentTheme.ReleaseInstance;
begin
  FreeAndNil(FInstance);
end;

constructor TCWSHelpFluentTheme.CreateTheme;
begin
  inherited Create;
  FListeners := TList<TNotifyEvent>.Create;
  FWindow := AllocateHWnd(WndProc);
  FTimer := TTimer.Create(nil);
  FTimer.Enabled := False;
  FTimer.Interval := PollInterval;
  FTimer.OnTimer := TimerTick;
  CWSFluentColorsMulti.RegisterThemeChange(MultiThemeChanged);
  Read(True);
end;

destructor TCWSHelpFluentTheme.Destroy;
begin
  CWSFluentColorsMulti.UnregisterThemeChange(MultiThemeChanged);
  FTimer.Free;
  if FWindow <> 0 then
    DeallocateHWnd(FWindow);
  FListeners.Free;
  inherited;
end;

class procedure TCWSHelpFluentTheme.SetColorSource(AValue: TCWSHelpFluentColorSource);
begin
  if FColorSource = AValue then
    Exit;
  FColorSource := AValue;
  if FInstance <> nil then
    FInstance.Refresh;
end;

procedure TCWSHelpFluentTheme.WndProc(var AMessage: TMessage);
begin
  if AMessage.Msg = WM_THEMECHECK then
    Refresh
  else
    AMessage.Result := DefWindowProc(FWindow, AMessage.Msg, AMessage.WParam, AMessage.LParam);
end;

procedure TCWSHelpFluentTheme.MultiThemeChanged;
begin
  // later: the application may set its accent right after the theme
  PostMessage(FWindow, WM_THEMECHECK, 0, 0);
end;

procedure TCWSHelpFluentTheme.TimerTick(Sender: TObject);
begin
  Refresh;
end;

procedure TCWSHelpFluentTheme.Read(AFirst: Boolean);
var
  LSingle, LMulti: TCWSHelpFluentTokens;
  LMultiReady: Boolean;
begin
  LSingle := TCWSHelpFluentTokens.FromFluentColors;
  LMulti := TCWSHelpFluentTokens.FromFluentColorsMulti;
  LMultiReady := LMulti.NeutralBackground1 <> LMulti.NeutralForeground1; // else never applied
  case FColorSource of
    fcsFluentColors:
      FUsesMulti := False;
    fcsFluentColorsMulti:
      FUsesMulti := LMultiReady;
  else
    if AFirst or not LMulti.SameAs(FMulti) then
      FUsesMulti := LMultiReady
    else if not LSingle.SameAs(FSingle) then
      FUsesMulti := False;
  end;
  FSingle := LSingle;
  FMulti := LMulti;
  if FUsesMulti then
    LSingle := LMulti;
  if AFirst or not LSingle.SameAs(FTokens) then
  begin
    FTokens := LSingle;
    FPalette := TCWSHelpFluentPalette.FromTokens(FTokens);
  end;
end;

procedure TCWSHelpFluentTheme.Refresh;
var
  LOld: TCWSHelpFluentTokens;
  LListener: TNotifyEvent;
begin
  LOld := FTokens;
  Read(False);
  if LOld.SameAs(FTokens) then
    Exit;
  for LListener in FListeners.ToArray do
    if FListeners.Contains(LListener) then // not removed by another one
      LListener(Self);
end;

procedure TCWSHelpFluentTheme.AddListener(const AListener: TNotifyEvent);
begin
  Refresh; // nobody watched while there was no listener
  FListeners.Add(AListener);
  FTimer.Enabled := True;
end;

class procedure TCWSHelpFluentTheme.RemoveListener(const AListener: TNotifyEvent);
begin
  if FInstance = nil then
    Exit;
  FInstance.FListeners.Remove(AListener);
  FInstance.FTimer.Enabled := FInstance.FListeners.Count > 0;
end;

initialization

finalization
  TCWSHelpFluentTheme.ReleaseInstance;

end.