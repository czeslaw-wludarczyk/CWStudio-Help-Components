unit CWS.HelpEditor.Tree;

{ Contents tree of the editor. The CWStudio FMX Components Library has no tree
  view, so this control paints one with the row and chevron painter of the WinUI
  help look (CWS.Help.Fmx.WinUI.Chrome) and its scroll bars: the same rows as in
  the contents of the help window. It shows the topics of a project and changes
  nothing itself: a drop goes to the form. }

interface

uses
  System.Classes, System.Types, System.UITypes, System.Generics.Collections,
  FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Graphics,
  CWS.Help.Core.Project, CWS.Help.Fmx.Skin, CWS.Help.Fmx.WinUI, CWS.Help.Fmx.WinUI.Chrome,
  CWS.HelpEditor.Model;

type
  TCWSHelpTopicEvent = procedure(Sender: TObject; ATopic: TCWSHelpTopic) of object;
  TCWSHelpTopicAllowEvent = procedure(Sender: TObject; ATopic: TCWSHelpTopic;
    var AAllow: Boolean) of object;
  TCWSHelpTopicMarkEvent = procedure(Sender: TObject; ATopic: TCWSHelpTopic;
    out AHome, AModified: Boolean) of object;
  /// <summary>ATarget = nil: the end of the contents.</summary>
  TCWSHelpTopicDropEvent = procedure(Sender: TObject; ATopic, ATarget: TCWSHelpTopic;
    AMode: TCWSHelpDropMode) of object;
  TCWSHelpTopicCanDropEvent = procedure(Sender: TObject; ATopic, ATarget: TCWSHelpTopic;
    var AAllow: Boolean) of object;

  TCWSHelpEditorTree = class(TControl, ICWSFMXPaletteClient, ICWSHelpScrollHost)
  private type
    TRow = record
      Topic: TCWSHelpTopic;
      Level: Integer;
      IsHome: Boolean;
      IsModified: Boolean;
    end;
  private
    FProject: TCWSHelpProject;
    FRows: TArray<TRow>;
    FCollapsed: TList<TCWSHelpTopic>;
    FSelected: TCWSHelpTopic;
    FPainter: TCWSHelpWinUIChromePainter;
    FBars: TCWSHelpWinUIScrollBars;
    FScrollY: Single;
    FHotRow: Integer;
    FHasFocusVisual: Boolean;
    { Drag and drop }
    FPressed: TCWSHelpTopic;
    FPressPoint: TPointF;
    FPointer: TPointF;
    FDragging: Boolean;
    FDropRow: Integer; // -1 = none, Length(FRows) = behind the last row
    FDropMode: TCWSHelpDropMode;
    FDragTimer: TTimer;
    FOnMarks: TCWSHelpTopicMarkEvent;
    FOnSelecting: TCWSHelpTopicAllowEvent;
    FOnSelect: TCWSHelpTopicEvent;
    FOnCanDrop: TCWSHelpTopicCanDropEvent;
    FOnDrop: TCWSHelpTopicDropEvent;
    procedure PaletteChanged;
    procedure ReadPalette;
    procedure BuildRows;
    procedure ReadMarks;
    procedure SetScroll(AValue: Single);
    function MaxScroll: Single;
    function RowRect(ARow: Integer): TRectF;
    function RowAt(AY: Single): Integer;
    function RowOf(ATopic: TCWSHelpTopic): Integer;
    function ChevronRect(ARow: Integer): TRectF;
    procedure SetHotRow(AValue: Integer);
    procedure Toggle(ATopic: TCWSHelpTopic);
    procedure PaintRow(ARow: Integer);
    procedure PaintDropMark;
    procedure UpdateDrop;
    procedure EndDrag;
    procedure DragTimerTick(Sender: TObject);
    { ICWSHelpScrollHost }
    procedure GetScrollInfo(AVertical: Boolean; out APosition, ARange, AViewport: Single);
    procedure SetScrollPosition(AVertical: Boolean; APosition: Single);
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure ParentChanged; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure DblClick; override;
    procedure MouseWheel(Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean); override;
    procedure DoMouseLeave; override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    function ShowContextMenu(const ScreenPosition: TPointF): Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Reads the topics again. Collapsed topics stay collapsed; ASelect is
    /// shown without an event.</summary>
    procedure Rebuild(AProject: TCWSHelpProject; ASelect: TCWSHelpTopic);
    /// <summary>Reads titles and marks again.</summary>
    procedure UpdateMarks;
    /// <summary>Selects like a click; False when OnSelecting refuses.</summary>
    function SelectTopic(ATopic: TCWSHelpTopic): Boolean;
    procedure MakeVisible(ATopic: TCWSHelpTopic);
    property Selected: TCWSHelpTopic read FSelected;
    property Dragging: Boolean read FDragging;
    property OnMarks: TCWSHelpTopicMarkEvent read FOnMarks write FOnMarks;
    property OnSelecting: TCWSHelpTopicAllowEvent read FOnSelecting write FOnSelecting;
    property OnSelect: TCWSHelpTopicEvent read FOnSelect write FOnSelect;
    property OnCanDrop: TCWSHelpTopicCanDropEvent read FOnCanDrop write FOnCanDrop;
    property OnDrop: TCWSHelpTopicDropEvent read FOnDrop write FOnDrop;
  end;

implementation

uses
  System.SysUtils, System.Math;

const
  RowHeight = WinUIControlHeight;
  LeftMargin = 12;
  LevelIndent = 16;
  ChevronWidth = 20;
  RightMargin = 16;
  HomeGlyph = #$E80F;
  HomeGlyphSize = 12;
  HomeWidth = 20;
  DotSize = 6;
  DotWidth = 12;
  DragDistance = 5;
  ScrollEdge = 14;
  DragInterval = 50;

constructor TCWSHelpEditorTree.Create(AOwner: TComponent);
begin
  inherited;
  FCollapsed := TList<TCWSHelpTopic>.Create;
  FPainter := TCWSHelpWinUIChromePainter.Create;
  FHotRow := -1;
  FDropRow := -1;
  CanFocus := True;
  TabStop := True;
  AutoCapture := True;
  ClipChildren := True;
  FDragTimer := TTimer.Create(Self);
  FDragTimer.Enabled := False;
  FDragTimer.Interval := DragInterval;
  FDragTimer.OnTimer := DragTimerTick;
  FBars := TCWSHelpWinUIScrollBars.CreateFor(Self, Self, Self);
end;

destructor TCWSHelpEditorTree.Destroy;
begin
  FreeAndNil(FBars);
  FPainter.Free;
  FCollapsed.Free;
  inherited;
end;

{ Palette }

procedure TCWSHelpEditorTree.ReadPalette;
begin
  FPainter.Palette := FindPalette(Self);
  FBars.Palette := FPainter.Palette;
  Repaint;
end;

procedure TCWSHelpEditorTree.PaletteChanged;
begin
  ReadPalette;
end;

procedure TCWSHelpEditorTree.ParentChanged;
begin
  inherited;
  if FBars <> nil then
    ReadPalette;
end;

{ Rows }

procedure TCWSHelpEditorTree.BuildRows;

  procedure Add(ATopic: TCWSHelpTopic; ALevel: Integer);
  var
    LRow: TRow;
    LIndex: Integer;
  begin
    LRow := Default(TRow);
    LRow.Topic := ATopic;
    LRow.Level := ALevel;
    FRows := FRows + [LRow];
    if not FCollapsed.Contains(ATopic) then
      for LIndex := 0 to ATopic.ChildCount - 1 do
        Add(ATopic[LIndex], ALevel + 1);
  end;

var
  LIndex: Integer;
begin
  FRows := nil;
  if FProject <> nil then
    for LIndex := 0 to FProject.RootCount - 1 do
      Add(FProject.Roots[LIndex], 0);
  ReadMarks;
  FHotRow := -1;
  SetScroll(FScrollY);
end;

procedure TCWSHelpEditorTree.ReadMarks;
var
  LIndex: Integer;
begin
  if Assigned(FOnMarks) then
    for LIndex := 0 to High(FRows) do
      FOnMarks(Self, FRows[LIndex].Topic, FRows[LIndex].IsHome, FRows[LIndex].IsModified);
  Repaint;
end;

procedure TCWSHelpEditorTree.UpdateMarks;
begin
  ReadMarks;
end;

procedure TCWSHelpEditorTree.Rebuild(AProject: TCWSHelpProject; ASelect: TCWSHelpTopic);
var
  LIndex: Integer;
  LLive: TList<TCWSHelpTopic>;

  procedure Collect(ATopic: TCWSHelpTopic);
  var
    LChild: Integer;
  begin
    LLive.Add(ATopic);
    for LChild := 0 to ATopic.ChildCount - 1 do
      Collect(ATopic[LChild]);
  end;

begin
  EndDrag;
  FPressed := nil;
  LLive := TList<TCWSHelpTopic>.Create;
  try
    if (AProject <> nil) and (AProject = FProject) then
      for LIndex := 0 to AProject.RootCount - 1 do
        Collect(AProject.Roots[LIndex]);
    // topics that are gone, or belong to another project
    for LIndex := FCollapsed.Count - 1 downto 0 do
      if not LLive.Contains(FCollapsed[LIndex]) then
        FCollapsed.Delete(LIndex);
  finally
    LLive.Free;
  end;
  if AProject <> FProject then
    FScrollY := 0;
  FProject := AProject;
  FSelected := ASelect;
  BuildRows;
  MakeVisible(ASelect);
end;

function TCWSHelpEditorTree.RowOf(ATopic: TCWSHelpTopic): Integer;
begin
  for Result := 0 to High(FRows) do
    if FRows[Result].Topic = ATopic then
      Exit;
  Result := -1;
end;

function TCWSHelpEditorTree.RowRect(ARow: Integer): TRectF;
begin
  Result := RectF(0, ARow * RowHeight - FScrollY, Width, (ARow + 1) * RowHeight - FScrollY);
end;

function TCWSHelpEditorTree.RowAt(AY: Single): Integer;
begin
  Result := Floor((AY + FScrollY) / RowHeight);
  if not InRange(Result, 0, High(FRows)) then
    Result := -1;
end;

function TCWSHelpEditorTree.ChevronRect(ARow: Integer): TRectF;
begin
  Result := RowRect(ARow);
  Result.Left := LeftMargin + FRows[ARow].Level * LevelIndent;
  Result.Right := Result.Left + ChevronWidth;
end;

procedure TCWSHelpEditorTree.SetHotRow(AValue: Integer);
begin
  if AValue = FHotRow then
    Exit;
  FHotRow := AValue;
  Repaint;
end;

{ Scrolling }

function TCWSHelpEditorTree.MaxScroll: Single;
begin
  Result := Max(0, Length(FRows) * RowHeight - Height);
end;

procedure TCWSHelpEditorTree.SetScroll(AValue: Single);
begin
  FScrollY := Round(EnsureRange(AValue, 0, MaxScroll));
  if FBars <> nil then
    FBars.ScrollChanged;
  Repaint;
end;

procedure TCWSHelpEditorTree.GetScrollInfo(AVertical: Boolean; out APosition, ARange,
  AViewport: Single);
begin
  APosition := 0;
  ARange := 0;
  AViewport := Width;
  if AVertical then
  begin
    APosition := FScrollY;
    ARange := MaxScroll;
    AViewport := Height;
  end;
end;

procedure TCWSHelpEditorTree.SetScrollPosition(AVertical: Boolean; APosition: Single);
begin
  if AVertical then
    SetScroll(APosition);
end;

procedure TCWSHelpEditorTree.Resize;
begin
  inherited;
  if FBars <> nil then
    SetScroll(FScrollY);
end;

procedure TCWSHelpEditorTree.MakeVisible(ATopic: TCWSHelpTopic);
var
  LParent: TCWSHelpTopic;
  LRow: Integer;
begin
  if ATopic = nil then
    Exit;
  LParent := ATopic.Parent;
  while LParent <> nil do
  begin
    FCollapsed.Remove(LParent);
    LParent := LParent.Parent;
  end;
  LRow := RowOf(ATopic);
  if LRow < 0 then
  begin
    BuildRows;
    LRow := RowOf(ATopic);
  end;
  if LRow < 0 then
    Exit;
  if LRow * RowHeight < FScrollY then
    SetScroll(LRow * RowHeight)
  else if (LRow + 1) * RowHeight > FScrollY + Height then
    SetScroll((LRow + 1) * RowHeight - Height);
end;

procedure TCWSHelpEditorTree.MouseWheel(Shift: TShiftState; WheelDelta: Integer;
  var Handled: Boolean);
begin
  inherited;
  if Handled then
    Exit;
  SetScroll(FScrollY - WheelDelta / 120 * 2 * RowHeight);
  SetHotRow(-1);
  Handled := True;
end;

{ Painting }

procedure TCWSHelpEditorTree.PaintRow(ARow: Integer);
var
  LRect, LText: TRectF;
  LStates: TCWSHelpChromeStates;
  LTopic: TCWSHelpTopic;
  LFamily: string;
  LWeight: TFontWeight;
  LWidth, LMarks: Single;
begin
  LTopic := FRows[ARow].Topic;
  LRect := RowRect(ARow);
  LStates := [];
  if ARow = FHotRow then
    Include(LStates, hcsHot);
  if (LTopic = FSelected) or (FDragging and (ARow = FDropRow) and (FDropMode = hdmInto)) then
    Include(LStates, hcsSelected);
  FPainter.PaintRow(Canvas, LRect, LStates, AbsoluteOpacity);
  if LTopic.ChildCount > 0 then
    FPainter.PaintChevron(Canvas, ChevronRect(ARow), not FCollapsed.Contains(LTopic),
      AbsoluteOpacity);
  LFamily := WinUIFontFamilyForSize(WinUITypeBodySize);
  LWeight := TFontWeight.Regular;
  if not LTopic.HasContent then
    LWeight := TFontWeight.SemiBold;
  LMarks := 0;
  if FRows[ARow].IsModified then
    LMarks := LMarks + DotWidth;
  if FRows[ARow].IsHome then
    LMarks := LMarks + HomeWidth;
  LText := LRect;
  LText.Left := ChevronRect(ARow).Right + 2;
  LText.Right := Max(LText.Left, Width - RightMargin - LMarks);
  LWidth := Min(LText.Width, Ceil(MeasureWinUIText(LTopic.Title, LFamily, WinUITypeBodySize,
    LWeight)) + 1);
  DrawWinUIText(Canvas, LText, LTopic.Title, LFamily, WinUITypeBodySize, LWeight,
    FPainter.Palette.TextFillPrimary, AbsoluteOpacity);
  // the marks follow the title
  LText.Left := LText.Left + LWidth;
  if FRows[ARow].IsModified then
  begin
    LText.Right := LText.Left + DotWidth;
    FillRoundRect(Canvas, RectF(0, 0, DotSize, DotSize).CenterAt(LText), DotSize / 2,
      FPainter.Palette.AccentFillDefault, AbsoluteOpacity);
    LText.Left := LText.Right;
  end;
  if FRows[ARow].IsHome then
  begin
    LText.Right := LText.Left + HomeWidth;
    DrawWinUIText(Canvas, LText, HomeGlyph, WinUISymbolFontFamily, HomeGlyphSize,
      TFontWeight.Regular, FPainter.Palette.TextFillSecondary, AbsoluteOpacity,
      TTextAlign.Center);
  end;
  if IsFocused and FHasFocusVisual and (LTopic = FSelected) then
  begin
    LRect.Inflate(-2, -1);
    DrawRoundRectBorder(Canvas, LRect, TCWSFMXCornerRadii.Uniform(WinUIControlCornerRadius),
      RectF(2, 2, 2, 2), TAlphaColors.Null, FPainter.Palette.FocusStrokeOuter, AbsoluteOpacity);
  end;
end;

procedure TCWSHelpEditorTree.PaintDropMark;
const
  LineWidth = 2;
var
  LLeft, LTop: Single;
begin
  if not FDragging or (FDropRow < 0) or (FDropMode = hdmInto) then
    Exit;
  LLeft := LeftMargin;
  if FDropRow > High(FRows) then
    LTop := RowRect(FDropRow).Top
  else
  begin
    LLeft := ChevronRect(FDropRow).Left;
    LTop := RowRect(FDropRow).Top;
    if FDropMode = hdmAfter then
      LTop := RowRect(FDropRow).Bottom;
  end;
  LTop := EnsureRange(LTop - LineWidth / 2, 0, Height - LineWidth);
  FillRoundRect(Canvas, RectF(LLeft, LTop, Width - RightMargin, LTop + LineWidth), LineWidth / 2,
    FPainter.Palette.AccentFillDefault, AbsoluteOpacity);
end;

procedure TCWSHelpEditorTree.Paint;
var
  LRow: Integer;
begin
  inherited;
  if FRows = nil then
    Exit;
  for LRow := Max(0, Floor(FScrollY / RowHeight)) to
    Min(High(FRows), Floor((FScrollY + Height) / RowHeight)) do
    PaintRow(LRow);
  PaintDropMark;
end;

{ Selection }

function TCWSHelpEditorTree.SelectTopic(ATopic: TCWSHelpTopic): Boolean;
begin
  Result := True;
  if ATopic = FSelected then
    Exit;
  if Assigned(FOnSelecting) then
    FOnSelecting(Self, ATopic, Result);
  if not Result then
    Exit;
  FSelected := ATopic;
  MakeVisible(ATopic);
  Repaint;
  if Assigned(FOnSelect) then
    FOnSelect(Self, ATopic);
end;

procedure TCWSHelpEditorTree.Toggle(ATopic: TCWSHelpTopic);
var
  LTopic: TCWSHelpTopic;
begin
  if (ATopic = nil) or (ATopic.ChildCount = 0) then
    Exit;
  if FCollapsed.Contains(ATopic) then
    FCollapsed.Remove(ATopic)
  else
  begin
    // the selection must not disappear in a closed branch
    LTopic := FSelected;
    while (LTopic <> nil) and (LTopic <> ATopic) do
      LTopic := LTopic.Parent;
    if (LTopic <> nil) and (FSelected <> ATopic) and not SelectTopic(ATopic) then
      Exit;
    FCollapsed.Add(ATopic);
  end;
  BuildRows;
end;

{ Mouse }

procedure TCWSHelpEditorTree.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  LRow: Integer;
  LTopic: TCWSHelpTopic;
begin
  FHasFocusVisual := False;
  FPressed := nil;
  FPointer := PointF(X, Y);
  inherited; // focus, DblClick
  if FDragging then
  begin
    EndDrag; // another button cancels
    Exit;
  end;
  LRow := RowAt(Y);
  if LRow < 0 then
    Exit;
  LTopic := FRows[LRow].Topic;
  if (Button = TMouseButton.mbLeft) and (LTopic.ChildCount > 0) and
    ChevronRect(LRow).Contains(PointF(X, Y)) then
  begin
    Toggle(LTopic);
    Exit;
  end;
  if Button = TMouseButton.mbLeft then
  begin
    FPressPoint := PointF(X, Y);
    // before the selection: a question may be shown, and MouseUp comes meanwhile
    FPressed := LTopic;
  end;
  if not SelectTopic(LTopic) then
    FPressed := nil;
end;

procedure TCWSHelpEditorTree.MouseMove(Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if FDragging and not (ssLeft in Shift) then
    Exit;
  FPointer := PointF(X, Y);
  if FDragging then
  begin
    UpdateDrop;
    Exit;
  end;
  if (FPressed <> nil) and (ssLeft in Shift) and (FPointer.Distance(FPressPoint) >=
    DragDistance) then
  begin
    FDragging := True;
    FDragTimer.Enabled := True;
    SetHotRow(-1);
    UpdateDrop;
    Exit;
  end;
  if LocalRect.Contains(FPointer) then
    SetHotRow(RowAt(Y))
  else
    SetHotRow(-1);
end;

procedure TCWSHelpEditorTree.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  LTopic, LTarget: TCWSHelpTopic;
  LMode: TCWSHelpDropMode;
  LDrop: Boolean;
begin
  LTopic := FPressed;
  LMode := FDropMode;
  LTarget := nil;
  LDrop := FDragging and (FDropRow >= 0) and (Button = TMouseButton.mbLeft);
  if LDrop and (FDropRow <= High(FRows)) then
    LTarget := FRows[FDropRow].Topic;
  EndDrag;
  FPressed := nil;
  inherited;
  if LDrop and (LTopic <> nil) and Assigned(FOnDrop) then
    FOnDrop(Self, LTopic, LTarget, LMode);
end;

procedure TCWSHelpEditorTree.DblClick;
var
  LRow: Integer;
begin
  inherited;
  LRow := RowAt(FPointer.Y);
  // a chevron is toggled by MouseDown, which comes too
  if (LRow >= 0) and not ChevronRect(LRow).Contains(FPointer) then
    Toggle(FRows[LRow].Topic);
end;

procedure TCWSHelpEditorTree.DoMouseLeave;
begin
  inherited;
  SetHotRow(-1);
end;

{ Drag and drop }

/// <summary>Place under the pointer: the edges of a row mean before and after it.</summary>
procedure TCWSHelpEditorTree.UpdateDrop;
var
  LRow: Integer;
  LRect: TRectF;
  LTarget: TCWSHelpTopic;
  LAllow: Boolean;
begin
  LRow := -1;
  if LocalRect.Contains(FPointer) then
  begin
    LRow := RowAt(FPointer.Y);
    if LRow < 0 then
      LRow := Length(FRows);
  end;
  LTarget := nil;
  FDropMode := hdmAfter;
  if InRange(LRow, 0, High(FRows)) then
  begin
    LTarget := FRows[LRow].Topic;
    LRect := RowRect(LRow);
    if FPointer.Y < LRect.Top + RowHeight / 4 then
      FDropMode := hdmBefore
    else if FPointer.Y < LRect.Bottom - RowHeight / 4 then
      FDropMode := hdmInto;
  end;
  LAllow := LRow >= 0;
  if LAllow and Assigned(FOnCanDrop) then
    FOnCanDrop(Self, FPressed, LTarget, LAllow);
  if not LAllow then
    LRow := -1;
  FDropRow := LRow;
  if LAllow then
    Cursor := crDrag
  else
    Cursor := crNoDrop;
  Repaint;
end;

procedure TCWSHelpEditorTree.DragTimerTick(Sender: TObject);
begin
  if FPointer.Y < ScrollEdge then
    SetScroll(FScrollY - RowHeight / 2)
  else if FPointer.Y > Height - ScrollEdge then
    SetScroll(FScrollY + RowHeight / 2)
  else
    Exit;
  UpdateDrop;
end;

procedure TCWSHelpEditorTree.EndDrag;
begin
  if not FDragging then
    Exit;
  FDragging := False;
  FDragTimer.Enabled := False;
  FDropRow := -1;
  Cursor := crDefault;
  Repaint;
end;

{ Keyboard }

procedure TCWSHelpEditorTree.DoEnter;
begin
  inherited;
  FHasFocusVisual := LastInputWasKeyboard;
  Repaint;
end;

procedure TCWSHelpEditorTree.DoExit;
begin
  inherited;
  // the window lost the focus, or a dialog was opened
  EndDrag;
  Repaint;
end;

function TCWSHelpEditorTree.ShowContextMenu(const ScreenPosition: TPointF): Boolean;
begin
  EndDrag;
  Result := inherited;
  // FMX keeps the pointer captured after a right click that opened a menu
  if Result and (Root <> nil) then
    Root.SetCaptured(nil);
end;

procedure TCWSHelpEditorTree.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
var
  LRow, LNew, LIndex, LPage: Integer;
  LTopic: TCWSHelpTopic;
  LPoint: TPointF;
begin
  if FDragging and (Key = vkEscape) then
  begin
    EndDrag;
    FPressed := nil;
    Key := 0;
    Exit;
  end;
  inherited;
  if (FRows = nil) or (Shift * [ssCtrl, ssAlt] <> []) then
    Exit;
  LRow := RowOf(FSelected);
  LNew := -1;
  LPage := Max(1, Trunc(Height / RowHeight) - 1);
  LTopic := FSelected;
  case Key of
    vkUp: LNew := Max(0, LRow - 1);
    vkDown: LNew := Min(High(FRows), LRow + 1);
    vkHome: LNew := 0;
    vkEnd: LNew := High(FRows);
    vkPrior: LNew := Max(0, LRow - LPage);
    vkNext: LNew := Min(High(FRows), LRow + LPage);
    vkLeft:
      if (LTopic <> nil) and (LTopic.ChildCount > 0) and not FCollapsed.Contains(LTopic) then
        Toggle(LTopic)
      else if (LTopic <> nil) and (LTopic.Parent <> nil) then
        LNew := RowOf(LTopic.Parent);
    vkRight:
      if (LTopic <> nil) and (LTopic.ChildCount > 0) then
        if FCollapsed.Contains(LTopic) then
          Toggle(LTopic)
        else
          LNew := LRow + 1;
    vkApps:
      if LRow >= 0 then
      begin
        LPoint := RowRect(LRow).CenterPoint;
        ShowContextMenu(LocalToScreen(LPoint));
      end;
  else
    // a letter goes to the next title that starts with it
    if (Key <> 0) or (KeyChar <= ' ') then
      Exit;
    for LIndex := 1 to Length(FRows) do
      if FRows[(Max(LRow, 0) + LIndex) mod Length(FRows)].Topic.Title.StartsWith(KeyChar,
        True) then
      begin
        LNew := (Max(LRow, 0) + LIndex) mod Length(FRows);
        Break;
      end;
  end;
  Key := 0;
  KeyChar := #0;
  FHasFocusVisual := True;
  if LNew >= 0 then
    SelectTopic(FRows[LNew].Topic);
  Repaint;
end;

end.
