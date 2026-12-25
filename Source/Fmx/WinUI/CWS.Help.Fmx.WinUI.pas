unit CWS.Help.Fmx.WinUI;

{ WinUI 3 look of the FMX help controls: colours, scroll bars, chrome of the
  container (CWS.Help.Fmx.WinUI.Chrome) and frame of the F1 window
  (CWS.Help.Fmx.WinUI.HelpForm) in the style of the CWStudio FMX Components
  Library (units CWSFMX.WinUI.*, a separate product).

    TCWSHelpWinUISkin.Attach(HelpContainer);   // embedded help
    TCWSHelpWinUISkin.Attach(HelpViewer);      // a viewer without container
    TCWSHelpWinUISkin.Attach(HelpManager);     // the F1 window

  The edit fields of the container get the context menu of
  CWS.Help.Fmx.WinUI.EditMenu, which follows the theme.

  The skin belongs to the control it was attached to and is freed with it;
  nothing has to be stored. A second Attach returns the existing skin.

  Palette: the nearest ICWSFMXPaletteSource above the control
  (TCWSFMXFormWinUI), else the application accent and the Windows app mode.
  The F1 window takes the palette of the form that owns the manager. Attach
  sets FormClass of the manager to TCWSHelpWinUIForm, unless the application
  has set a class of its own.

  Live updates: the skin is an invisible child control, so a WinUI form tells
  it about theme and accent changes as it tells every control of the library.
  On other forms it listens to TCWSFMXAccentChangedMessage and to the FMX
  message about a changed system appearance.

  What a theme change overwrites: ALL element styles of the style sheet (it
  starts from the light or dark preset), ListIndent, ListItemSpacing and
  ChromePalette. Own changes belong into OnThemeApplied. Topic, position,
  selection, matches and zoom stay. }

interface

uses
  System.Classes, System.Types, System.UITypes, System.Messaging,
  FMX.Types, FMX.Controls,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.ScrollBox,
  CWS.Help.Core.Style,
  CWS.Help.Fmx.Skin, CWS.Help.Fmx.Viewer, CWS.Help.Fmx.Container, CWS.Help.Fmx.HelpForm;

type
  /// <summary>WinUI scroll bars (TCWSFMXScrollBar) over the content: a thin
  /// indicator that expands under the pointer.</summary>
  TCWSHelpWinUIScrollBars = class(TCWSHelpScrollBars, ICWSFMXScrollBarHost)
  private
    FVBar: TCWSFMXScrollBar;
    FHBar: TCWSFMXScrollBar;
    FPalette: TCWSFMXPalette;
    procedure SetPalette(const AValue: TCWSFMXPalette);
    procedure AnimationTick(const AFrameMs: Double);
    function SnapToPixels(const ARect: TRectF): TRectF;
    procedure PlaceBar(ABar: TCWSFMXScrollBar; ANeeded: Boolean; const ARect: TRectF);
    { ICWSFMXScrollBarHost }
    procedure GetScrollInfo(const AVertical: Boolean; out APosition, ARange, AViewport,
      AExtent: Single);
    procedure SetScrollPosition(const AVertical: Boolean; const APosition: Single);
    procedure ShowIndicators;
    procedure UpdateTimer;
    procedure StopWheel;
    function GetIndicatorOpacity: Single;
    function GetScrollBarsEnabled: Boolean;
    function GetPalette: TCWSFMXPalette;
  protected
    procedure EnabledChanged; override;
  public
    constructor CreateFor(AControl, AParent: TControl; const AHost: ICWSHelpScrollHost); override;
    destructor Destroy; override;
    procedure ScrollChanged; override;
    property VerticalBar: TCWSFMXScrollBar read FVBar;
    property HorizontalBar: TCWSFMXScrollBar read FHBar;
    property Palette: TCWSFMXPalette read FPalette write SetPalette;
  end;

  /// <summary>Keeps a help control in the colours of the WinUI theme around it.
  /// Create it with Attach.</summary>
  TCWSHelpWinUISkin = class(TControl, ICWSFMXPaletteClient)
  private
    FContainer: TCWSHelpContainer;
    FViewer: TCWSHelpViewer;
    FManager: TCWSHelpManager;
    FSource: TFmxObject;
    FReady: Boolean;
    FPalette: TCWSFMXPalette;
    FTransparentPanel: Boolean;
    FAccentId: TMessageSubscriptionId;
    FAppearanceId: TMessageSubscriptionId;
    FPreviousApplyStyle: TCWSHelpFormEvent;
    FOnThemeApplied: TNotifyEvent;
    constructor CreateFor(ATarget: TComponent; ASource: TFmxObject);
    class function Install(ATarget: TComponent; ASource: TFmxObject = nil): TCWSHelpWinUISkin; static;
    procedure SetOnThemeApplied(const AValue: TNotifyEvent);
    procedure AppearanceMessage(const Sender: TObject; const M: TMessage);
    procedure ManagerApplyStyle(Sender: TObject; AForm: TCWSHelpForm);
    procedure HelpFormThemeApplied(Sender: TObject);
    function HasBackdrop: Boolean;
    procedure UpdateTheme(AForce: Boolean);
    procedure UpdateHelpForm(AForce: Boolean);
    procedure UpdateBars(AParent: TFmxObject);
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    procedure ParentChanged; override;
    procedure AncestorParentChanged; override;
    procedure Notification(AComponent: TComponent; AOperation: TOperation); override;
  public
    destructor Destroy; override;
    class function Attach(AContainer: TCWSHelpContainer): TCWSHelpWinUISkin; overload; static;
    class function Attach(AViewer: TCWSHelpViewer): TCWSHelpWinUISkin; overload; static;
    /// <summary>Themes the F1 window of AManager like the form that owns AManager.</summary>
    class function Attach(AManager: TCWSHelpManager): TCWSHelpWinUISkin; overload; static;
    /// <summary>Style sheet for APalette (font sizes, spacing and colours);
    /// ASurface is the colour behind the text.</summary>
    class procedure ApplyToStyleSheet(ASheet: TCWSHelpStyleSheet; const APalette: TCWSFMXPalette;
      ASurface: TAlphaColor); static;
    /// <summary>Chrome colours for APalette on the window background ABase.</summary>
    class function ChromePaletteOf(const APalette: TCWSFMXPalette;
      ABase: TAlphaColor): TCWSHelpChromePalette; static;
    /// <summary>The palette applied last.</summary>
    property Palette: TCWSFMXPalette read FPalette;
    /// <summary>The themed container (nil for a lone viewer or a manager).</summary>
    property Container: TCWSHelpContainer read FContainer;
    /// <summary>The themed viewer (nil for a manager).</summary>
    property Viewer: TCWSHelpViewer read FViewer;
    /// <summary>Fires each time the theme was written to the control; the place for
    /// own changes of the style sheet. Assigning it applies the theme once more.
    /// Sender is the skin of the control (for a manager: of its help window).</summary>
    property OnThemeApplied: TNotifyEvent read FOnThemeApplied write SetOnThemeApplied;
  end;

implementation

uses
  System.SysUtils, System.Math,

  FMX.Forms, FMX.Platform,
  CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Animator, CWSFMX.WinUI.Form,
  CWS.Help.Core.Types, CWS.Help.Core.Document,
  CWS.Help.Fmx.WinUI.Chrome, CWS.Help.Fmx.WinUI.EditMenu, CWS.Help.Fmx.WinUI.HelpForm;

const
  PxToPt = 72 / 96;

{ TCWSHelpWinUIScrollBars }

constructor TCWSHelpWinUIScrollBars.CreateFor(AControl, AParent: TControl;
  const AHost: ICWSHelpScrollHost);

  function NewBar(AVertical: Boolean): TCWSFMXScrollBar;
  begin
    Result := TCWSFMXScrollBar.CreateForHost(Self, Self, AVertical);
    Result.Cursor := crArrow; // not the I-beam of the text below
    Result.Parent := Self;
  end;

begin
  inherited;
  FPalette := FindPalette(Self);
  FVBar := NewBar(True);
  FHBar := NewBar(False);
  ScrollChanged;
end;

destructor TCWSHelpWinUIScrollBars.Destroy;
begin
  TCWSFMXAnimator.Unsubscribe(AnimationTick);
  inherited;
end;

procedure TCWSHelpWinUIScrollBars.SetPalette(const AValue: TCWSFMXPalette);
begin
  FPalette := AValue;
  FVBar.Repaint;
  FHBar.Repaint;
end;

procedure TCWSHelpWinUIScrollBars.EnabledChanged;
begin
  inherited;
  if FHBar <> nil then
  begin
    FVBar.Repaint;
    FHBar.Repaint;
  end;
end;

function TCWSHelpWinUIScrollBars.SnapToPixels(const ARect: TRectF): TRectF;
var
  LScale: Single;

  function Snap(const APoint: TPointF): TPointF;
  begin
    Result := LocalToAbsolute(APoint);
    Result := AbsoluteToLocal(PointF(Round(Result.X * LScale) / LScale,
      Round(Result.Y * LScale) / LScale));
  end;

begin
  Result := ARect;
  if Scene = nil then
    Exit;
  LScale := Scene.GetSceneScale;
  if LScale > 0 then
    Result := TRectF.Create(Snap(ARect.TopLeft), Snap(ARect.BottomRight));
end;

procedure TCWSHelpWinUIScrollBars.PlaceBar(ABar: TCWSFMXScrollBar; ANeeded: Boolean;
  const ARect: TRectF);
begin
  if ANeeded then
    ABar.BoundsRect := SnapToPixels(ARect)
  else if ABar.Visible then
    ABar.SetExpanded(False); // thin again when it comes back
  ABar.Visible := ANeeded;
  ABar.Repaint;
end;

procedure TCWSHelpWinUIScrollBars.ScrollChanged;
const
  Margin = WinUIScrollBarMargin;
  Size = WinUIScrollBarSize;
var
  LPosition, LRange, LViewport, LCorner: Single;
  LNeedV, LNeedH: Boolean;
begin
  if FHBar = nil then
    Exit; // still in the constructor
  Host.GetScrollInfo(True, LPosition, LRange, LViewport);
  LNeedV := LRange > 0.5;
  Host.GetScrollInfo(False, LPosition, LRange, LViewport);
  LNeedH := LRange > 0.5;
  LCorner := IfThen(LNeedV and LNeedH, Size + 3 * Margin, Margin);
  PlaceBar(FVBar, LNeedV, RectF(Width - Margin - Size, Margin, Width - Margin,
    Max(Margin, Height - LCorner)));
  PlaceBar(FHBar, LNeedH, RectF(Margin, Height - Margin - Size, Max(Margin, Width - LCorner),
    Height - Margin));
end;

procedure TCWSHelpWinUIScrollBars.AnimationTick(const AFrameMs: Double);
var
  LBusy: Boolean;
begin
  LBusy := FVBar.Tick(AFrameMs);
  LBusy := FHBar.Tick(AFrameMs) or LBusy;
  if not LBusy then
    TCWSFMXAnimator.Unsubscribe(AnimationTick);
end;

procedure TCWSHelpWinUIScrollBars.GetScrollInfo(const AVertical: Boolean; out APosition, ARange,
  AViewport, AExtent: Single);
begin
  Host.GetScrollInfo(AVertical, APosition, ARange, AViewport);
  AExtent := ARange + AViewport;
end;

procedure TCWSHelpWinUIScrollBars.SetScrollPosition(const AVertical: Boolean;
  const APosition: Single);
begin
  Host.SetScrollPosition(AVertical, APosition);
end;

procedure TCWSHelpWinUIScrollBars.ShowIndicators;
begin
  // as in TCWSFMXScrollBox: the thin indicator of a needed bar never hides
end;

procedure TCWSHelpWinUIScrollBars.UpdateTimer;
begin
  // runs only until the first tick on which no bar has anything left to do
  TCWSFMXAnimator.Subscribe(AnimationTick, Self);
end;

procedure TCWSHelpWinUIScrollBars.StopWheel;
var
  LVertical: Boolean;
  LPosition, LRange, LViewport: Single;
begin
  for LVertical := False to True do
  begin
    Host.GetScrollInfo(LVertical, LPosition, LRange, LViewport);
    Host.SetScrollPosition(LVertical, LPosition);
  end;
end;

function TCWSHelpWinUIScrollBars.GetIndicatorOpacity: Single;
begin
  Result := 1;
end;

function TCWSHelpWinUIScrollBars.GetScrollBarsEnabled: Boolean;
begin
  Result := AbsoluteEnabled;
end;

function TCWSHelpWinUIScrollBars.GetPalette: TCWSFMXPalette;
begin
  Result := FPalette;
end;

{ TCWSHelpWinUISkin }

class function TCWSHelpWinUISkin.Attach(AContainer: TCWSHelpContainer): TCWSHelpWinUISkin;
begin
  Result := Install(AContainer);
end;

class function TCWSHelpWinUISkin.Attach(AViewer: TCWSHelpViewer): TCWSHelpWinUISkin;
begin
  Result := Install(AViewer);
end;

class function TCWSHelpWinUISkin.Attach(AManager: TCWSHelpManager): TCWSHelpWinUISkin;
begin
  Result := Install(AManager);
end;

class function TCWSHelpWinUISkin.Install(ATarget: TComponent;
  ASource: TFmxObject): TCWSHelpWinUISkin;
var
  LIndex: Integer;
begin
  for LIndex := 0 to ATarget.ComponentCount - 1 do
    if ATarget.Components[LIndex] is TCWSHelpWinUISkin then
      Exit(TCWSHelpWinUISkin(ATarget.Components[LIndex]));
  Result := TCWSHelpWinUISkin.CreateFor(ATarget, ASource);
end;

constructor TCWSHelpWinUISkin.CreateFor(ATarget: TComponent; ASource: TFmxObject);
begin
  inherited Create(ATarget);
  Stored := False;
  Locked := True;
  HitTest := False;
  CanFocus := False;
  Visible := False;
  SetBounds(0, 0, 0, 0);
  FSource := ASource;
  if FSource <> nil then
    FSource.FreeNotification(Self);
  if ATarget is TCWSHelpManager then
  begin
    FManager := TCWSHelpManager(ATarget);
    FPreviousApplyStyle := FManager.OnApplyStyle;
    FManager.OnApplyStyle := ManagerApplyStyle;
    if FManager.Owner is TFmxObject then
      Parent := TFmxObject(FManager.Owner);
    if FManager.FormClass = TCWSHelpForm then
      FManager.FormClass := TCWSHelpWinUIForm;
  end
  else
  begin
    if ATarget is TCWSHelpContainer then
    begin
      FContainer := TCWSHelpContainer(ATarget);
      FContainer.ScrollBarsClass := TCWSHelpWinUIScrollBars;
      FContainer.ChromePainterClass := TCWSHelpWinUIChromePainter;
      FViewer := FContainer.Viewer;
      TCWSHelpEditMenu.Attach(FContainer); // the FMX menu of its edits is always light
    end
    else
    begin
      FViewer := TCWSHelpViewer(ATarget);
      FViewer.ScrollBarsClass := TCWSHelpWinUIScrollBars;
    end;
    Parent := TFmxObject(ATarget);
  end;
  FAccentId := TMessageManager.DefaultManager.SubscribeToMessage(TCWSFMXAccentChangedMessage,
    AppearanceMessage);
  FAppearanceId := TMessageManager.DefaultManager.SubscribeToMessage(
    TSystemAppearanceChangedMessage, AppearanceMessage);
  FReady := True;
  UpdateTheme(True);
end;

destructor TCWSHelpWinUISkin.Destroy;
var
  LOurs: TCWSHelpFormEvent;
begin
  if FReady then
  begin
    TMessageManager.DefaultManager.Unsubscribe(TCWSFMXAccentChangedMessage, FAccentId);
    TMessageManager.DefaultManager.Unsubscribe(TSystemAppearanceChangedMessage, FAppearanceId);
  end;
  if FManager <> nil then
  begin
    LOurs := ManagerApplyStyle;
    if TMethod(FManager.OnApplyStyle) = TMethod(LOurs) then
      FManager.OnApplyStyle := FPreviousApplyStyle;
    if FManager.FormClass = TCWSHelpWinUIForm then
      FManager.FormClass := TCWSHelpForm;
  end;
  inherited;
end;

procedure TCWSHelpWinUISkin.Notification(AComponent: TComponent; AOperation: TOperation);
begin
  inherited;
  if (AOperation = opRemove) and (AComponent = FSource) then
  begin
    FSource := nil;
    // its event handler belongs to the source
    FOnThemeApplied := nil;
  end;
end;

procedure TCWSHelpWinUISkin.SetOnThemeApplied(const AValue: TNotifyEvent);
begin
  FOnThemeApplied := AValue;
  if Assigned(AValue) then
    UpdateTheme(True);
end;

{ ---- theme changes ---- }

procedure TCWSHelpWinUISkin.PaletteChanged;
begin
  UpdateTheme(False);
end;

procedure TCWSHelpWinUISkin.AppearanceMessage(const Sender: TObject; const M: TMessage);
begin
  UpdateTheme(False);
end;

procedure TCWSHelpWinUISkin.ParentChanged;
begin
  inherited;
  UpdateTheme(False);
end;

procedure TCWSHelpWinUISkin.AncestorParentChanged;
begin
  inherited;
  UpdateTheme(False);
end;

function TCWSHelpWinUISkin.HasBackdrop: Boolean;
var
  LObject: TFmxObject;
begin
  LObject := Parent;
  while (LObject <> nil) and not (LObject is TCommonCustomForm) do
    LObject := LObject.Parent;
  Result := ((LObject is TCWSFMXFormWinUI) and TCWSFMXFormWinUI(LObject).IsBackdropActive) or
    ((LObject is TCWSHelpWinUIForm) and TCWSHelpWinUIForm(LObject).IsBackdropActive);
end;

procedure TCWSHelpWinUISkin.UpdateTheme(AForce: Boolean);
var
  LPalette: TCWSFMXPalette;
  LBackdrop: Boolean;
  LChrome: TCWSHelpChromePalette;

  function SamePalette: Boolean;
  begin
    // everything after IsDark is TAlphaColor, without gaps
    Result := (LPalette.IsDark = FPalette.IsDark) and CompareMem(@LPalette.Accent,
      @FPalette.Accent, SizeOf(LPalette) - (NativeInt(@LPalette.Accent) - NativeInt(@LPalette)));
  end;

begin
  if not FReady or (csDestroying in ComponentState) or (csDestroying in Owner.ComponentState) then
    Exit;
  if FManager <> nil then
  begin
    UpdateHelpForm(AForce);
    Exit;
  end;
  if FSource <> nil then
    LPalette := FindPalette(FSource)
  else
    LPalette := FindPalette(Self);
  LBackdrop := HasBackdrop;
  if not AForce and SamePalette and (LBackdrop = FTransparentPanel) then
    Exit;
  FPalette := LPalette;
  FTransparentPanel := LBackdrop;
  if (FSource <> nil) and (Owner.Owner is TCWSHelpWinUIForm) then
    TCWSHelpWinUIForm(Owner.Owner).Palette := FPalette;

  FViewer.StyleSheet.BeginUpdate; // one new layout at the end
  try
    // text lies on the content layer of a WinUI page
    ApplyToStyleSheet(FViewer.StyleSheet, FPalette,
      BlendOver(FPalette.LayerFillDefault, FPalette.SolidBackgroundFillBase));
    if FContainer <> nil then
    begin
      LChrome := ChromePaletteOf(FPalette, FPalette.SolidBackgroundFillBase);
      if FTransparentPanel then
        LChrome.Panel := TAlphaColors.Null;
      if FContainer.ChromePainter is TCWSHelpWinUIChromePainter then
        TCWSHelpWinUIChromePainter(FContainer.ChromePainter).Palette := FPalette;
      FContainer.ChromePalette := LChrome;
    end;
    if Assigned(FOnThemeApplied) then
      FOnThemeApplied(Self);
  finally
    FViewer.StyleSheet.EndUpdate;
  end;
  UpdateBars(TFmxObject(Owner));
end;

procedure TCWSHelpWinUISkin.UpdateBars(AParent: TFmxObject);
var
  LIndex: Integer;
begin
  for LIndex := 0 to AParent.ChildrenCount - 1 do
    if AParent.Children[LIndex] is TCWSHelpWinUIScrollBars then
      TCWSHelpWinUIScrollBars(AParent.Children[LIndex]).Palette := FPalette
    else
      UpdateBars(AParent.Children[LIndex]);
end;

{ ---- F1 window ---- }

procedure TCWSHelpWinUISkin.ManagerApplyStyle(Sender: TObject; AForm: TCWSHelpForm);
var
  LSkin: TCWSHelpWinUISkin;
begin
  LSkin := Install(AForm.Container, Self);
  if LSkin.FSource <> Self then
  begin
    // the window was used by another manager before
    LSkin.FSource := Self;
    FreeNotification(LSkin);
  end;
  LSkin.OnThemeApplied := HelpFormThemeApplied; // applies the theme over the preset
  if Assigned(FPreviousApplyStyle) then
    FPreviousApplyStyle(Sender, AForm);
end;

procedure TCWSHelpWinUISkin.HelpFormThemeApplied(Sender: TObject);
begin
  if Assigned(FOnThemeApplied) then
    FOnThemeApplied(Sender);
end;

procedure TCWSHelpWinUISkin.UpdateHelpForm(AForce: Boolean);
var
  LForm: TCWSHelpForm;
  LIndex: Integer;
begin
  if not TCWSHelpForm.HasInstance or (FManager.Project = nil) then
    Exit;
  LForm := TCWSHelpForm.Instance;
  if LForm.Container.Project <> FManager.Project then
    Exit;
  for LIndex := 0 to LForm.Container.ComponentCount - 1 do
    if (LForm.Container.Components[LIndex] is TCWSHelpWinUISkin) and
      (TCWSHelpWinUISkin(LForm.Container.Components[LIndex]).FSource = Self) then
    begin
      TCWSHelpWinUISkin(LForm.Container.Components[LIndex]).UpdateTheme(AForce);
      Exit;
    end;
  ManagerApplyStyle(FManager, LForm); // attached while the window exists
end;

{ ---- mapping of the WinUI tokens ---- }

class function TCWSHelpWinUISkin.ChromePaletteOf(const APalette: TCWSFMXPalette;
  ABase: TAlphaColor): TCWSHelpChromePalette;
begin
  Result.Panel := ABase;
  Result.InputBack := BlendOver(APalette.ControlFillDefault, ABase);
  Result.Text := BlendOver(APalette.TextFillPrimary, ABase);
  Result.TextDim := BlendOver(APalette.TextFillSecondary, ABase);
  Result.Border := BlendOver(APalette.DividerStrokeDefault, ABase);
  Result.Hover := BlendOver(APalette.SubtleFillSecondary, ABase);
  Result.Pressed := BlendOver(APalette.SubtleFillTertiary, ABase);
  Result.Selected := BlendOver(APalette.ControlAltFillQuarternary, ABase);
  Result.Accent := BlendOver(APalette.AccentTextFillPrimary, ABase);
end;

class procedure TCWSHelpWinUISkin.ApplyToStyleSheet(ASheet: TCWSHelpStyleSheet;
  const APalette: TCWSFMXPalette; ASurface: TAlphaColor);
const
  // WinUI type ramp: Title, Subtitle, Body Large, Body Strong, Body Strong, Caption
  HeadingSizes: array[1..6] of Single = (WinUITypeTitleSize, WinUITypeSubtitleSize,
    WinUITypeBodyLargeSize, WinUITypeBodySize, WinUITypeBodySize, WinUITypeCaptionSize);
  HeadingTop: array[1..6] of Single = (WinUISpacingSections, WinUISpacingSections,
    WinUISpacingCard, WinUISpacingCard, WinUISpacingHeader, WinUISpacingHeader);
  // Segoe UI Variable is 1.33 high by itself, the ramp wants 20 px for 14 px text
  BodyLineHeight = 1.08;
  // of SystemFillColorCaution (dark theme): a yellow marker, the light token is brown
  MarkerYellow = TAlphaColor($FFFCE100);
var
  LLevel: Integer;
  LStyle: TCWSHelpElementStyle;

  function Over(AColor: TAlphaColor): TAlphaColor;
  begin
    Result := BlendOver(AColor, ASurface);
  end;

  procedure SetCallout(AKind: TCWSHelpCalloutKind; AColor, ABackground: TAlphaColor);
  begin
    ASheet.CalloutStyle(AKind).BorderColor := Over(AColor);
    ASheet.CalloutStyle(AKind).BackColor := Over(ABackground);
  end;

begin
  ASheet.BeginUpdate;
  try
    // spacing, monospaced code font and the syntax colours come from the preset
    if APalette.IsDark then
      ASheet.LoadPreset(hspDark)
    else
      ASheet.LoadPreset(hspLight);

    LStyle := ASheet.Body;
    LStyle.FontFamily := WinUITextFontFamily;
    LStyle.FontSize := WinUITypeBodySize * PxToPt;
    LStyle.LineHeight := BodyLineHeight;
    LStyle.Color := Over(APalette.TextFillPrimary);
    LStyle.BackColor := ASurface;
    // right and bottom: wider than an expanded scroll bar (13 px)
    LStyle.Padding.SetAll(WinUISpacingSections, WinUISpacingCard, WinUISpacingSections,
      WinUISpacingSections);
    ASheet.Paragraph.Margin.SetAll(0, 0, 0, WinUISpacingHeader);

    for LLevel := 1 to 6 do
    begin
      LStyle := ASheet.HeadingStyle(LLevel);
      LStyle.FontFamily := WinUIFontFamilyForSize(HeadingSizes[LLevel]);
      LStyle.FontSize := HeadingSizes[LLevel] * PxToPt;
      LStyle.LineHeight := 1;
      LStyle.Margin.SetAll(0, HeadingTop[LLevel], 0, WinUISpacingControls);
      LStyle.BorderWidth := 0;
      LStyle.Padding.SetAll(0, 0, 0, 0);
    end;
    ASheet.H5.Color := Over(APalette.TextFillSecondary);
    ASheet.H6.Color := Over(APalette.TextFillSecondary);

    ASheet.Link.Color := Over(APalette.AccentTextFillPrimary);
    ASheet.LinkHover.Color := Over(APalette.AccentTextFillSecondary);

    ASheet.InlineCode.BackColor := Over(APalette.ControlAltFillQuarternary);
    ASheet.InlineCode.CornerRadius := WinUIControlCornerRadius;
    ASheet.InlineCode.Padding.SetAll(2, 0, 2, 0); // drawn into the word space, which is narrow here

    LStyle := ASheet.CodeBlock;
    LStyle.FontSize := 13 * PxToPt;
    if APalette.IsDark then
      LStyle.BackColor := Over(APalette.ControlAltFillSecondary) // darker: keeps the contrast
    else
      LStyle.BackColor := Over(APalette.CardBackgroundFillDefault);
    LStyle.BorderColor := Over(APalette.DividerStrokeDefault);
    LStyle.BorderWidth := 1;
    LStyle.CornerRadius := WinUIOverlayCornerRadius;

    ASheet.BlockQuote.Color := Over(APalette.TextFillSecondary);
    ASheet.BlockQuote.BorderColor := Over(APalette.ControlStrongFillDefault);
    ASheet.BlockQuote.BorderWidth := 3;

    // as InfoBar: informational, success, warning, error; Important = accent tint
    SetCallout(hckNote, APalette.SystemFillAttention, APalette.SystemFillAttentionBackground);
    SetCallout(hckTip, APalette.SystemFillSuccess, APalette.SystemFillSuccessBackground);
    SetCallout(hckImportant, APalette.AccentTextFillPrimary,
      WithOpacity(APalette.AccentFillDefault, 0.15));
    SetCallout(hckWarning, APalette.SystemFillCaution, APalette.SystemFillCautionBackground);
    SetCallout(hckCaution, APalette.SystemFillCritical, APalette.SystemFillCriticalBackground);

    ASheet.Table.BorderColor := Over(APalette.DividerStrokeDefault);
    ASheet.TableHeader.BackColor := Over(APalette.ControlAltFillSecondary);
    ASheet.TableCell.Padding.SetAll(WinUISpacingHeader, 6, WinUISpacingHeader, 6);
    ASheet.ListMarker.Color := Over(APalette.TextFillSecondary);
    ASheet.Image.BorderColor := Over(APalette.DividerStrokeDefault);
    ASheet.ThematicBreak.BorderColor := Over(APalette.DividerStrokeDefault);
    ASheet.ThematicBreak.BorderWidth := 1;

    // the text keeps its colour on both, so they are tints
    ASheet.Selection.BackColor := Over(WithOpacity(APalette.Accent.Base,
      IfThen(APalette.IsDark, 0.45, 0.3)));
    ASheet.SearchHighlight.BackColor := Over(WithOpacity(MarkerYellow,
      IfThen(APalette.IsDark, 0.35, 0.5)));

    ASheet.CodeComment.Color := Over(APalette.TextFillSecondary);
  finally
    ASheet.EndUpdate;
  end;
end;

end.
