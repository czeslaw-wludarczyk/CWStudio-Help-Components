unit CWS.Help.Vcl.Fluent.Chrome;

{ Fluent painter of the help container chrome (TCWSHelpContainer.
  ChromePainterClass) and Fluent scroll bars (ScrollBarsClass). Both take the
  colours of TCWSHelpFluentTheme each time they paint. Rounded shapes are drawn
  with GDI+, or by Direct2D in a Direct2D viewer.

    toolbar buttons   subtle buttons with Segoe Fluent Icons glyphs
    edits             TextBox frame (accent line with the focus), query icon
    tabs              SelectorBar items: text over a short accent pill
    rows              TreeViewItem / ListViewItem: rounded, inset, accent pill
    context menu      TCWSPopupMenu of the library, for the edits
    scroll bars       a thin indicator that expands under the pointer }

interface

uses
  System.Classes, System.Types, System.UITypes,
  Winapi.Windows, Winapi.Messages,
  Vcl.Controls, Vcl.Graphics, Vcl.ExtCtrls, Vcl.StdCtrls, Vcl.Menus,
  CWS.Help.Core.Canvas, CWS.Help.Core.Texts, CWS.Help.Vcl.Skin;

type
  TCWSHelpFluentChromePainter = class(TCWSHelpChromePainter)
  private
    procedure DrawGlyph(ACanvas: TCanvas; const ARect: TRect; const AGlyph: string;
      ASize: Single; AColor: TColor);
  public
    function Metrics: TCWSHelpChromeMetrics; override;
    function TabWidth(const AText: string): Integer; override;
    procedure PaintButton(ACanvas: TCanvas; const ARect: TRect; AButton: TCWSHelpChromeButton;
      AStates: TCWSHelpChromeStates); override;
    procedure PaintTab(ACanvas: TCanvas; const ARect: TRect; const AText: string;
      AStates: TCWSHelpChromeStates); override;
    procedure PaintEdit(ACanvas: TCanvas; const ARect: TRect; AEdit: TCWSHelpChromeEdit;
      AStates: TCWSHelpChromeStates); override;
    function EditColor(AStates: TCWSHelpChromeStates): TColor; override;
    procedure PaintRow(ACanvas: TCanvas; const ARect: TRect;
      AStates: TCWSHelpChromeStates); override;
    procedure PaintChevron(ACanvas: TCanvas; const ARect: TRect; AExpanded: Boolean); override;
    function CreateEditMenu(AEdit: TCustomEdit; ATexts: TCWSHelpTexts): TPopupMenu; override;
  end;

  TCWSHelpFluentBarPart = (fbpNone, fbpDecrease, fbpIncrease, fbpPageDecrease, fbpPageIncrease,
    fbpThumb);

  TCWSHelpFluentScrollBars = class(TCWSHelpScrollBars)
  private type
    TFillShape = reference to procedure(const ARect: TRectF; ARadius: Single; AColor: TAlphaColor);
    TBar = record
      Visible: Boolean;
      Position: Single;
      Range: Single;
      Viewport: Single;
      Bounds: TRectF;
      Track: TRectF;   // where the thumb moves
      ThumbStart: Single;
      ThumbLength: Single;
    end;
  private
    FTimer: TTimer;
    FExpansion: array[Boolean] of Single; // 0 = thin, 1 = expanded; index: vertical
    FHot: array[Boolean] of Boolean;
    FCollapseDelay: Integer;
    FActivePart: TCWSHelpFluentBarPart;
    FActiveVertical: Boolean;
    FDragOffset: Single;
    FRepeatDelay: Integer;
    FPointer: TPointF;
    function Scale: Single;
    function GetBar(AVertical: Boolean): TBar;
    function PartAt(const ABar: TBar; AVertical: Boolean; const APoint: TPointF): TCWSHelpFluentBarPart;
    procedure PaintBars(const AFill: TFillShape);
    procedure PaintBar(const AFill: TFillShape; AVertical: Boolean);
    procedure SetHot(AVertical, AValue: Boolean);
    procedure SetNothingHot;
    procedure Press(AVertical: Boolean; const APoint: TPointF);
    procedure DoStep;
    procedure Release;
    procedure DragTo(const APoint: TPointF);
    procedure TimerTick(Sender: TObject);
    procedure InvalidateBar(AVertical: Boolean);
  public
    constructor CreateFor(AControl: TWinControl; const AHost: ICWSHelpScrollHost); override;
    destructor Destroy; override;
    procedure ScrollChanged; override;
    procedure Paint(const ACanvas: ICWSHelpCanvas); override;
    procedure Paint(ADC: HDC); override;
    function HandleMessage(var AMessage: TMessage): Boolean; override;
  end;

/// <summary>Text font of the Windows version, with the optical size for ASize (logical
/// pixels): Segoe UI Variable on Windows 11, else Segoe UI.</summary>
function CWSHelpFluentFontFamily(ASize: Single): string;

implementation

uses
  System.SysUtils, System.Math,
  Winapi.GDIPAPI, Winapi.GDIPOBJ,
  CWSPopupMenu,
  CWS.Help.Vcl.Canvas, CWS.Help.Vcl.EditMenu, CWS.Help.Vcl.Fluent.Theme;

const
  BodySize = 14;
  CaptionSize = 12;
  SubtitleSize = 20;
  ControlRadius = 4;
  // back, forward, home, previous / next topic, previous / next match
  ButtonGlyphs: array[TCWSHelpChromeButton] of string = (#$E72B, #$E72A, #$E80F, #$E74A, #$E74B,
    #$E70E, #$E70D);
  ButtonGlyphSizes: array[TCWSHelpChromeButton] of Single = (16, 16, 16, 16, 16, 12, 12);
  SearchGlyph = #$E721;
  SearchGlyphSize = 12;
  SearchGlyphWidth = 30;
  ChevronSize = 8;
  TabPadding = 12;
  PillLength = 16;
  PillThickness = 3;
  RowInsetX = 4;
  RowInsetY = 2;
  MenuItemHeight = 32;

  // scroll bars
  BarSize = 12;
  BarMargin = 1;
  BarCorner = 14;         // free corner when both bars are shown
  ArrowSize = 14;
  ThumbMinLength = 30;
  ThumbThin = 2;
  ThumbThick = 6;
  ThumbInset = 3;         // from the outer edge of the bar
  FrameTime = 15;
  ExpandTime = 120;
  CollapseWait = 500;
  RepeatWait = 400;
  RepeatTime = 60;
  LineStep = 48;

function IsWindows11: Boolean;
begin
  Result := TOSVersion.Check(10, 0) and (TOSVersion.Build >= 22000);
end;

function CWSHelpFluentFontFamily(ASize: Single): string;
begin
  if not IsWindows11 then
    Exit('Segoe UI');
  if ASize < BodySize then
    Result := 'Segoe UI Variable Small'
  else if ASize >= SubtitleSize then
    Result := 'Segoe UI Variable Display'
  else
    Result := 'Segoe UI Variable Text';
end;

function SymbolFontFamily: string;
begin
  if IsWindows11 then
    Result := 'Segoe Fluent Icons'
  else
    Result := 'Segoe MDL2 Assets';
end;

/// <summary>Anti-aliased rounded rectangle.</summary>
procedure FillRound(ADC: HDC; const ARect: TRectF; ARadius: Single; AColor: TAlphaColor);
var
  LGraphics: TGPGraphics;
  LBrush: TGPSolidBrush;
  LPath: TGPGraphicsPath;
  LSize: Single;
begin
  if (ARect.Width <= 0) or (ARect.Height <= 0) then
    Exit;
  LGraphics := TGPGraphics.Create(ADC);
  LBrush := TGPSolidBrush.Create(AColor);
  LPath := TGPGraphicsPath.Create;
  try
    LGraphics.SetSmoothingMode(SmoothingModeAntiAlias);
    LGraphics.SetPixelOffsetMode(PixelOffsetModeHalf);
    LSize := Min(2 * ARadius, Min(ARect.Width, ARect.Height));
    if LSize < 0.5 then
      LGraphics.FillRectangle(LBrush, ARect.Left, ARect.Top, ARect.Width, ARect.Height)
    else
    begin
      LPath.AddArc(ARect.Left, ARect.Top, LSize, LSize, 180, 90);
      LPath.AddArc(ARect.Right - LSize, ARect.Top, LSize, LSize, 270, 90);
      LPath.AddArc(ARect.Right - LSize, ARect.Bottom - LSize, LSize, LSize, 0, 90);
      LPath.AddArc(ARect.Left, ARect.Bottom - LSize, LSize, LSize, 90, 90);
      LPath.CloseFigure;
      LGraphics.FillPath(LBrush, LPath);
    end;
  finally
    LPath.Free;
    LBrush.Free;
    LGraphics.Free;
  end;
end;

function Opaque(AColor: TColor; AOpacity: Single = 1): TAlphaColor;
begin
  Result := CWSHelpColorToAlpha(AColor);
  TAlphaColorRec(Result).A := Round(255 * AOpacity);
end;

{ TCWSHelpFluentChromePainter }

function TCWSHelpFluentChromePainter.Metrics: TCWSHelpChromeMetrics;
begin
  Result.FontFamily := CWSHelpFluentFontFamily(BodySize);
  Result.FontSize := BodySize;
  Result.SmallFontFamily := CWSHelpFluentFontFamily(CaptionSize);
  Result.SmallFontSize := CaptionSize;
  Result.ButtonWidth := 36;
  Result.ControlHeight := 32;
  Result.ToolbarPadding := 8;
  Result.TabBarHeight := 40;
  Result.TreeRowHeight := 32;
  Result.TreeMargin := 12;
  Result.TreeIndent := 20;
  Result.ResultHeight := 92;
  Result.EditPaddingLeft := 10;
  Result.EditPaddingRight := SearchGlyphWidth;
end;

function TCWSHelpFluentChromePainter.TabWidth(const AText: string): Integer;
var
  LCanvas: TCanvas;
begin
  LCanvas := TCanvas.Create;
  try
    LCanvas.Handle := GetDC(0);
    try
      LCanvas.Font.Name := CWSHelpFluentFontFamily(BodySize);
      LCanvas.Font.Height := -Px(BodySize);
      Result := LCanvas.TextWidth(AText) + 2 * Px(TabPadding);
    finally
      ReleaseDC(0, LCanvas.Handle);
      LCanvas.Handle := 0;
    end;
  finally
    LCanvas.Free;
  end;
end;

procedure TCWSHelpFluentChromePainter.DrawGlyph(ACanvas: TCanvas; const ARect: TRect;
  const AGlyph: string; ASize: Single; AColor: TColor);
var
  LGraphics: TGPGraphics;
  LBrush: TGPSolidBrush;
  LFont: TGPFont;
  LFormat: TGPStringFormat;
  LRect: TGPRectF;
begin
  // GDI makes the thin strokes of the icons coloured (ClearType) or too pale
  LGraphics := TGPGraphics.Create(ACanvas.Handle);
  LBrush := TGPSolidBrush.Create(Opaque(AColor));
  LFont := TGPFont.Create(SymbolFontFamily, Px(ASize), FontStyleRegular, UnitPixel);
  LFormat := TGPStringFormat.Create(StringFormatFlagsNoClip or StringFormatFlagsNoWrap);
  try
    LFormat.SetAlignment(StringAlignmentCenter);
    LFormat.SetLineAlignment(StringAlignmentCenter);
    LGraphics.SetTextRenderingHint(TextRenderingHintAntiAliasGridFit);
    LRect := MakeRect(ARect.Left + 0.0, ARect.Top, ARect.Width, ARect.Height);
    LGraphics.DrawString(AGlyph, Length(AGlyph), LFont, LRect, LFormat, LBrush);
  finally
    LFormat.Free;
    LFont.Free;
    LBrush.Free;
    LGraphics.Free;
  end;
end;
procedure TCWSHelpFluentChromePainter.PaintButton(ACanvas: TCanvas; const ARect: TRect;
  AButton: TCWSHelpChromeButton; AStates: TCWSHelpChromeStates);
var
  LPalette: TCWSHelpFluentPalette;
  LColor: TColor;
begin
  LPalette := TCWSHelpFluentTheme.Instance.Palette;
  LColor := LPalette.Text;
  if hcsDisabled in AStates then
    LColor := LPalette.TextDisabled
  else if hcsPressed in AStates then
  begin
    LColor := LPalette.TextDim;
    FillRound(ACanvas.Handle, TRectF.Create(ARect), Px(ControlRadius), Opaque(LPalette.SubtlePressed));
  end
  else if hcsHot in AStates then
    FillRound(ACanvas.Handle, TRectF.Create(ARect), Px(ControlRadius), Opaque(LPalette.SubtleHover));
  DrawGlyph(ACanvas, ARect, ButtonGlyphs[AButton], ButtonGlyphSizes[AButton], LColor);
end;

procedure TCWSHelpFluentChromePainter.PaintTab(ACanvas: TCanvas; const ARect: TRect;
  const AText: string; AStates: TCWSHelpChromeStates);
var
  LPalette: TCWSHelpFluentPalette;
  LColor: TColor;
  LRect: TRect;
  LLeft: Integer;
begin
  LPalette := TCWSHelpFluentTheme.Instance.Palette;
  LColor := LPalette.Text;
  if hcsDisabled in AStates then
    LColor := LPalette.TextDisabled
  else if AStates * [hcsPressed, hcsHot] <> [] then
    LColor := LPalette.TextDim;
  if hcsFocused in AStates then
  begin
    LRect := ARect;
    LRect.Inflate(-Px(4), -Px(4));
    FillRound(ACanvas.Handle, TRectF.Create(LRect), Px(ControlRadius), Opaque(LPalette.Text));
    LRect.Inflate(-Px(2), -Px(2));
    FillRound(ACanvas.Handle, TRectF.Create(LRect), Px(ControlRadius - 2), Opaque(LPalette.Panel));
  end;
  ACanvas.Font.Name := CWSHelpFluentFontFamily(BodySize);
  ACanvas.Font.Height := -Px(BodySize);
  ACanvas.Font.Style := [];
  ACanvas.Font.Color := LColor;
  ACanvas.Brush.Style := bsClear;
  LRect := ARect;
  DrawText(ACanvas.Handle, PChar(AText), Length(AText), LRect,
    DT_SINGLELINE or DT_CENTER or DT_VCENTER or DT_NOPREFIX);
  if hcsSelected in AStates then
  begin
    LLeft := (ARect.Left + ARect.Right - Px(PillLength)) div 2;
    FillRound(ACanvas.Handle, RectF(LLeft, ARect.Bottom - Px(6), LLeft + Px(PillLength),
      ARect.Bottom - Px(6) + Px(PillThickness)), Px(PillThickness) / 2, Opaque(LPalette.Accent));
  end;
end;

function TCWSHelpFluentChromePainter.EditColor(AStates: TCWSHelpChromeStates): TColor;
var
  LPalette: TCWSHelpFluentPalette;
begin
  LPalette := TCWSHelpFluentTheme.Instance.Palette;
  if hcsDisabled in AStates then
    Result := LPalette.Panel
  else if hcsFocused in AStates then
    Result := LPalette.InputFocused
  else if hcsHot in AStates then
    Result := LPalette.InputHover
  else
    Result := LPalette.Input;
end;

procedure TCWSHelpFluentChromePainter.PaintEdit(ACanvas: TCanvas; const ARect: TRect;
  AEdit: TCWSHelpChromeEdit; AStates: TCWSHelpChromeStates);
var
  LPalette: TCWSHelpFluentPalette;
  LRect: TRectF;
  LEdge: TColor;
  LEdgeWidth, LBorder, LSaved: Integer;
begin
  LPalette := TCWSHelpFluentTheme.Instance.Palette;
  LBorder := Max(1, Px(1));
  LEdge := LPalette.InputEdge;
  LEdgeWidth := LBorder;
  if hcsDisabled in AStates then
    LEdge := LPalette.InputStroke
  else if hcsFocused in AStates then
  begin
    LEdge := LPalette.AccentEdge;
    LEdgeWidth := Max(2, Px(2));
  end;
  LRect := TRectF.Create(ARect);
  FillRound(ACanvas.Handle, LRect, Px(ControlRadius), Opaque(LPalette.InputStroke));
  // the bottom line follows the round corners: the same shape in its colour, clipped
  LSaved := SaveDC(ACanvas.Handle);
  IntersectClipRect(ACanvas.Handle, ARect.Left, ARect.Bottom - LEdgeWidth, ARect.Right, ARect.Bottom);
  FillRound(ACanvas.Handle, LRect, Px(ControlRadius), Opaque(LEdge));
  RestoreDC(ACanvas.Handle, LSaved);
  LRect := RectF(ARect.Left + LBorder, ARect.Top + LBorder, ARect.Right - LBorder,
    ARect.Bottom - LEdgeWidth);
  FillRound(ACanvas.Handle, LRect, Px(ControlRadius) - LBorder, Opaque(EditColor(AStates)));
  if hcsDisabled in AStates then
    LEdge := LPalette.TextDisabled
  else
    LEdge := LPalette.TextDim;
  DrawGlyph(ACanvas, Rect(ARect.Right - Px(SearchGlyphWidth), ARect.Top, ARect.Right, ARect.Bottom),
    SearchGlyph, SearchGlyphSize, LEdge);
end;

procedure TCWSHelpFluentChromePainter.PaintRow(ACanvas: TCanvas; const ARect: TRect;
  AStates: TCWSHelpChromeStates);
var
  LPalette: TCWSHelpFluentPalette;
  LRect: TRect;
  LColor: TColor;
  LTop: Integer;
begin
  if AStates * [hcsHot, hcsSelected] = [] then
    Exit;
  LPalette := TCWSHelpFluentTheme.Instance.Palette;
  LRect := ARect;
  LRect.Inflate(-Px(RowInsetX), -Px(RowInsetY));
  LColor := LPalette.SubtleHover;
  if AStates * [hcsHot, hcsSelected] = [hcsHot, hcsSelected] then
    LColor := LPalette.SubtleSelectedHover;
  FillRound(ACanvas.Handle, TRectF.Create(LRect), Px(ControlRadius), Opaque(LColor));
  if hcsSelected in AStates then
  begin
    LTop := (LRect.Top + LRect.Bottom - Px(PillLength)) div 2;
    FillRound(ACanvas.Handle, RectF(LRect.Left, LTop, LRect.Left + Px(PillThickness),
      LTop + Px(PillLength)), Px(PillThickness) / 2, Opaque(LPalette.Accent));
  end;
end;

procedure TCWSHelpFluentChromePainter.PaintChevron(ACanvas: TCanvas; const ARect: TRect;
  AExpanded: Boolean);
var
  LGraphics: TGPGraphics;
  LPen: TGPPen;
  LPoints: array[0..2] of TGPPointF;
  LX, LY, LLong, LShort: Single;
begin
  // drawn as lines: the glyph is nearly invisible at this size
  LX := (ARect.Left + ARect.Right) / 2;
  LY := (ARect.Top + ARect.Bottom) / 2;
  LLong := ChevronSize / 2 * PPI / 96;
  LShort := LLong / 2;
  if AExpanded then
  begin
    LPoints[0] := MakePoint(LX - LLong, LY - LShort);
    LPoints[1] := MakePoint(LX, LY + LShort);
    LPoints[2] := MakePoint(LX + LLong, LY - LShort);
  end
  else
  begin
    LPoints[0] := MakePoint(LX - LShort, LY - LLong);
    LPoints[1] := MakePoint(LX + LShort, LY);
    LPoints[2] := MakePoint(LX - LShort, LY + LLong);
  end;
  LGraphics := TGPGraphics.Create(ACanvas.Handle);
  LPen := TGPPen.Create(Opaque(TCWSHelpFluentTheme.Instance.Palette.TextDim), 1.2 * PPI / 96);
  try
    LGraphics.SetSmoothingMode(SmoothingModeAntiAlias);
    LPen.SetLineJoin(LineJoinRound);
    LPen.SetStartCap(LineCapRound);
    LPen.SetEndCap(LineCapRound);
    LGraphics.DrawLines(LPen, PGPPointF(@LPoints), Length(LPoints));
  finally
    LPen.Free;
    LGraphics.Free;
  end;
end;

function TCWSHelpFluentChromePainter.CreateEditMenu(AEdit: TCustomEdit;
  ATexts: TCWSHelpTexts): TPopupMenu;
var
  LMenu: TCWSPopupMenu;
  LPalette: TCWSHelpFluentPalette;
begin
  LPalette := TCWSHelpFluentTheme.Instance.Palette;
  LMenu := TCWSPopupMenu.Create(AEdit);
  LMenu.Font.Name := CWSHelpFluentFontFamily(BodySize);
  LMenu.Font.Height := BodySize; // positive: the menu scales it for its monitor
  LMenu.ItemHeight := MenuItemHeight;
  LMenu.BackgroundColor := LPalette.Surface;
  LMenu.BorderColor := LPalette.Divider;
  LMenu.SeparatorColor := LPalette.Divider;
  LMenu.TextColor := LPalette.Text;
  LMenu.HighlightColor := LPalette.SubtleHover;
  LMenu.HighlightTextColor := LPalette.Text;
  LMenu.ShortCutColor := LPalette.TextDim;
  LMenu.DisabledTextColor := LPalette.TextDisabled;
  TCWSHelpChromeEditMenu.AddCommands(LMenu, AEdit, ATexts);
  Result := LMenu;
end;

{ TCWSHelpFluentScrollBars }

constructor TCWSHelpFluentScrollBars.CreateFor(AControl: TWinControl;
  const AHost: ICWSHelpScrollHost);
begin
  inherited;
  FTimer := TTimer.Create(nil);
  FTimer.Enabled := False;
  FTimer.Interval := FrameTime;
  FTimer.OnTimer := TimerTick;
end;

destructor TCWSHelpFluentScrollBars.Destroy;
begin
  FTimer.Free;
  inherited;
end;

function TCWSHelpFluentScrollBars.Scale: Single;
begin
  Result := Control.CurrentPPI / 96;
end;

function TCWSHelpFluentScrollBars.GetBar(AVertical: Boolean): TBar;
var
  LPosition, LOtherRange, LViewport, LScale, LCorner, LTrack: Single;
begin
  Result := Default(TBar);
  Host.GetScrollInfo(AVertical, Result.Position, Result.Range, Result.Viewport);
  Result.Visible := Result.Range >= 1;
  if not Result.Visible then
    Exit;
  Host.GetScrollInfo(not AVertical, LPosition, LOtherRange, LViewport);
  LScale := Scale;
  LCorner := IfThen(LOtherRange >= 1, BarCorner, BarMargin) * LScale;
  if AVertical then
  begin
    Result.Bounds := RectF(Control.ClientWidth - (BarSize + BarMargin) * LScale, BarMargin * LScale,
      Control.ClientWidth - BarMargin * LScale, Control.ClientHeight - LCorner);
    Result.Track := RectF(Result.Bounds.Left, Result.Bounds.Top + ArrowSize * LScale,
      Result.Bounds.Right, Result.Bounds.Bottom - ArrowSize * LScale);
    LTrack := Result.Track.Height;
  end
  else
  begin
    Result.Bounds := RectF(BarMargin * LScale, Control.ClientHeight - (BarSize + BarMargin) * LScale,
      Control.ClientWidth - LCorner, Control.ClientHeight - BarMargin * LScale);
    Result.Track := RectF(Result.Bounds.Left + ArrowSize * LScale, Result.Bounds.Top,
      Result.Bounds.Right - ArrowSize * LScale, Result.Bounds.Bottom);
    LTrack := Result.Track.Width;
  end;
  Result.ThumbLength := Max(ThumbMinLength * LScale,
    LTrack * Result.Viewport / (Result.Viewport + Result.Range));
  Result.Visible := LTrack > Result.ThumbLength;
  if not Result.Visible then
    Exit;
  Result.ThumbStart := (LTrack - Result.ThumbLength) * EnsureRange(Result.Position / Result.Range, 0, 1);
end;

function TCWSHelpFluentScrollBars.PartAt(const ABar: TBar; AVertical: Boolean;
  const APoint: TPointF): TCWSHelpFluentBarPart;
var
  LAlong, LTrack: Single;
  LBounds: TRectF;
begin
  Result := fbpNone;
  if not ABar.Visible then
    Exit;
  // up to the edge of the window: easy to hit there
  LBounds := ABar.Bounds;
  LBounds.Inflate(BarMargin * Scale, BarMargin * Scale);
  if not LBounds.Contains(APoint) then
    Exit;
  if AVertical then
  begin
    LAlong := APoint.Y - ABar.Track.Top;
    LTrack := ABar.Track.Height;
  end
  else
  begin
    LAlong := APoint.X - ABar.Track.Left;
    LTrack := ABar.Track.Width;
  end;
  if LAlong < 0 then
    Result := fbpDecrease
  else if LAlong > LTrack then
    Result := fbpIncrease
  else if LAlong < ABar.ThumbStart then
    Result := fbpPageDecrease
  else if LAlong > ABar.ThumbStart + ABar.ThumbLength then
    Result := fbpPageIncrease
  else
    Result := fbpThumb;
end;

procedure TCWSHelpFluentScrollBars.PaintBar(const AFill: TFillShape; AVertical: Boolean);
var
  LBar: TBar;
  LPalette: TCWSHelpFluentPalette;
  LScale, LAmount, LWidth, LEdge, LOpacity: Single;
  LThumb: TRectF;
  LColor: TAlphaColor;

  // a small triangle, one pixel row after the other
  procedure Arrow(ATowardsStart: Boolean);
  var
    LRows, LRow: Integer;
    LCenter, LTip, LHalf, LAt: Single;
  begin
    LRows := Round(4 * LScale);
    if AVertical then
      LCenter := (LBar.Bounds.Left + LBar.Bounds.Right) / 2
    else
      LCenter := (LBar.Bounds.Top + LBar.Bounds.Bottom) / 2;
    if ATowardsStart then
      LTip := IfThen(AVertical, LBar.Bounds.Top, LBar.Bounds.Left) + Round(5 * LScale)
    else
      LTip := IfThen(AVertical, LBar.Bounds.Bottom, LBar.Bounds.Right) - Round(5 * LScale);
    for LRow := 0 to LRows - 1 do
    begin
      LHalf := LRow + 0.5;
      LAt := IfThen(ATowardsStart, LTip + LRow, LTip - LRow - 1);
      if AVertical then
        AFill(RectF(LCenter - LHalf, LAt, LCenter + LHalf, LAt + 1), 0, LColor)
      else
        AFill(RectF(LAt, LCenter - LHalf, LAt + 1, LCenter + LHalf), 0, LColor);
    end;
  end;

begin
  LBar := GetBar(AVertical);
  if not LBar.Visible then
    Exit;
  LPalette := TCWSHelpFluentTheme.Instance.Palette;
  LScale := Scale;
  LAmount := FExpansion[AVertical];
  LOpacity := IfThen(LPalette.IsDark, 0.55, 0.5);
  if LAmount > 0 then
  begin
    AFill(LBar.Bounds, BarSize / 2 * LScale, Opaque(LPalette.ScrollTrack, 0.95 * LAmount));
    LColor := Opaque(LPalette.ScrollThumb, LOpacity * LAmount);
    Arrow(True);
    Arrow(False);
  end;
  LWidth := Max(1, Round((ThumbThin + (ThumbThick - ThumbThin) * LAmount) * LScale));
  if AVertical then
  begin
    LEdge := Round(LBar.Bounds.Right - ThumbInset * LScale);
    LThumb := RectF(LEdge - LWidth, LBar.Track.Top + LBar.ThumbStart, LEdge,
      LBar.Track.Top + LBar.ThumbStart + LBar.ThumbLength);
  end
  else
  begin
    LEdge := Round(LBar.Bounds.Bottom - ThumbInset * LScale);
    LThumb := RectF(LBar.Track.Left + LBar.ThumbStart, LEdge - LWidth,
      LBar.Track.Left + LBar.ThumbStart + LBar.ThumbLength, LEdge);
  end;
  if (FActivePart = fbpThumb) and (FActiveVertical = AVertical) then
    LOpacity := LOpacity + 0.15;
  AFill(LThumb, LWidth / 2, Opaque(LPalette.ScrollThumb, LOpacity));
end;

procedure TCWSHelpFluentScrollBars.PaintBars(const AFill: TFillShape);
begin
  PaintBar(AFill, False);
  PaintBar(AFill, True);
end;

procedure TCWSHelpFluentScrollBars.Paint(const ACanvas: ICWSHelpCanvas);
var
  LFactor: Single;
begin
  LFactor := 1 / ACanvas.Scale; // the canvas is zoomed with the text
  PaintBars(
    procedure(const ARect: TRectF; ARadius: Single; AColor: TAlphaColor)
    var
      LRect: TRectF;
    begin
      LRect := RectF(ARect.Left * LFactor, ARect.Top * LFactor, ARect.Right * LFactor,
        ARect.Bottom * LFactor);
      if ARadius > 0 then
        ACanvas.FillRoundRect(LRect, ARadius * LFactor, AColor)
      else
        ACanvas.FillRect(LRect, AColor);
    end);
end;

procedure TCWSHelpFluentScrollBars.Paint(ADC: HDC);
begin
  PaintBars(
    procedure(const ARect: TRectF; ARadius: Single; AColor: TAlphaColor)
    begin
      FillRound(ADC, ARect, ARadius, AColor);
    end);
end;

procedure TCWSHelpFluentScrollBars.InvalidateBar(AVertical: Boolean);
var
  LRect: TRect;
  LSize: Integer;
begin
  if not Control.HandleAllocated then
    Exit;
  LRect := Control.ClientRect;
  LSize := Ceil((BarSize + 2 * BarMargin) * Scale);
  if AVertical then
    LRect.Left := LRect.Right - LSize
  else
    LRect.Top := LRect.Bottom - LSize;
  InvalidateRect(Control.Handle, @LRect, False);
end;

procedure TCWSHelpFluentScrollBars.ScrollChanged;
begin
  InvalidateBar(True);
  InvalidateBar(False);
end;

procedure TCWSHelpFluentScrollBars.SetHot(AVertical, AValue: Boolean);
begin
  if FHot[AVertical] = AValue then
    Exit;
  FHot[AVertical] := AValue;
  FCollapseDelay := CollapseWait;
  FTimer.Enabled := True;
end;

procedure TCWSHelpFluentScrollBars.SetNothingHot;
begin
  SetHot(True, False);
  SetHot(False, False);
end;

procedure TCWSHelpFluentScrollBars.DoStep;
var
  LBar: TBar;
  LDelta: Single;
begin
  LBar := GetBar(FActiveVertical);
  if not LBar.Visible then
    Exit;
  LDelta := 0;
  case FActivePart of
    fbpDecrease: LDelta := -LineStep * Scale;
    fbpIncrease: LDelta := LineStep * Scale;
    fbpPageDecrease, fbpPageIncrease:
      // a held page click stops at the pointer
      if PartAt(LBar, FActiveVertical, FPointer) = FActivePart then
      begin
        LDelta := LBar.Viewport * 0.9;
        if FActivePart = fbpPageDecrease then
          LDelta := -LDelta;
      end;
  end;
  if LDelta <> 0 then
    Host.SetScrollPosition(FActiveVertical, EnsureRange(LBar.Position + LDelta, 0, LBar.Range));
end;

procedure TCWSHelpFluentScrollBars.Press(AVertical: Boolean; const APoint: TPointF);
var
  LBar: TBar;
begin
  LBar := GetBar(AVertical);
  FActiveVertical := AVertical;
  FActivePart := PartAt(LBar, AVertical, APoint);
  FPointer := APoint;
  FDragOffset := IfThen(AVertical, APoint.Y - LBar.Track.Top, APoint.X - LBar.Track.Left) -
    LBar.ThumbStart;
  SetCapture(Control.Handle);
  if FActivePart <> fbpThumb then
  begin
    FRepeatDelay := RepeatWait;
    FTimer.Enabled := True;
    DoStep;
  end;
  InvalidateBar(AVertical);
end;

procedure TCWSHelpFluentScrollBars.Release;
begin
  if FActivePart = fbpNone then
    Exit;
  FActivePart := fbpNone;
  FTimer.Enabled := True;
  if Control.HandleAllocated and (GetCapture = Control.Handle) then
    ReleaseCapture;
  InvalidateBar(FActiveVertical);
end;

procedure TCWSHelpFluentScrollBars.DragTo(const APoint: TPointF);
var
  LBar: TBar;
  LAlong, LTrack: Single;
begin
  FPointer := APoint;
  if FActivePart <> fbpThumb then
    Exit;
  LBar := GetBar(FActiveVertical);
  if not LBar.Visible then
    Exit;
  if FActiveVertical then
  begin
    LAlong := APoint.Y - LBar.Track.Top;
    LTrack := LBar.Track.Height;
  end
  else
  begin
    LAlong := APoint.X - LBar.Track.Left;
    LTrack := LBar.Track.Width;
  end;
  Host.SetScrollPosition(FActiveVertical,
    EnsureRange((LAlong - FDragOffset) / (LTrack - LBar.ThumbLength), 0, 1) * LBar.Range);
end;

procedure TCWSHelpFluentScrollBars.TimerTick(Sender: TObject);
var
  LVertical, LBusy, LExpand: Boolean;
  LTarget, LOld: Single;
begin
  LBusy := False;
  if not (FActivePart in [fbpNone, fbpThumb]) then
  begin
    LBusy := True;
    Dec(FRepeatDelay, FrameTime);
    if FRepeatDelay <= 0 then
    begin
      FRepeatDelay := RepeatTime;
      DoStep;
    end;
  end;
  if FCollapseDelay > 0 then
    Dec(FCollapseDelay, FrameTime);
  for LVertical := False to True do
  begin
    LExpand := FHot[LVertical] or ((FActivePart <> fbpNone) and (FActiveVertical = LVertical));
    LTarget := IfThen(LExpand, 1, 0);
    if FExpansion[LVertical] = LTarget then
      Continue;
    LBusy := True;
    if not LExpand and (FCollapseDelay > 0) then
      Continue;
    LOld := FExpansion[LVertical];
    if LExpand then
      FExpansion[LVertical] := Min(1, LOld + FrameTime / ExpandTime)
    else
      FExpansion[LVertical] := Max(0, LOld - FrameTime / ExpandTime);
    InvalidateBar(LVertical);
  end;
  if not LBusy then
    FTimer.Enabled := False;
end;

function TCWSHelpFluentScrollBars.HandleMessage(var AMessage: TMessage): Boolean;
var
  LPoint: TPointF;
  LVertical: Boolean;
  LTrack: TTrackMouseEvent;
begin
  Result := False;
  case AMessage.Msg of
    WM_MOUSEMOVE:
      begin
        LPoint := TPointF.Create(SmallPointToPoint(TWMMouse(AMessage).Pos));
        if FActivePart <> fbpNone then
        begin
          DragTo(LPoint);
          Exit(True);
        end;
        if GetCapture = Control.Handle then
          Exit; // the control selects text
        for LVertical := False to True do
          SetHot(LVertical, PartAt(GetBar(LVertical), LVertical, LPoint) <> fbpNone);
        Result := FHot[True] or FHot[False];
        if Result then
        begin
          LTrack.cbSize := SizeOf(LTrack);
          LTrack.dwFlags := TME_LEAVE;
          LTrack.hwndTrack := Control.Handle;
          LTrack.dwHoverTime := 0;
          TrackMouseEvent(LTrack);
        end;
      end;
    WM_LBUTTONDOWN, WM_LBUTTONDBLCLK:
      begin
        LPoint := TPointF.Create(SmallPointToPoint(TWMMouse(AMessage).Pos));
        for LVertical := False to True do
          if PartAt(GetBar(LVertical), LVertical, LPoint) <> fbpNone then
          begin
            Press(LVertical, LPoint);
            AMessage.Result := 0;
            Exit(True);
          end;
      end;
    WM_LBUTTONUP:
      if FActivePart <> fbpNone then
      begin
        Release;
        AMessage.Result := 0;
        Result := True;
      end;
    WM_CAPTURECHANGED, WM_CANCELMODE:
      Release;
    WM_MOUSELEAVE, CM_MOUSELEAVE:
      SetNothingHot;
    WM_SETCURSOR:
      if (TWMSetCursor(AMessage).HitTest = HTCLIENT) and
        (FHot[True] or FHot[False] or (FActivePart <> fbpNone)) then
      begin
        SetCursor(LoadCursor(0, IDC_ARROW)); // not the I-beam of the text below
        AMessage.Result := 1;
        Result := True;
      end;
  end;
end;

end.
