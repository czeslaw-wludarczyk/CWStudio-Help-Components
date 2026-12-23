unit CWS.Help.Vcl.Fluent;

{ Fluent (WinUI 3) look of the VCL help controls: colours, scroll bars and
  chrome of the container (CWS.Help.Vcl.Fluent.Chrome) and caption of the F1
  window (CWS.Help.Vcl.Fluent.HelpForm) in the theme of the CWStudio Components
  Library (units CWSFluentColors and CWSFluentColorsMulti, a separate product).

    TCWSHelpFluentSkin.Attach(HelpContainer);   // embedded help
    TCWSHelpFluentSkin.Attach(HelpViewer);      // a viewer without container
    TCWSHelpFluentSkin.Attach(HelpManager);     // the F1 window

  The skin belongs to the control it was attached to and is freed with it;
  nothing has to be stored. A second Attach returns the existing skin. Freeing a
  skin while its control lives brings the native look back.

  Live updates: the application does nothing. It calls FluentApplyTheme (or
  FluentSetDarkMode, FluentApplySystemTheme) and assigns its accent to the fl*
  variables as for its own controls; CWS.Help.Vcl.Fluent.Theme finds out within
  250 ms. TCWSHelpFluentSkin.Refresh applies a change at once. The callbacks
  FluentOnThemeChange and FluentOnSystemThemeChange of the library stay free for
  the application.

  Accent: the help uses flCompoundBrandBackground (pills), flCompoundBrandStroke
  (line of a focused edit), flBrandForegroundLink and
  flBrandForegroundLinkHover (texts). FluentApplyTheme resets them, so an
  application with an accent of its own assigns them after each call.

  What a theme change overwrites: ALL element styles of the style sheet (it
  starts from the light or dark preset), ListIndent, ListItemSpacing and
  ChromePalette. Own changes belong into OnThemeApplied. Topic, position,
  selection, matches and zoom stay.

  With VCL styles: the skin wins. Attach switches Viewer.FollowVclStyle off (it
  is on again when the skin is freed) and FollowVclStyle of a skinned manager
  has no effect on its window. }

interface

uses
  System.Classes, System.UITypes,
  Vcl.Forms,
  CWS.Help.Core.Style,
  CWS.Help.Vcl.Viewer, CWS.Help.Vcl.Container, CWS.Help.Vcl.HelpForm,
  CWS.Help.Vcl.Fluent.Theme;

type
  TCWSHelpFluentColorSource = CWS.Help.Vcl.Fluent.Theme.TCWSHelpFluentColorSource;
  TCWSHelpFluentPalette = CWS.Help.Vcl.Fluent.Theme.TCWSHelpFluentPalette;

  /// <summary>Keeps a help control in the colours of the library. Create it with
  /// Attach.</summary>
  TCWSHelpFluentSkin = class(TComponent)
  private
    FContainer: TCWSHelpContainer;
    FViewer: TCWSHelpViewer;
    FManager: TCWSHelpManager;
    FSource: TCWSHelpFluentSkin;
    FReady: Boolean;
    FPalette: TCWSHelpFluentPalette;
    FSavedSheet: TCWSHelpStyleSheet;
    FSavedBorder: TBorderStyle;
    FSavedFollow: Boolean;
    FPreviousApplyStyle: TCWSHelpFormEvent;
    FOnThemeApplied: TNotifyEvent;
    constructor CreateFor(ATarget: TComponent; ASource: TCWSHelpFluentSkin);
    class function Find(ATarget: TComponent): TCWSHelpFluentSkin; static;
    class function Install(ATarget: TComponent;
      ASource: TCWSHelpFluentSkin = nil): TCWSHelpFluentSkin; static;
    procedure SetOnThemeApplied(const AValue: TNotifyEvent);
    procedure ThemeChanged(Sender: TObject);
    procedure ManagerApplyStyle(Sender: TObject; AForm: TCWSHelpForm);
    procedure HelpFormThemeApplied(Sender: TObject);
    procedure ApplyTheme;
    procedure ApplyToOpenHelpForm;
    procedure RestoreViewer;
    procedure RestoreManager;
    class function GetColorSource: TCWSHelpFluentColorSource; static;
    class procedure SetColorSource(AValue: TCWSHelpFluentColorSource); static;
  protected
    procedure Notification(AComponent: TComponent; AOperation: TOperation); override;
  public
    destructor Destroy; override;
    class function Attach(AContainer: TCWSHelpContainer): TCWSHelpFluentSkin; overload; static;
    class function Attach(AViewer: TCWSHelpViewer): TCWSHelpFluentSkin; overload; static;
    /// <summary>Themes the F1 window of AManager.</summary>
    class function Attach(AManager: TCWSHelpManager): TCWSHelpFluentSkin; overload; static;
    /// <summary>Applies changed colours of the library to all skins now, without
    /// waiting for the next check.</summary>
    class procedure Refresh; static;
    /// <summary>Style sheet for APalette (font sizes, spacing and colours).</summary>
    class procedure ApplyToStyleSheet(ASheet: TCWSHelpStyleSheet;
      const APalette: TCWSHelpFluentPalette); static;
    /// <summary>Chrome colours for APalette.</summary>
    class function ChromePaletteOf(const APalette: TCWSHelpFluentPalette): TCWSHelpChromePalette; static;
    /// <summary>Colour unit of the library to use, for all skins. fcsAuto (default):
    /// CWSFluentColorsMulti once a theme was applied to it, else CWSFluentColors;
    /// with both in use the one that changed last.</summary>
    class property ColorSource: TCWSHelpFluentColorSource read GetColorSource write SetColorSource;
    /// <summary>The palette applied last.</summary>
    property Palette: TCWSHelpFluentPalette read FPalette;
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
  System.SysUtils, System.Math, Vcl.Graphics,
  CWS.Help.Core.Types, CWS.Help.Core.Document,
  CWS.Help.Vcl.Canvas, CWS.Help.Vcl.Fluent.Chrome, CWS.Help.Vcl.Fluent.HelpForm;

const
  PxToPt = 72 / 96;

{ TCWSHelpFluentSkin }

class function TCWSHelpFluentSkin.Attach(AContainer: TCWSHelpContainer): TCWSHelpFluentSkin;
begin
  Result := Install(AContainer);
end;

class function TCWSHelpFluentSkin.Attach(AViewer: TCWSHelpViewer): TCWSHelpFluentSkin;
begin
  Result := Install(AViewer);
end;

class function TCWSHelpFluentSkin.Attach(AManager: TCWSHelpManager): TCWSHelpFluentSkin;
begin
  Result := Install(AManager);
end;

class function TCWSHelpFluentSkin.Find(ATarget: TComponent): TCWSHelpFluentSkin;
var
  LIndex: Integer;
begin
  for LIndex := 0 to ATarget.ComponentCount - 1 do
    if ATarget.Components[LIndex] is TCWSHelpFluentSkin then
      Exit(TCWSHelpFluentSkin(ATarget.Components[LIndex]));
  Result := nil;
end;

class function TCWSHelpFluentSkin.Install(ATarget: TComponent;
  ASource: TCWSHelpFluentSkin): TCWSHelpFluentSkin;
begin
  Result := Find(ATarget);
  if Result = nil then
    Result := TCWSHelpFluentSkin.CreateFor(ATarget, ASource);
end;

constructor TCWSHelpFluentSkin.CreateFor(ATarget: TComponent; ASource: TCWSHelpFluentSkin);
begin
  inherited Create(ATarget);
  FSource := ASource;
  if FSource <> nil then
    FSource.FreeNotification(Self);
  if ATarget is TCWSHelpManager then
  begin
    FManager := TCWSHelpManager(ATarget);
    FPreviousApplyStyle := FManager.OnApplyStyle;
    FManager.OnApplyStyle := ManagerApplyStyle;
    FReady := True;
    if FManager.FormClass = TCWSHelpForm then
      FManager.FormClass := TCWSHelpFluentForm;
    ApplyToOpenHelpForm; // when the class of an open window did not change
    Exit;
  end;

  if ATarget is TCWSHelpContainer then
  begin
    FContainer := TCWSHelpContainer(ATarget);
    FViewer := FContainer.Viewer;
  end
  else
    FViewer := TCWSHelpViewer(ATarget);
  FSavedFollow := FViewer.FollowVclStyle;
  FSavedBorder := FViewer.BorderStyle;
  FSavedSheet := TCWSHelpStyleSheet.Create;
  FSavedSheet.Assign(FViewer.StyleSheet);
  FViewer.BorderStyle := bsNone;
  TCWSHelpFluentTheme.Instance.AddListener(ThemeChanged);
  FReady := True;
  if FContainer <> nil then
  begin
    // the colours first: nothing is painted twice
    FContainer.ChromePalette := ChromePaletteOf(TCWSHelpFluentTheme.Instance.Palette);
    FContainer.ScrollBarsClass := TCWSHelpFluentScrollBars;
    FContainer.ChromePainterClass := TCWSHelpFluentChromePainter;
  end
  else
    FViewer.ScrollBarsClass := TCWSHelpFluentScrollBars;
  ApplyTheme;
end;

destructor TCWSHelpFluentSkin.Destroy;
begin
  if FReady then
  begin
    FReady := False;
    TCWSHelpFluentTheme.RemoveListener(ThemeChanged);
    if FManager <> nil then
      RestoreManager
    else if (Owner <> nil) and not (csDestroying in Owner.ComponentState) then
      RestoreViewer; // no Owner: the control destroys its components
  end;
  FSavedSheet.Free;
  inherited;
end;

procedure TCWSHelpFluentSkin.RestoreViewer;
begin
  if FContainer <> nil then
  begin
    if FContainer.ChromePainterClass = TCWSHelpFluentChromePainter then
      FContainer.ChromePainterClass := nil;
    if FContainer.ScrollBarsClass = TCWSHelpFluentScrollBars then
      FContainer.ScrollBarsClass := nil;
    FContainer.ChromePalette := TCWSHelpChromePalette.System;
  end
  else if FViewer.ScrollBarsClass = TCWSHelpFluentScrollBars then
    FViewer.ScrollBarsClass := nil;
  FViewer.BorderStyle := FSavedBorder;
  FViewer.StyleSheet.Assign(FSavedSheet);
  FViewer.FollowVclStyle := FSavedFollow;
end;

procedure TCWSHelpFluentSkin.RestoreManager;
var
  LOurs: TCWSHelpFormEvent;
  LSkin: TCWSHelpFluentSkin;
begin
  LOurs := ManagerApplyStyle;
  if TMethod(FManager.OnApplyStyle) = TMethod(LOurs) then
    FManager.OnApplyStyle := FPreviousApplyStyle;
  if FManager.FormClass = TCWSHelpFluentForm then
    FManager.FormClass := TCWSHelpForm;
  // a window of a class of the application stays
  if TCWSHelpForm.HasInstance then
  begin
    LSkin := Find(TCWSHelpForm.Instance.Container);
    if (LSkin <> nil) and (LSkin.FSource = Self) then
      LSkin.Free;
  end;
end;

procedure TCWSHelpFluentSkin.Notification(AComponent: TComponent; AOperation: TOperation);
begin
  inherited;
  if (AOperation = opRemove) and (AComponent = FSource) then
  begin
    FSource := nil;
    // its event handler belongs to the source
    FOnThemeApplied := nil;
  end;
end;

procedure TCWSHelpFluentSkin.SetOnThemeApplied(const AValue: TNotifyEvent);
begin
  FOnThemeApplied := AValue;
  if not Assigned(AValue) then
    Exit;
  if FManager <> nil then
    ApplyToOpenHelpForm
  else
    ApplyTheme;
end;

{ ---- theme changes ---- }

class procedure TCWSHelpFluentSkin.Refresh;
begin
  TCWSHelpFluentTheme.Instance.Refresh;
end;

class function TCWSHelpFluentSkin.GetColorSource: TCWSHelpFluentColorSource;
begin
  Result := TCWSHelpFluentTheme.ColorSource;
end;

class procedure TCWSHelpFluentSkin.SetColorSource(AValue: TCWSHelpFluentColorSource);
begin
  TCWSHelpFluentTheme.ColorSource := AValue;
end;

procedure TCWSHelpFluentSkin.ThemeChanged(Sender: TObject);
begin
  ApplyTheme;
end;

procedure TCWSHelpFluentSkin.ApplyTheme;
begin
  if not FReady or (csDestroying in ComponentState) or (csDestroying in Owner.ComponentState) then
    Exit;
  FPalette := TCWSHelpFluentTheme.Instance.Palette;
  FViewer.StyleSheet.BeginUpdate; // one new layout at the end
  try
    FViewer.FollowVclStyle := False; // the manager sets it before each show
    ApplyToStyleSheet(FViewer.StyleSheet, FPalette);
    if FContainer <> nil then
      FContainer.ChromePalette := ChromePaletteOf(FPalette);
    if Assigned(FOnThemeApplied) then
      FOnThemeApplied(Self);
  finally
    FViewer.StyleSheet.EndUpdate;
  end;
end;

{ ---- F1 window ---- }

procedure TCWSHelpFluentSkin.ManagerApplyStyle(Sender: TObject; AForm: TCWSHelpForm);
var
  LSkin: TCWSHelpFluentSkin;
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

procedure TCWSHelpFluentSkin.HelpFormThemeApplied(Sender: TObject);
begin
  if Assigned(FOnThemeApplied) then
    FOnThemeApplied(Sender);
end;

procedure TCWSHelpFluentSkin.ApplyToOpenHelpForm;
var
  LForm: TCWSHelpForm;
begin
  if not TCWSHelpForm.HasInstance or (FManager.Project = nil) then
    Exit;
  LForm := TCWSHelpForm.Instance;
  if LForm.Container.Project = FManager.Project then
    ManagerApplyStyle(FManager, LForm);
end;

{ ---- mapping of the colours ---- }

class function TCWSHelpFluentSkin.ChromePaletteOf(
  const APalette: TCWSHelpFluentPalette): TCWSHelpChromePalette;
begin
  Result.Panel := APalette.Panel;
  Result.InputBack := APalette.Input;
  Result.Text := APalette.Text;
  Result.TextDim := APalette.TextDim;
  Result.Border := APalette.Divider;
  Result.Hover := APalette.SubtleHover;
  Result.Pressed := APalette.SubtlePressed;
  Result.Selected := APalette.SubtleHover;
  Result.Accent := APalette.AccentText;
end;

class procedure TCWSHelpFluentSkin.ApplyToStyleSheet(ASheet: TCWSHelpStyleSheet;
  const APalette: TCWSHelpFluentPalette);
const
  // type ramp and spacing of WinUI 3 (logical pixels), the same as in the FMX skin
  HeadingSizes: array[1..6] of Single = (28, 20, 18, 14, 14, 12);
  HeadingTop: array[1..6] of Single = (24, 24, 16, 16, 12, 12);
  BodySize = 14;
  // Segoe UI Variable is 1.33 high by itself, the ramp wants 20 px for 14 px text
  BodyLineHeight = 1.08;
var
  LLevel: Integer;
  LStyle: TCWSHelpElementStyle;

  function Tint(AColor: TColor; AOpacity: Single): TAlphaColor;
  begin
    Result := CWSHelpColorToAlpha(CWSHelpBlend(AColor, APalette.Surface, AOpacity));
  end;

  procedure SetCallout(AKind: TCWSHelpCalloutKind; AColor, ABackground: TColor);
  begin
    ASheet.CalloutStyle(AKind).BorderColor := CWSHelpColorToAlpha(AColor);
    ASheet.CalloutStyle(AKind).BackColor := CWSHelpColorToAlpha(ABackground);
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
    LStyle.FontFamily := CWSHelpFluentFontFamily(BodySize);
    LStyle.FontSize := BodySize * PxToPt;
    LStyle.LineHeight := BodyLineHeight;
    LStyle.Color := CWSHelpColorToAlpha(APalette.Text);
    LStyle.BackColor := CWSHelpColorToAlpha(APalette.Surface);
    // right and bottom: wider than an expanded scroll bar (13 px)
    LStyle.Padding.SetAll(24, 16, 24, 24);
    ASheet.Paragraph.Margin.SetAll(0, 0, 0, 12);

    for LLevel := 1 to 6 do
    begin
      LStyle := ASheet.HeadingStyle(LLevel);
      LStyle.FontFamily := CWSHelpFluentFontFamily(HeadingSizes[LLevel]);
      LStyle.FontSize := HeadingSizes[LLevel] * PxToPt;
      LStyle.LineHeight := 1;
      LStyle.Margin.SetAll(0, HeadingTop[LLevel], 0, 8);
      LStyle.BorderWidth := 0;
      LStyle.Padding.SetAll(0, 0, 0, 0);
    end;
    ASheet.H5.Color := CWSHelpColorToAlpha(APalette.TextDim);
    ASheet.H6.Color := CWSHelpColorToAlpha(APalette.TextDim);

    ASheet.Link.Color := CWSHelpColorToAlpha(APalette.AccentText);
    ASheet.LinkHover.Color := CWSHelpColorToAlpha(APalette.AccentTextHover);

    ASheet.InlineCode.BackColor := CWSHelpColorToAlpha(APalette.InlineCode);
    ASheet.InlineCode.CornerRadius := 4;
    ASheet.InlineCode.Padding.SetAll(2, 0, 2, 0); // drawn into the word space, which is narrow here

    LStyle := ASheet.CodeBlock;
    LStyle.FontSize := 13 * PxToPt;
    LStyle.BackColor := CWSHelpColorToAlpha(APalette.CodeBlock);
    LStyle.BorderColor := CWSHelpColorToAlpha(APalette.Divider);
    LStyle.BorderWidth := 1;
    LStyle.CornerRadius := 8;

    ASheet.BlockQuote.Color := CWSHelpColorToAlpha(APalette.TextDim);
    ASheet.BlockQuote.BorderColor := CWSHelpColorToAlpha(APalette.InputEdge);
    ASheet.BlockQuote.BorderWidth := 3;

    // as MessageBar: informational, success, warning, error; Important = accent tint
    SetCallout(hckNote, APalette.Accent, APalette.Neutral);
    SetCallout(hckTip, APalette.Success, APalette.SuccessBack);
    SetCallout(hckImportant, APalette.AccentText,
      CWSHelpBlend(APalette.Accent, APalette.Surface, 0.15));
    SetCallout(hckWarning, APalette.Warning, APalette.WarningBack);
    SetCallout(hckCaution, APalette.Danger, APalette.DangerBack);

    ASheet.Table.BorderColor := CWSHelpColorToAlpha(APalette.Divider);
    ASheet.TableHeader.BackColor := CWSHelpColorToAlpha(APalette.TableHeader);
    ASheet.TableCell.Padding.SetAll(12, 6, 12, 6);
    ASheet.ListMarker.Color := CWSHelpColorToAlpha(APalette.TextDim);
    ASheet.Image.BorderColor := CWSHelpColorToAlpha(APalette.Divider);
    ASheet.ThematicBreak.BorderColor := CWSHelpColorToAlpha(APalette.Divider);
    ASheet.ThematicBreak.BorderWidth := 1;

    // the text keeps its colour on both, so they are tints
    ASheet.Selection.BackColor := Tint(APalette.Accent, IfThen(APalette.IsDark, 0.45, 0.3));
    ASheet.SearchHighlight.BackColor := Tint(APalette.Marker, IfThen(APalette.IsDark, 0.35, 0.5));

    ASheet.CodeComment.Color := CWSHelpColorToAlpha(APalette.TextDim);
  finally
    ASheet.EndUpdate;
  end;
end;

end.
