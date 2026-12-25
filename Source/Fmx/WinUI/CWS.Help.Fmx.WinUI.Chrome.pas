unit CWS.Help.Fmx.WinUI.Chrome;

{ WinUI 3 painter of the help container chrome (TCWSHelpContainer.
  ChromePainterClass), in the colours, sizes and pixel tables of the CWStudio
  FMX Components Library:

    toolbar buttons   subtle buttons with Segoe Fluent Icons glyphs
    edits             TextBox frame with a query icon at the right
    tabs              SelectorBar items: text over a short accent pill
    rows              TreeViewItem / ListViewItem: rounded, inset, accent pill
    context menu      TCWSHelpEditMenu, a MenuFlyout for the edits

  The library controls are not embedded: the parts of the container keep their
  focus, keys and layout, only their painting changes. TCWSHelpWinUISkin
  creates the painter and sets Palette. }

interface

uses
  System.Classes, System.Types, System.UITypes,
  FMX.Types, FMX.Controls, FMX.Graphics, FMX.Menus,
  CWSFMX.WinUI.Theme,
  CWS.Help.Core.Texts, CWS.Help.Fmx.Skin;

type
  TCWSHelpWinUIChromePainter = class(TCWSHelpChromePainter)
  private
    FPalette: TCWSFMXPalette;
    // pixels of the edit frames at 100 % scale (created by the library)
    FFrames: array[TCWSHelpChromeEdit] of TBitmap;
  public
    constructor Create; override;
    destructor Destroy; override;
    function Metrics: TCWSHelpChromeMetrics; override;
    function TabWidth(const AText: string): Single; override;
    procedure PaintButton(ACanvas: TCanvas; const ARect: TRectF; AButton: TCWSHelpChromeButton;
      AStates: TCWSHelpChromeStates; AOpacity: Single); override;
    procedure PaintTab(ACanvas: TCanvas; const ARect: TRectF; const AText: string;
      AStates: TCWSHelpChromeStates; AOpacity: Single); override;
    procedure PaintEdit(ACanvas: TCanvas; const ARect: TRectF; AEdit: TCWSHelpChromeEdit;
      AStates: TCWSHelpChromeStates; AOpacity: Single); override;
    procedure PaintRow(ACanvas: TCanvas; const ARect: TRectF; AStates: TCWSHelpChromeStates;
      AOpacity: Single); override;
    procedure PaintChevron(ACanvas: TCanvas; const ARect: TRectF; AExpanded: Boolean;
      AOpacity: Single); override;
    function CreateEditMenu(AEdit: TControl; ATexts: TCWSHelpTexts): TPopupMenu; override;
    property Palette: TCWSFMXPalette read FPalette write FPalette;
  end;

implementation

uses
  CWSFMX.WinUI.Graphics, CWSFMX.WinUI.TextBox,
  CWS.Help.Fmx.WinUI.EditMenu;

const
  // Back, Forward, Home, Up, Down (previous / next topic of the tree)
  ButtonGlyphs: array[TCWSHelpChromeButton] of string = (#$E72B, #$E72A, #$E80F, #$E74A, #$E74B);
  SearchGlyph = #$E721;
  ChevronRight = #$E76C;
  ChevronDown = #$E70D;
  ButtonGlyphSize = 16;
  SearchGlyphSize = 12;
  SearchGlyphWidth = 30;
  ChevronGlyphSize = 8;
  TabPadding = 12;
  PillLength = 16;
  PillThickness = 3;
  RowInsetX = 4; // TreeViewItemPresenterMargin 4,2
  RowInsetY = 2;

{ TCWSHelpWinUIChromePainter }

constructor TCWSHelpWinUIChromePainter.Create;
begin
  inherited;
  FPalette := FindPalette(nil);
end;

destructor TCWSHelpWinUIChromePainter.Destroy;
var
  LEdit: TCWSHelpChromeEdit;
begin
  for LEdit := Low(LEdit) to High(LEdit) do
    FFrames[LEdit].Free;
  inherited;
end;

function TCWSHelpWinUIChromePainter.Metrics: TCWSHelpChromeMetrics;
begin
  Result.FontFamily := WinUIFontFamilyForSize(WinUITypeBodySize);
  Result.FontSize := WinUITypeBodySize;
  Result.SmallFontFamily := WinUIFontFamilyForSize(WinUITypeCaptionSize);
  Result.SmallFontSize := WinUITypeCaptionSize;
  Result.ButtonWidth := 40;
  Result.ControlHeight := WinUIControlHeight;
  Result.ToolbarPadding := WinUISpacingControls;
  Result.TabBarHeight := 40;
  Result.TreeRowHeight := WinUIControlHeight;
  Result.TreeMargin := 12;
  Result.EditPaddingLeft := WinUITextBoxPaddingLeft;
  Result.EditPaddingRight := SearchGlyphWidth;
  // FMX paints all text in one colour, so the selection is a tint
  Result.EditSelection := WithOpacity(FPalette.Accent.Base, 0.4);
end;

function TCWSHelpWinUIChromePainter.TabWidth(const AText: string): Single;
begin
  Result := MeasureWinUIText(AText, WinUIFontFamilyForSize(WinUITypeBodySize), WinUITypeBodySize,
    TFontWeight.Regular) + 2 * TabPadding;
end;

procedure TCWSHelpWinUIChromePainter.PaintButton(ACanvas: TCanvas; const ARect: TRectF;
  AButton: TCWSHelpChromeButton; AStates: TCWSHelpChromeStates; AOpacity: Single);
var
  LColor: TAlphaColor;
begin
  LColor := FPalette.TextFillPrimary;
  if hcsDisabled in AStates then
    LColor := FPalette.TextFillDisabled
  else if hcsPressed in AStates then
  begin
    LColor := FPalette.TextFillSecondary;
    FillRoundRect(ACanvas, ARect, WinUIControlCornerRadius, FPalette.SubtleFillTertiary, AOpacity);
  end
  else if hcsHot in AStates then
    FillRoundRect(ACanvas, ARect, WinUIControlCornerRadius, FPalette.SubtleFillSecondary, AOpacity);
  DrawWinUIText(ACanvas, ARect, ButtonGlyphs[AButton], WinUISymbolFontFamily, ButtonGlyphSize,
    TFontWeight.Regular, LColor, AOpacity, TTextAlign.Center);
end;

procedure TCWSHelpWinUIChromePainter.PaintTab(ACanvas: TCanvas; const ARect: TRectF;
  const AText: string; AStates: TCWSHelpChromeStates; AOpacity: Single);
var
  LColor: TAlphaColor;
  LPill: TRectF;
begin
  LColor := FPalette.TextFillPrimary;
  if hcsDisabled in AStates then
    LColor := FPalette.TextFillDisabled
  else if hcsPressed in AStates then
    LColor := FPalette.TextFillTertiary
  else if hcsHot in AStates then
    LColor := FPalette.TextFillSecondary;
  DrawWinUIText(ACanvas, ARect, AText, WinUIFontFamilyForSize(WinUITypeBodySize),
    WinUITypeBodySize, TFontWeight.Regular, LColor, AOpacity, TTextAlign.Center);
  if hcsSelected in AStates then
  begin
    LPill := RectF(0, 0, PillLength, PillThickness);
    LPill.Offset(Round((ARect.Left + ARect.Right - PillLength) / 2), ARect.Bottom - 6);
    FillRoundRect(ACanvas, LPill, PillThickness / 2, FPalette.AccentFillDefault, AOpacity);
  end;
end;

procedure TCWSHelpWinUIChromePainter.PaintEdit(ACanvas: TCanvas; const ARect: TRectF;
  AEdit: TCWSHelpChromeEdit; AStates: TCWSHelpChromeStates; AOpacity: Single);
const
  Border = WinUITextBoxBorderWidth;
var
  LFill, LRing, LEdge, LGlyph: TAlphaColor;
  LEdgeWidth: Integer;
  LInner: TRectF;
  LSaved: TCanvasSaveState;
  LPath: TPathData;
begin
  // the states of TCWSFMXCustomTextBox.FrameColors and PaintFrame
  LRing := FPalette.ControlStrokeDefault;
  LEdge := FPalette.ControlStrongStrokeDefault;
  LEdgeWidth := WinUITextBoxBorderWidth;
  LGlyph := FPalette.TextFillSecondary;
  if hcsDisabled in AStates then
  begin
    LFill := FPalette.ControlFillDisabled;
    LEdge := LRing;
    LGlyph := FPalette.TextFillDisabled;
  end
  else if hcsFocused in AStates then
  begin
    LFill := FPalette.ControlFillInputActive;
    LEdge := FPalette.AccentFillDefault;
    LEdgeWidth := WinUITextBoxFocusedBorderWidth;
  end
  else if hcsHot in AStates then
    LFill := FPalette.ControlFillSecondary
  else
    LFill := FPalette.ControlFillDefault;

  if IsPixelAligned(ACanvas, ARect.Size) then
  begin
    if hcsFocused in AStates then
      DrawPixelChrome(ACanvas, FFrames[AEdit], ARect.TopLeft, Round(ARect.Width),
        Round(ARect.Height), LFill, LRing, LEdge, LEdgeWidth, WinUITextBoxCornerOuter,
        WinUITextBoxCornerInnerFocus, WinUITextBoxCornerEdgeFocus, AOpacity)
    else
      DrawPixelChrome(ACanvas, FFrames[AEdit], ARect.TopLeft, Round(ARect.Width),
        Round(ARect.Height), LFill, LRing, LEdge, LEdgeWidth, WinUITextBoxCornerOuter,
        WinUITextBoxCornerInner, WinUITextBoxCornerEdge, AOpacity);
  end
  else
  begin
    LInner := ARect;
    LInner.Inflate(-Border, -Border);
    FillRoundRect(ACanvas, LInner, WinUITextBoxRenderRadius - Border, LFill, AOpacity);
    DrawRoundRectBorder(ACanvas, ARect, TCWSFMXCornerRadii.Uniform(WinUITextBoxRenderRadius),
      RectF(Border, Border, Border, Border), TAlphaColors.Null, LRing, AOpacity);
    LSaved := ACanvas.SaveState;
    LPath := TPathData.Create;
    try
      AddRoundRect(LPath, ARect, TCWSFMXCornerRadii.Uniform(WinUITextBoxRenderRadius));
      ACanvas.IntersectClipRect(RectF(ARect.Left, ARect.Bottom - LEdgeWidth, ARect.Right,
        ARect.Bottom));
      ACanvas.Fill.Kind := TBrushKind.Solid;
      ACanvas.Fill.Color := LEdge;
      ACanvas.FillPath(LPath, AOpacity);
    finally
      LPath.Free;
      ACanvas.RestoreState(LSaved);
    end;
  end;
  DrawWinUIText(ACanvas, RectF(ARect.Right - SearchGlyphWidth, ARect.Top, ARect.Right,
    ARect.Bottom), SearchGlyph, WinUISymbolFontFamily, SearchGlyphSize, TFontWeight.Regular,
    LGlyph, AOpacity, TTextAlign.Center);
end;

procedure TCWSHelpWinUIChromePainter.PaintRow(ACanvas: TCanvas; const ARect: TRectF;
  AStates: TCWSHelpChromeStates; AOpacity: Single);
var
  LRect, LPill: TRectF;
begin
  if AStates * [hcsHot, hcsSelected] = [] then
    Exit;
  LRect := ARect;
  LRect.Inflate(-RowInsetX, -RowInsetY);
  // a hovered selection is lighter, as in TreeViewItem
  if AStates * [hcsHot, hcsSelected] = [hcsHot, hcsSelected] then
    FillRoundRect(ACanvas, LRect, WinUIControlCornerRadius, FPalette.SubtleFillTertiary, AOpacity)
  else
    FillRoundRect(ACanvas, LRect, WinUIControlCornerRadius, FPalette.SubtleFillSecondary, AOpacity);
  if hcsSelected in AStates then
  begin
    LPill := RectF(0, 0, PillThickness, PillLength);
    LPill.Offset(LRect.Left, Round((LRect.Top + LRect.Bottom - PillLength) / 2));
    FillRoundRect(ACanvas, LPill, PillThickness / 2, FPalette.AccentFillDefault, AOpacity);
  end;
end;

procedure TCWSHelpWinUIChromePainter.PaintChevron(ACanvas: TCanvas; const ARect: TRectF;
  AExpanded: Boolean; AOpacity: Single);
var
  LGlyph: string;
begin
  LGlyph := ChevronRight;
  if AExpanded then
    LGlyph := ChevronDown;
  DrawWinUIText(ACanvas, ARect, LGlyph, WinUISymbolFontFamily, ChevronGlyphSize,
    TFontWeight.Regular, FPalette.TextFillPrimary, AOpacity, TTextAlign.Center);
end;

function TCWSHelpWinUIChromePainter.CreateEditMenu(AEdit: TControl;
  ATexts: TCWSHelpTexts): TPopupMenu;
begin
  Result := TCWSHelpEditMenu.Create(AEdit);
  TCWSHelpEditMenu(Result).SetTexts(ATexts);
end;

end.
