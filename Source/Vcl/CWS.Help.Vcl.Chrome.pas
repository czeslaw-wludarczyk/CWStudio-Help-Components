unit CWS.Help.Vcl.Chrome;

{ Parts of TCWSHelpContainer (internal). Each one is a standard VCL control that
  behaves and looks exactly like its base class while Chrome is nil. With a
  Chrome (TCWSHelpContainer.ChromePainterClass) only its painting changes: the
  native control keeps the items, the selection, the scrolling, the keys and the
  text editing. }

interface

uses
  System.SysUtils, System.Classes, System.Types, System.UITypes,
  Winapi.Windows, Winapi.Messages, Winapi.CommCtrl,
  Vcl.Controls, Vcl.Graphics, Vcl.Forms, Vcl.StdCtrls, Vcl.ComCtrls, Vcl.Buttons,
  CWS.Help.Core.Viewer, CWS.Help.Vcl.Skin;

type
  /// <summary>Colours of the container chrome.</summary>
  TCWSHelpChromePalette = record
    Panel: TColor;
    InputBack: TColor;
    Text: TColor;
    TextDim: TColor;
    Border: TColor;
    Hover: TColor;
    Pressed: TColor;
    Selected: TColor;
    Accent: TColor;
    /// <summary>The Windows colours.</summary>
    class function System: TCWSHelpChromePalette; static;
  end;

  /// <summary>What the painted parts share; owned by the container.</summary>
  TCWSHelpChrome = class
  private
    FPainter: TCWSHelpChromePainter;
    FPalette: TCWSHelpChromePalette;
    FMetrics: TCWSHelpChromeMetrics;
  public
    constructor Create(APainterClass: TCWSHelpChromePainterClass;
      const APalette: TCWSHelpChromePalette);
    destructor Destroy; override;
    /// <summary>Takes the sizes of the painter for APPI.</summary>
    procedure Update(APPI: Integer);
    function Px(AValue: Single): Integer;
    procedure SetFont(AFont: TFont; ASmall: Boolean; AColor: TColor);
    property Painter: TCWSHelpChromePainter read FPainter;
    property Metrics: TCWSHelpChromeMetrics read FMetrics;
    property Palette: TCWSHelpChromePalette read FPalette write FPalette;
  end;

  /// <summary>Toolbar button.</summary>
  TCWSHelpToolButton = class(TSpeedButton)
  private
    FChrome: TCWSHelpChrome;
    FKind: TCWSHelpChromeButton;
  protected
    procedure Paint; override;
  public
    property Chrome: TCWSHelpChrome read FChrome write FChrome;
    property Kind: TCWSHelpChromeButton read FKind write FKind;
  end;

  TCWSHelpEdit = class;

  /// <summary>Frame painted behind a borderless edit (exists with a Chrome only).</summary>
  TCWSHelpEditFrame = class(TGraphicControl)
  private
    FChrome: TCWSHelpChrome;
    FEdit: TCWSHelpEdit;
    FKind: TCWSHelpChromeEdit;
    FHot: Boolean;
    function States: TCWSHelpChromeStates;
    procedure SetHot(AValue: Boolean);
    procedure CMMouseEnter(var Message: TMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor CreateFor(AEdit: TCWSHelpEdit; AKind: TCWSHelpChromeEdit; AChrome: TCWSHelpChrome);
    destructor Destroy; override;
    /// <summary>Takes colours and font of the chrome and places the edit in the
    /// frame.</summary>
    procedure ApplyChrome;
    /// <summary>The focus, the pointer or the enabled state of the edit changed.</summary>
    procedure StateChanged;
    procedure SetBounds(ALeft, ATop, AWidth, AHeight: Integer); override;
  end;

  TCWSHelpEdit = class(TEdit)
  private
    FFrame: TCWSHelpEditFrame;
    FPrompt: string;
    FMenuKeyDown: Boolean;
    procedure SetPrompt(const AValue: string);
    procedure WMSysKeyDown(var Message: TWMSysKeyDown); message WM_SYSKEYDOWN;
    procedure WMSysKeyUp(var Message: TWMSysKeyUp); message WM_SYSKEYUP;
    procedure WMPaint(var Message: TWMPaint); message WM_PAINT;
    procedure WMSetFocus(var Message: TWMSetFocus); message WM_SETFOCUS;
    procedure WMKillFocus(var Message: TWMKillFocus); message WM_KILLFOCUS;
    procedure CMMouseEnter(var Message: TMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
    procedure CMEnabledChanged(var Message: TMessage); message CM_ENABLEDCHANGED;
    procedure CMTextChanged(var Message: TMessage); message CM_TEXTCHANGED;
    procedure CNCommand(var Message: TWMCommand); message CN_COMMAND;
    procedure RepaintPrompt;
  public
    /// <summary>TextHint, in the colour of the chrome when there is a frame (Windows
    /// has one colour for all themes).</summary>
    property Prompt: string read FPrompt write SetPrompt;
  end;

  /// <summary>One pixel line in the colour of the chrome.</summary>
  TCWSHelpChromeLine = class(TGraphicControl)
  protected
    procedure Paint; override;
  public
    property Color;
  end;

  /// <summary>Tab headers in place of those of the page control (exists with a
  /// Chrome only).</summary>
  TCWSHelpTabBar = class(TCustomControl)
  private
    FChrome: TCWSHelpChrome;
    FPages: TPageControl;
    FHot: Integer;
    FDown: Integer;
    function TabAt(X, Y: Integer): Integer;
    procedure SetHot(AValue: Integer);
    procedure SelectTab(AIndex: Integer);
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure WMGetDlgCode(var Message: TWMGetDlgCode); message WM_GETDLGCODE;
    procedure WMSetFocus(var Message: TWMSetFocus); message WM_SETFOCUS;
    procedure WMKillFocus(var Message: TWMKillFocus); message WM_KILLFOCUS;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
  public
    constructor CreateFor(APages: TPageControl; AChrome: TCWSHelpChrome);
    function TabRect(AIndex: Integer): TRect;
  end;

  /// <summary>Page control; shows only its pages with a Chrome.</summary>
  TCWSHelpPageControl = class(TPageControl)
  private
    FChrome: TCWSHelpChrome;
    procedure SetChrome(AValue: TCWSHelpChrome);
  protected
    procedure AdjustClientRect(var Rect: TRect); override;
  public
    property Chrome: TCWSHelpChrome read FChrome write SetChrome;
  end;

  TCWSHelpTabSheet = class(TTabSheet)
  private
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
  end;

  /// <summary>Contents tree.</summary>
  TCWSHelpTreeView = class(TTreeView, ICWSHelpScrollHost)
  private
    FChrome: TCWSHelpChrome;
    FBars: TCWSHelpScrollBars;
    FHotNode: TTreeNode;
    FWheelRest: Integer;
    FNativeIndent: Integer;
    FOwnSizes: Boolean;
    FCreatingWnd: Boolean;
    FSelectionMoved: Boolean;
    FOptions: TCWSHelpTreeOptions;
    FDetailClass: TClass;
    FOnNodesRestored: TNotifyEvent;
    procedure SetHotNode(ANode: TTreeNode);
    function Px(AValue: Integer): Integer;
    function LevelIndent: Integer;
    procedure ApplySizes;
    procedure ApplyHints;
    function ChevronRect(ANode: TTreeNode): TRect;
    function TextRect(ANode: TTreeNode): TRect;
    procedure SelectNodeFont(ACanvas: TCanvas; ANode: TTreeNode);
    procedure PaintNodes(ACanvas: TCanvas);
    function MouseDownAt(var AMessage: TMessage): Boolean;
    procedure ClickSelected(const APoint: TPoint);
    procedure HintShow(AInfo: Vcl.Controls.PHintInfo);
    { ICWSHelpScrollHost }
    procedure HostScrollInfo(AVertical: Boolean; out APosition, ARange, AViewport: Single);
    procedure ICWSHelpScrollHost.GetScrollInfo = HostScrollInfo;
    procedure SetScrollPosition(AVertical: Boolean; APosition: Single);
  protected
    function CanCollapse(Node: TTreeNode): Boolean; override;
    procedure Change(Node: TTreeNode); override;
    procedure ChangeScale(M, D: Integer; isDpiChange: Boolean); override;
    procedure CreateWnd; override;
    procedure WndProc(var Message: TMessage); override;
  public
    /// <summary>AOptions stays with the owner of the tree, which calls ApplyOptions
    /// after a change.</summary>
    constructor CreateFor(AOwner: TComponent; AOptions: TCWSHelpTreeOptions);
    destructor Destroy; override;
    /// <summary>Buttons, sizes and hints of the options; the nodes are not changed.</summary>
    procedure ApplyOptions;
    /// <summary>Takes a chrome (nil = the native look) and scroll bars for it.</summary>
    procedure SetChrome(AChrome: TCWSHelpChrome; ABarsClass: TCWSHelpScrollBarsClass);
    /// <summary>Nodes whose Data is an object of this class are painted small.</summary>
    property DetailClass: TClass read FDetailClass write FDetailClass;
    /// <summary>The selected node is not what the user sees elsewhere (the selection moved
    /// without OnChange, or the topic changed without the tree): a click on it is a
    /// choice, as a click on another node. Reset by each change of the selection.</summary>
    property SelectionMoved: Boolean read FSelectionMoved write FSelectionMoved;
    /// <summary>The window was created, possibly again: then all node objects are new
    /// (their Data is kept).</summary>
    property OnNodesRestored: TNotifyEvent read FOnNodesRestored write FOnNodesRestored;
  end;

  TCWSHelpPaintRowEvent = procedure(ACanvas: TCanvas; AIndex: Integer; const ARect: TRect;
    AStates: TCWSHelpChromeStates) of object;

  /// <summary>Search results.</summary>
  TCWSHelpListBox = class(TListBox, ICWSHelpScrollHost)
  private
    FChrome: TCWSHelpChrome;
    FBars: TCWSHelpScrollBars;
    FHot: Integer;
    FWheelRest: Integer;
    FOnPaintRow: TCWSHelpPaintRowEvent;
    procedure SetHot(AValue: Integer);
    procedure InvalidateRow(AIndex: Integer);
    procedure PaintRows(ACanvas: TCanvas);
    { ICWSHelpScrollHost }
    procedure HostScrollInfo(AVertical: Boolean; out APosition, ARange, AViewport: Single);
    procedure ICWSHelpScrollHost.GetScrollInfo = HostScrollInfo;
    procedure SetScrollPosition(AVertical: Boolean; APosition: Single);
  protected
    procedure WndProc(var Message: TMessage); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure SetChrome(AChrome: TCWSHelpChrome; ABarsClass: TCWSHelpScrollBarsClass);
    /// <summary>Paints a row with a chrome (the owner draw events do without).</summary>
    property OnPaintRow: TCWSHelpPaintRowEvent read FOnPaintRow write FOnPaintRow;
  end;

implementation

uses
  System.Math;

const
  RowTextGap = 4; // room between the text of a tree item and the end of its row
  BarWidth = 16;  // room for scroll bars over the rows
  TreeWheelRows = 3;
  ListWheelRows = 1;

/// <summary>WM_PAINT of a control that paints its whole client area through a buffer.</summary>
procedure PaintBuffered(AControl: TWinControl; var AMessage: TMessage; const APaint: TProc<TCanvas>);
var
  LPaint: TPaintStruct;
  LDC: HDC;
  LBuffer: TBitmap;
begin
  LDC := HDC(AMessage.WParam);
  if LDC = 0 then
    LDC := BeginPaint(AControl.Handle, LPaint);
  try
    if (AControl.ClientWidth > 0) and (AControl.ClientHeight > 0) then
    begin
      LBuffer := TBitmap.Create;
      try
        LBuffer.PixelFormat := pf32bit;
        LBuffer.SetSize(AControl.ClientWidth, AControl.ClientHeight);
        LBuffer.Canvas.Lock;
        try
          APaint(LBuffer.Canvas);
          BitBlt(LDC, 0, 0, LBuffer.Width, LBuffer.Height, LBuffer.Canvas.Handle, 0, 0, SRCCOPY);
        finally
          LBuffer.Canvas.Unlock;
        end;
      finally
        LBuffer.Free;
      end;
    end;
  finally
    if AMessage.WParam = 0 then
      EndPaint(AControl.Handle, LPaint);
  end;
  AMessage.Result := 0;
end;

/// <summary>Rows to scroll (> 0 = down) for a wheel message; the part of a row that is
/// left goes to ARest (touchpads send small steps).</summary>
function WheelRows(const AMessage: TMessage; ARowsPerNotch: Integer; var ARest: Integer): Integer;
begin
  Dec(ARest, TWMMouseWheel(AMessage).WheelDelta * ARowsPerNotch);
  Result := ARest div WHEEL_DELTA;
  ARest := ARest mod WHEEL_DELTA;
end;

/// <summary>Takes the native scroll bars from a window that keeps its scroll range.</summary>
procedure StripScrollBars(AHandle: HWND);
var
  LStyle: NativeInt;
begin
  LStyle := GetWindowLongPtr(AHandle, GWL_STYLE);
  if LStyle and (WS_VSCROLL or WS_HSCROLL) <> 0 then
    SetWindowLongPtr(AHandle, GWL_STYLE, LStyle and not (WS_VSCROLL or WS_HSCROLL));
end;

{ TCWSHelpChromePalette }

class function TCWSHelpChromePalette.System: TCWSHelpChromePalette;
begin
  Result.Panel := clBtnFace;
  Result.InputBack := clWindow;
  Result.Text := clWindowText;
  Result.TextDim := clGrayText;
  Result.Border := clBtnShadow;
  Result.Hover := clBtnHighlight;
  Result.Pressed := clBtnShadow;
  Result.Selected := clBtnHighlight;
  Result.Accent := clHotLight;
end;

{ TCWSHelpChrome }

constructor TCWSHelpChrome.Create(APainterClass: TCWSHelpChromePainterClass;
  const APalette: TCWSHelpChromePalette);
begin
  inherited Create;
  FPainter := APainterClass.Create;
  FPalette := APalette;
  FMetrics := FPainter.Metrics;
end;

destructor TCWSHelpChrome.Destroy;
begin
  FPainter.Free;
  inherited;
end;

procedure TCWSHelpChrome.Update(APPI: Integer);
begin
  FPainter.PPI := APPI;
  FMetrics := FPainter.Metrics;
end;

function TCWSHelpChrome.Px(AValue: Single): Integer;
begin
  Result := Round(AValue * FPainter.PPI / 96);
end;

procedure TCWSHelpChrome.SetFont(AFont: TFont; ASmall: Boolean; AColor: TColor);
var
  LFamily: string;
  LSize: Single;
begin
  LFamily := FMetrics.FontFamily;
  LSize := FMetrics.FontSize;
  if ASmall then
  begin
    LFamily := FMetrics.SmallFontFamily;
    LSize := FMetrics.SmallFontSize;
  end;
  AFont.Name := LFamily;
  AFont.Height := -Px(LSize);
  AFont.Style := [];
  AFont.Color := AColor;
end;

{ TCWSHelpToolButton }

procedure TCWSHelpToolButton.Paint;
var
  LStates: TCWSHelpChromeStates;
begin
  if FChrome = nil then
  begin
    inherited;
    Exit;
  end;
  LStates := [];
  if not Enabled then
    Include(LStates, hcsDisabled)
  else
  begin
    if MouseInControl then
      Include(LStates, hcsHot);
    if FState in [bsDown, bsExclusive] then
      Include(LStates, hcsPressed);
  end;
  FChrome.Painter.PaintButton(Canvas, ClientRect, FKind, LStates);
end;

{ TCWSHelpEditFrame }

constructor TCWSHelpEditFrame.CreateFor(AEdit: TCWSHelpEdit; AKind: TCWSHelpChromeEdit;
  AChrome: TCWSHelpChrome);
begin
  inherited Create(AEdit.Owner);
  FEdit := AEdit;
  FKind := AKind;
  FChrome := AChrome;
  ControlStyle := ControlStyle + [csOpaque];
  Cursor := crIBeam;
  FEdit.FFrame := Self;
  FEdit.TextHint := '';
  FEdit.StyleElements := [];
  FEdit.AutoSize := False;
  FEdit.BorderStyle := bsNone;
  Parent := AEdit.Parent;
end;

destructor TCWSHelpEditFrame.Destroy;
begin
  if (FEdit <> nil) and (FEdit.FFrame = Self) then
  begin
    FEdit.FFrame := nil;
    if not (csDestroying in FEdit.ComponentState) then
    begin
      FEdit.StyleElements := [seFont, seClient, seBorder];
      FEdit.ParentFont := True;
      FEdit.Color := clWindow;
      FEdit.BorderStyle := bsSingle;
      FEdit.AutoSize := True;
      FEdit.TextHint := FEdit.Prompt;
    end;
  end;
  inherited;
end;

function TCWSHelpEditFrame.States: TCWSHelpChromeStates;
begin
  Result := [];
  if not FEdit.Enabled then
    Include(Result, hcsDisabled);
  if FHot then
    Include(Result, hcsHot);
  if FEdit.Focused then
    Include(Result, hcsFocused);
end;

procedure TCWSHelpEditFrame.StateChanged;
begin
  FEdit.Color := FChrome.Painter.EditColor(States);
  Invalidate;
end;

procedure TCWSHelpEditFrame.SetHot(AValue: Boolean);
begin
  if FHot <> AValue then
  begin
    FHot := AValue;
    StateChanged;
  end;
end;

procedure TCWSHelpEditFrame.CMMouseEnter(var Message: TMessage);
begin
  inherited;
  SetHot(True);
end;

procedure TCWSHelpEditFrame.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  SetHot(False);
end;

procedure TCWSHelpEditFrame.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  if FEdit.CanFocus then
    FEdit.SetFocus;
end;

procedure TCWSHelpEditFrame.SetBounds(ALeft, ATop, AWidth, AHeight: Integer);
var
  LLeft, LHeight: Integer;
  LMetrics: TTextMetric;
  LDC: HDC;
  LOld: HGDIOBJ;
begin
  inherited;
  if (FEdit = nil) or (Parent = nil) then
    Exit;
  LDC := GetDC(0);
  try
    LOld := SelectObject(LDC, FEdit.Font.Handle);
    GetTextMetrics(LDC, LMetrics);
    SelectObject(LDC, LOld);
  finally
    ReleaseDC(0, LDC);
  end;
  LHeight := Min(Height, LMetrics.tmHeight);
  LLeft := FChrome.Px(FChrome.Metrics.EditPaddingLeft);
  FEdit.SetBounds(Left + LLeft, Top + (Height - LHeight) div 2 - FChrome.Px(1),
    Max(0, Width - LLeft - FChrome.Px(FChrome.Metrics.EditPaddingRight)), LHeight);
end;

procedure TCWSHelpEditFrame.ApplyChrome;
begin
  FChrome.SetFont(FEdit.Font, False, FChrome.Palette.Text);
  SetBounds(Left, Top, Width, Height);
  StateChanged;
  FEdit.Invalidate;
end;

procedure TCWSHelpEditFrame.Paint;
begin
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := FChrome.Palette.Panel;
  Canvas.FillRect(ClientRect);
  FChrome.Painter.PaintEdit(Canvas, ClientRect, FKind, States);
end;

{ TCWSHelpEdit }

procedure TCWSHelpEdit.SetPrompt(const AValue: string);
begin
  FPrompt := AValue;
  if FFrame = nil then
    TextHint := AValue
  else
    Invalidate;
end;

procedure TCWSHelpEdit.WMSysKeyDown(var Message: TWMSysKeyDown);
begin
  if Message.CharCode = VK_F10 then
    FMenuKeyDown := GetKeyState(VK_SHIFT) < 0;
  inherited;
end;

procedure TCWSHelpEdit.WMSysKeyUp(var Message: TWMSysKeyUp);
begin
  // Shift+F10 opened the context menu. A menu that is not modal lets the end of the key
  // through, and Windows would go to the menu bar of the window.
  if (Message.CharCode = VK_F10) and FMenuKeyDown then
    Message.Result := 0
  else
    inherited;
  FMenuKeyDown := FMenuKeyDown and (Message.CharCode <> VK_F10);
end;

procedure TCWSHelpEdit.RepaintPrompt;
begin
  // Windows repaints only the characters it changes
  if (FFrame <> nil) and HandleAllocated and (GetWindowTextLength(Handle) <= 1) then
    Invalidate;
end;

procedure TCWSHelpEdit.WMPaint(var Message: TWMPaint);
var
  LDC: HDC;
  LRect: TRect;
  LFont: HGDIOBJ;
begin
  inherited;
  if (FFrame = nil) or (FPrompt = '') or (GetWindowTextLength(Handle) > 0) then
    Exit;
  LDC := GetDC(Handle);
  try
    Perform(EM_GETRECT, 0, LPARAM(@LRect));
    LFont := SelectObject(LDC, Font.Handle);
    SetBkMode(LDC, TRANSPARENT);
    SetTextColor(LDC, ColorToRGB(FFrame.FChrome.Palette.TextDim));
    if Focused then
      HideCaret(Handle);
    DrawText(LDC, PChar(FPrompt), Length(FPrompt), LRect,
      DT_SINGLELINE or DT_NOPREFIX or DT_END_ELLIPSIS);
    if Focused then
      ShowCaret(Handle);
    SelectObject(LDC, LFont);
  finally
    ReleaseDC(Handle, LDC);
  end;
end;

procedure TCWSHelpEdit.WMSetFocus(var Message: TWMSetFocus);
begin
  inherited;
  if FFrame <> nil then
    FFrame.StateChanged;
end;

procedure TCWSHelpEdit.WMKillFocus(var Message: TWMKillFocus);
begin
  inherited;
  if FFrame <> nil then
    FFrame.StateChanged;
end;

procedure TCWSHelpEdit.CMMouseEnter(var Message: TMessage);
begin
  inherited;
  if FFrame <> nil then
    FFrame.SetHot(True);
end;

procedure TCWSHelpEdit.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  if FFrame <> nil then
    FFrame.SetHot(False);
end;

procedure TCWSHelpEdit.CMEnabledChanged(var Message: TMessage);
begin
  inherited;
  if FFrame <> nil then
    FFrame.StateChanged;
end;

procedure TCWSHelpEdit.CMTextChanged(var Message: TMessage);
begin
  inherited;
  RepaintPrompt;
end;

procedure TCWSHelpEdit.CNCommand(var Message: TWMCommand);
begin
  inherited;
  if Message.NotifyCode = EN_CHANGE then
    RepaintPrompt;
end;

{ TCWSHelpChromeLine }

procedure TCWSHelpChromeLine.Paint;
begin
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := Color;
  Canvas.FillRect(ClientRect);
end;

{ TCWSHelpTabBar }

constructor TCWSHelpTabBar.CreateFor(APages: TPageControl; AChrome: TCWSHelpChrome);
begin
  inherited Create(APages.Owner);
  FPages := APages;
  FChrome := AChrome;
  FHot := -1;
  FDown := -1;
  ControlStyle := ControlStyle + [csOpaque];
  DoubleBuffered := True;
  TabStop := True;
end;

function TCWSHelpTabBar.TabRect(AIndex: Integer): TRect;
var
  LIndex, LWidth: Integer;
begin
  Result := Rect(0, 0, 0, ClientHeight);
  for LIndex := 0 to AIndex do
  begin
    LWidth := FChrome.Painter.TabWidth(FPages.Pages[LIndex].Caption);
    Result.Left := Result.Right;
    Result.Right := Result.Left + LWidth;
  end;
end;

function TCWSHelpTabBar.TabAt(X, Y: Integer): Integer;
begin
  for Result := 0 to FPages.PageCount - 1 do
    if TabRect(Result).Contains(Point(X, Y)) then
      Exit;
  Result := -1;
end;

procedure TCWSHelpTabBar.SetHot(AValue: Integer);
begin
  if FHot <> AValue then
  begin
    FHot := AValue;
    Invalidate;
  end;
end;

procedure TCWSHelpTabBar.SelectTab(AIndex: Integer);
begin
  if (AIndex >= 0) and (AIndex < FPages.PageCount) then
    FPages.ActivePage := FPages.Pages[AIndex];
  Invalidate;
end;

procedure TCWSHelpTabBar.Paint;
var
  LIndex: Integer;
  LStates: TCWSHelpChromeStates;
begin
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := FChrome.Palette.Panel;
  Canvas.FillRect(ClientRect);
  for LIndex := 0 to FPages.PageCount - 1 do
  begin
    LStates := [];
    if not Enabled then
      Include(LStates, hcsDisabled);
    if LIndex = FHot then
      Include(LStates, hcsHot);
    if LIndex = FDown then
      Include(LStates, hcsPressed);
    if FPages.Pages[LIndex] = FPages.ActivePage then
    begin
      Include(LStates, hcsSelected);
      if Focused and (Perform(WM_QUERYUISTATE, 0, 0) and UISF_HIDEFOCUS = 0) then
        Include(LStates, hcsFocused);
    end;
    FChrome.Painter.PaintTab(Canvas, TabRect(LIndex), FPages.Pages[LIndex].Caption, LStates);
  end;
end;

procedure TCWSHelpTabBar.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  if Button <> mbLeft then
    Exit;
  FDown := TabAt(X, Y);
  Invalidate;
end;

procedure TCWSHelpTabBar.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  SetHot(TabAt(X, Y));
end;

procedure TCWSHelpTabBar.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  LDown: Integer;
begin
  inherited;
  if Button <> mbLeft then
    Exit;
  LDown := FDown;
  FDown := -1;
  Invalidate;
  if (LDown >= 0) and (TabAt(X, Y) = LDown) then
    SelectTab(LDown);
end;

procedure TCWSHelpTabBar.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited;
  if Shift <> [] then
    Exit;
  case Key of
    VK_LEFT: SelectTab(FPages.ActivePage.PageIndex - 1);
    VK_RIGHT: SelectTab(FPages.ActivePage.PageIndex + 1);
  else
    Exit;
  end;
  Key := 0;
end;

procedure TCWSHelpTabBar.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  Message.Result := 1;
end;

procedure TCWSHelpTabBar.WMGetDlgCode(var Message: TWMGetDlgCode);
begin
  Message.Result := DLGC_WANTARROWS;
end;

procedure TCWSHelpTabBar.WMSetFocus(var Message: TWMSetFocus);
begin
  inherited;
  Invalidate;
end;

procedure TCWSHelpTabBar.WMKillFocus(var Message: TWMKillFocus);
begin
  inherited;
  Invalidate;
end;

procedure TCWSHelpTabBar.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  SetHot(-1);
end;

{ TCWSHelpPageControl }

procedure TCWSHelpPageControl.SetChrome(AValue: TCWSHelpChrome);
var
  LPage: TTabSheet;
  LIndex: Integer;
begin
  if FChrome = AValue then
    Exit;
  FChrome := AValue;
  LPage := ActivePage;
  if FChrome <> nil then
    StyleElements := []
  else
    StyleElements := [seFont, seClient, seBorder];
  TabStop := FChrome = nil;
  // hidden tabs: the pages stay and are chosen through ActivePage
  for LIndex := 0 to PageCount - 1 do
    Pages[LIndex].TabVisible := FChrome = nil;
  ActivePage := LPage;
  Realign;
  Invalidate;
end;

procedure TCWSHelpPageControl.AdjustClientRect(var Rect: TRect);
begin
  if FChrome = nil then
    inherited
  else
    Rect := ClientRect;
end;

{ TCWSHelpTabSheet }

procedure TCWSHelpTabSheet.WMEraseBkgnd(var Message: TWMEraseBkgnd);
var
  LBrush: HBRUSH;
begin
  if (PageControl is TCWSHelpPageControl) and (TCWSHelpPageControl(PageControl).Chrome <> nil) then
  begin
    LBrush := CreateSolidBrush(ColorToRGB(TCWSHelpPageControl(PageControl).Chrome.Palette.Panel));
    FillRect(Message.DC, ClientRect, LBrush);
    DeleteObject(LBrush);
    Message.Result := 1;
  end
  else
    inherited;
end;

{ TCWSHelpTreeView }

constructor TCWSHelpTreeView.CreateFor(AOwner: TComponent; AOptions: TCWSHelpTreeOptions);
begin
  inherited Create(AOwner);
  FOptions := AOptions;
  ApplyOptions;
end;

destructor TCWSHelpTreeView.Destroy;
begin
  FreeAndNil(FBars);
  inherited;
end;

procedure TCWSHelpTreeView.SetChrome(AChrome: TCWSHelpChrome; ABarsClass: TCWSHelpScrollBarsClass);
var
  LBars: TCWSHelpScrollBars;
begin
  LBars := FBars;
  if (LBars <> nil) and ((AChrome = nil) or (LBars.ClassType <> ABarsClass)) then
  begin
    FBars := nil;
    LBars.Free;
  end;
  FHotNode := nil;
  if (AChrome = nil) and (FChrome = nil) then
    Exit;
  FChrome := AChrome;
  if FChrome = nil then
  begin
    StyleElements := [seFont, seClient, seBorder];
    ApplyHints;
    ParentFont := True;
    Color := clWindow;
    // no RecreateWnd, which would replace all node objects
    ApplySizes;
    Exit;
  end;
  if (FBars = nil) and (ABarsClass <> nil) then
    FBars := ABarsClass.CreateFor(Self, Self);
  StyleElements := [];
  ApplyHints;
  FChrome.SetFont(Font, False, FChrome.Palette.Text);
  Color := FChrome.Palette.Panel;
  ApplySizes;
end;

procedure TCWSHelpTreeView.ApplyOptions;
begin
  ShowButtons := FOptions.ShowExpandButtons;
  ApplyHints;
  ApplySizes;
  Invalidate;
end;

procedure TCWSHelpTreeView.ApplyHints;
begin
  if FChrome <> nil then
  begin
    ToolTips := False; // shown at the place of the native text; see HintShow
    ShowHint := FOptions.ShowHints;
  end
  else
  begin
    ToolTips := FOptions.ShowHints;
    ShowHint := False;
    ParentShowHint := True;
  end;
end;

/// <summary>Physical size of a logical one, for a tree with or without a chrome.</summary>
function TCWSHelpTreeView.Px(AValue: Integer): Integer;
begin
  Result := MulDiv(AValue, CurrentPPI, 96);
end;

function TCWSHelpTreeView.LevelIndent: Integer;
begin
  if FOptions.Indent > 0 then
    Result := Px(FOptions.Indent)
  else if FChrome <> nil then
    Result := FChrome.Px(FChrome.Metrics.TreeIndent)
  else
    Result := FNativeIndent;
end;

/// <summary>Row height, indent and scroll bar style of the native window. One in the
/// native look with the default sizes is left alone.</summary>
procedure TCWSHelpTreeView.ApplySizes;
var
  LHeight: Integer;
  LStyle, LNewStyle: NativeInt;
begin
  if not HandleAllocated or ((FChrome = nil) and (FOptions.Indent = 0) and
    (FOptions.RowHeight = 0) and not FOwnSizes) then
    Exit;
  if FNativeIndent = 0 then
    FNativeIndent := Indent;
  FOwnSizes := True;
  LHeight := -1; // the default
  if FOptions.RowHeight > 0 then
    LHeight := Px(FOptions.RowHeight)
  else if FChrome <> nil then
    LHeight := FChrome.Px(FChrome.Metrics.TreeRowHeight);
  if LHeight > 0 then
    LHeight := Max(2, LHeight and not 1); // the row height of the native control is even
  TreeView_SetItemHeight(Handle, LHeight);
  Indent := LevelIndent;
  LStyle := GetWindowLongPtr(Handle, GWL_STYLE);
  LNewStyle := LStyle and not TVS_NOHSCROLL;
  if FChrome <> nil then
    LNewStyle := LStyle or TVS_NOHSCROLL;
  if LNewStyle <> LStyle then
    SetWindowLongPtr(Handle, GWL_STYLE, LNewStyle);
  SetWindowPos(Handle, 0, 0, 0, 0, 0, SWP_FRAMECHANGED or SWP_NOMOVE or SWP_NOSIZE or
    SWP_NOZORDER or SWP_NOACTIVATE);
  // painted at once: a scroll bar that comes or goes has erased the rows
  RedrawWindow(Handle, nil, 0, RDW_INVALIDATE or RDW_ERASE or RDW_UPDATENOW);
end;

procedure TCWSHelpTreeView.ChangeScale(M, D: Integer; isDpiChange: Boolean);
begin
  inherited ChangeScale(M, D, isDpiChange);
  FNativeIndent := MulDiv(FNativeIndent, M, D);
  ApplySizes;
end;

function TCWSHelpTreeView.CanCollapse(Node: TTreeNode): Boolean;
begin
  Result := FOptions.ShowExpandButtons and inherited CanCollapse(Node);
end;

procedure TCWSHelpTreeView.Change(Node: TTreeNode);
begin
  // selecting the restored node is no choice of the user, and OnNodesRestored comes later
  if FCreatingWnd then
    Exit;
  FSelectionMoved := False;
  inherited Change(Node);
end;

procedure TCWSHelpTreeView.CreateWnd;
begin
  FHotNode := nil;
  FCreatingWnd := True;
  try
    inherited CreateWnd;
  finally
    FCreatingWnd := False;
  end;
  ApplySizes;
  if Assigned(FOnNodesRestored) then
    FOnNodesRestored(Self);
end;

procedure TCWSHelpTreeView.HostScrollInfo(AVertical: Boolean; out APosition, ARange,
  AViewport: Single);
var
  LInfo: TScrollInfo;
  LRow: Integer;
begin
  APosition := 0;
  ARange := 0;
  AViewport := ClientHeight;
  if not AVertical or not HandleAllocated then
    Exit;
  LInfo := Default(TScrollInfo);
  LInfo.cbSize := SizeOf(LInfo);
  LInfo.fMask := SIF_RANGE or SIF_PAGE or SIF_POS;
  if not GetScrollInfo(Handle, SB_VERT, LInfo) or (LInfo.nPage = 0) then
    Exit;
  LRow := TreeView_GetItemHeight(Handle);
  APosition := LInfo.nPos * LRow;
  ARange := Max(0, LInfo.nMax - LInfo.nMin + 1 - Integer(LInfo.nPage)) * LRow;
end;

procedure TCWSHelpTreeView.SetScrollPosition(AVertical: Boolean; APosition: Single);
var
  LRow, LSteps: Integer;
  LNode, LNext: TTreeNode;
begin
  if not AVertical or (Items.Count = 0) then
    Exit;
  LRow := Max(1, TreeView_GetItemHeight(Handle));
  LSteps := Max(0, Round(APosition / LRow));
  LNode := Items.GetFirstNode;
  while LSteps > 0 do
  begin
    LNext := LNode.GetNextVisible;
    if LNext = nil then
      Break;
    LNode := LNext;
    Dec(LSteps);
  end;
  if LNode = TopItem then
    Exit;
  SendMessage(Handle, WM_SETREDRAW, 0, 0);
  TopItem := LNode;
  SendMessage(Handle, WM_SETREDRAW, 1, 0);
  Invalidate;
end;

function TCWSHelpTreeView.ChevronRect(ANode: TTreeNode): TRect;
var
  LIndent: Integer;
begin
  Result := ANode.DisplayRect(False);
  LIndent := LevelIndent;
  Result.Left := FChrome.Px(FChrome.Metrics.TreeMargin) + ANode.Level * LIndent;
  // the button keeps its width with an indent of the options
  Result.Right := Result.Left + FChrome.Px(FChrome.Metrics.TreeIndent);
end;

function TCWSHelpTreeView.TextRect(ANode: TTreeNode): TRect;
begin
  Result := ChevronRect(ANode);
  Result.Left := Result.Right;
  Result.Right := ClientWidth - FChrome.Px(BarWidth) - FChrome.Px(RowTextGap);
end;

procedure TCWSHelpTreeView.SelectNodeFont(ACanvas: TCanvas; ANode: TTreeNode);
begin
  if (FDetailClass <> nil) and (ANode.Data <> nil) and (TObject(ANode.Data) is FDetailClass) then
    FChrome.SetFont(ACanvas.Font, True, FChrome.Palette.TextDim)
  else
    FChrome.SetFont(ACanvas.Font, False, FChrome.Palette.Text);
end;

procedure TCWSHelpTreeView.PaintNodes(ACanvas: TCanvas);
var
  LNode: TTreeNode;
  LRow, LRect: TRect;
  LText: string;
  LStates: TCWSHelpChromeStates;
begin
  ACanvas.Brush.Style := bsSolid;
  ACanvas.Brush.Color := FChrome.Palette.Panel;
  ACanvas.FillRect(ClientRect);
  ACanvas.Brush.Style := bsClear;
  LNode := TopItem;
  while LNode <> nil do
  begin
    LRow := LNode.DisplayRect(False);
    if LRow.Top >= ClientHeight then
      Break;
    LRow.Left := 0;
    LRow.Right := ClientWidth;
    LStates := [];
    if (LNode = FHotNode) and FOptions.HotTrack then
      Include(LStates, hcsHot);
    if LNode.Selected then
      Include(LStates, hcsSelected);
    FChrome.Painter.PaintRow(ACanvas, LRow, LStates);
    if LNode.HasChildren and FOptions.ShowExpandButtons then
      FChrome.Painter.PaintChevron(ACanvas, ChevronRect(LNode), LNode.Expanded);
    SelectNodeFont(ACanvas, LNode);
    LRect := TextRect(LNode);
    LText := LNode.Text;
    DrawText(ACanvas.Handle, PChar(LText), Length(LText), LRect,
      DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX or DT_END_ELLIPSIS);
    LNode := LNode.GetNextVisible;
  end;
  if FBars <> nil then
    FBars.Paint(ACanvas.Handle);
end;

procedure TCWSHelpTreeView.SetHotNode(ANode: TTreeNode);
begin
  if FHotNode <> ANode then
  begin
    FHotNode := ANode;
    Invalidate;
  end;
end;

/// <summary>The painted rows are wider than the native ones: a click on the painted
/// chevron expands, one anywhere else is passed on as a click on the text.</summary>
function TCWSHelpTreeView.MouseDownAt(var AMessage: TMessage): Boolean;
var
  LPoint: TPoint;
  LNode, LSelected: TTreeNode;
begin
  Result := False;
  LPoint := SmallPointToPoint(TWMMouse(AMessage).Pos);
  LNode := GetNodeAt(LPoint.X, LPoint.Y);
  if LNode = nil then
    Exit;
  if LNode.HasChildren and FOptions.ShowExpandButtons and
    ChevronRect(LNode).Contains(LPoint) then
  begin
    if CanFocus then
      SetFocus;
    // collapsing over the selection moves it here without OnChange: the topic stays
    LSelected := Selected;
    LNode.Expanded := not LNode.Expanded;
    if Selected <> LSelected then
      FSelectionMoved := True;
    Invalidate;
    AMessage.Result := 0;
    Exit(True);
  end;
  if FSelectionMoved and LNode.Selected then
    Change(LNode); // selected already, but it is not the topic that is shown
  TWMMouse(AMessage).XPos := Max(0, LNode.DisplayRect(True).Left + 2);
end;

procedure TCWSHelpTreeView.HintShow(AInfo: Vcl.Controls.PHintInfo);
var
  LNode: TTreeNode;
  LRect: TRect;
begin
  LNode := GetNodeAt(AInfo.CursorPos.X, AInfo.CursorPos.Y);
  AInfo.HintStr := '';
  if LNode = nil then
    Exit;
  LRect := TextRect(LNode);
  Canvas.Lock;
  try
    SelectNodeFont(Canvas, LNode);
    if Canvas.TextWidth(LNode.Text) > LRect.Width then
      AInfo.HintStr := LNode.Text;
  finally
    Canvas.Unlock;
  end;
  AInfo.CursorRect := LNode.DisplayRect(False);
end;

/// <summary>Native look: a click on the text of the selected node, which is no change for
/// the native control.</summary>
procedure TCWSHelpTreeView.ClickSelected(const APoint: TPoint);
var
  LNode: TTreeNode;
begin
  LNode := GetNodeAt(APoint.X, APoint.Y);
  if (LNode <> nil) and LNode.Selected and
    not (htOnButton in GetHitTestInfoAt(APoint.X, APoint.Y)) then
    Change(LNode);
end;

procedure TCWSHelpTreeView.WndProc(var Message: TMessage);
var
  LPosition, LRange, LViewport: Single;
  LPoint: TPoint;
  LMoved: Boolean;
begin
  if (FChrome = nil) or (csDestroying in ComponentState) then
  begin
    LMoved := FSelectionMoved and (Message.Msg = WM_LBUTTONDOWN);
    if LMoved then
      LPoint := SmallPointToPoint(TWMMouse(Message).Pos);
    inherited WndProc(Message);
    if LMoved and FSelectionMoved then
      ClickSelected(LPoint);
    Exit;
  end;
  if (FBars <> nil) and FBars.HandleMessage(Message) then
  begin
    if Message.Msg = WM_MOUSEMOVE then
      SetHotNode(nil);
    Exit;
  end;
  case Message.Msg of
    WM_ERASEBKGND:
      Message.Result := 1;
    WM_PAINT:
      PaintBuffered(Self, Message,
        procedure(ACanvas: TCanvas)
        begin
          PaintNodes(ACanvas);
        end);
    WM_NCCALCSIZE:
      begin
        if FBars <> nil then
          StripScrollBars(WindowHandle);
        inherited WndProc(Message);
      end;
    WM_SIZE:
      begin
        inherited WndProc(Message);
        Invalidate;
      end;
    WM_MOUSEMOVE:
      begin
        inherited WndProc(Message);
        SetHotNode(GetNodeAt(TWMMouse(Message).XPos, TWMMouse(Message).YPos));
      end;
    CM_MOUSELEAVE:
      begin
        inherited WndProc(Message);
        SetHotNode(nil);
      end;
    WM_LBUTTONDOWN, WM_LBUTTONDBLCLK:
      if not MouseDownAt(Message) then
      begin
        inherited WndProc(Message);
        Invalidate;
      end;
    WM_MOUSEWHEEL:
      begin
        // the native window scrolls by wheel only when it has native bars
        HostScrollInfo(True, LPosition, LRange, LViewport);
        SetScrollPosition(True, EnsureRange(LPosition +
          WheelRows(Message, TreeWheelRows, FWheelRest) * TreeView_GetItemHeight(Handle), 0, LRange));
        Message.Result := 1;
      end;
    WM_VSCROLL, WM_KEYDOWN:
      begin
        // no ScrollWindow: it would move the painted scroll bar along
        SendMessage(Handle, WM_SETREDRAW, 0, 0);
        try
          inherited WndProc(Message);
        finally
          if HandleAllocated then
            SendMessage(Handle, WM_SETREDRAW, 1, 0);
        end;
        FHotNode := nil;
        Invalidate;
      end;
    TVM_DELETEITEM:
      begin
        FHotNode := nil;
        inherited WndProc(Message);
      end;
    TVM_EXPAND, TVM_SELECTITEM, TVM_ENSUREVISIBLE:
      begin
        inherited WndProc(Message);
        Invalidate;
      end;
    CM_HINTSHOW:
      begin
        inherited WndProc(Message);
        HintShow(TCMHintShow(Message).HintInfo);
      end;
  else
    inherited WndProc(Message);
  end;
end;

{ TCWSHelpListBox }

constructor TCWSHelpListBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FHot := -1;
end;

destructor TCWSHelpListBox.Destroy;
begin
  FreeAndNil(FBars);
  inherited;
end;

procedure TCWSHelpListBox.SetChrome(AChrome: TCWSHelpChrome; ABarsClass: TCWSHelpScrollBarsClass);
var
  LBars: TCWSHelpScrollBars;
begin
  LBars := FBars;
  if (LBars <> nil) and ((AChrome = nil) or (LBars.ClassType <> ABarsClass)) then
  begin
    FBars := nil;
    LBars.Free;
  end;
  FHot := -1;
  if (AChrome = nil) and (FChrome = nil) then
    Exit;
  FChrome := AChrome;
  if FChrome = nil then
  begin
    StyleElements := [seFont, seClient, seBorder];
    ParentFont := True;
    Color := clWindow;
    RecreateWnd;
    Exit;
  end;
  if (FBars = nil) and (ABarsClass <> nil) then
    FBars := ABarsClass.CreateFor(Self, Self);
  StyleElements := [];
  FChrome.SetFont(Font, False, FChrome.Palette.Text);
  Color := FChrome.Palette.Panel;
  if HandleAllocated then
    SetWindowPos(Handle, 0, 0, 0, 0, 0, SWP_FRAMECHANGED or SWP_NOMOVE or SWP_NOSIZE or
      SWP_NOZORDER or SWP_NOACTIVATE);
  Invalidate;
end;

procedure TCWSHelpListBox.HostScrollInfo(AVertical: Boolean; out APosition, ARange,
  AViewport: Single);
begin
  APosition := 0;
  ARange := 0;
  AViewport := ClientHeight;
  if not AVertical or not HandleAllocated or (ItemHeight <= 0) then
    Exit;
  APosition := TopIndex * ItemHeight;
  ARange := Max(0, Count - ClientHeight div ItemHeight) * ItemHeight;
end;

procedure TCWSHelpListBox.SetScrollPosition(AVertical: Boolean; APosition: Single);
var
  LIndex: Integer;
begin
  if not AVertical or (ItemHeight <= 0) or (Count = 0) then
    Exit;
  LIndex := EnsureRange(Round(APosition / ItemHeight), 0, Count - 1);
  if LIndex = TopIndex then
    Exit;
  SendMessage(Handle, WM_SETREDRAW, 0, 0);
  TopIndex := LIndex;
  SendMessage(Handle, WM_SETREDRAW, 1, 0);
  Invalidate;
end;

procedure TCWSHelpListBox.InvalidateRow(AIndex: Integer);
var
  LRect: TRect;
begin
  if (AIndex >= 0) and (AIndex < Count) and HandleAllocated then
  begin
    LRect := ItemRect(AIndex);
    InvalidateRect(Handle, @LRect, False);
  end;
end;

procedure TCWSHelpListBox.SetHot(AValue: Integer);
begin
  if FHot <> AValue then
  begin
    InvalidateRow(FHot);
    FHot := AValue;
    InvalidateRow(FHot);
  end;
end;

procedure TCWSHelpListBox.PaintRows(ACanvas: TCanvas);
var
  LIndex: Integer;
  LRect: TRect;
  LStates: TCWSHelpChromeStates;
begin
  ACanvas.Brush.Style := bsSolid;
  ACanvas.Brush.Color := FChrome.Palette.Panel;
  ACanvas.FillRect(ClientRect);
  for LIndex := TopIndex to Count - 1 do
  begin
    LRect := ItemRect(LIndex);
    if LRect.Top >= ClientHeight then
      Break;
    LStates := [];
    if LIndex = FHot then
      Include(LStates, hcsHot);
    if LIndex = ItemIndex then
      Include(LStates, hcsSelected);
    if Assigned(FOnPaintRow) then
      FOnPaintRow(ACanvas, LIndex, LRect, LStates);
  end;
  if FBars <> nil then
    FBars.Paint(ACanvas.Handle);
end;

procedure TCWSHelpListBox.WndProc(var Message: TMessage);
var
  LPosition, LRange, LViewport: Single;
begin
  if (FChrome = nil) or (csDestroying in ComponentState) then
  begin
    inherited WndProc(Message);
    Exit;
  end;
  if (FBars <> nil) and FBars.HandleMessage(Message) then
  begin
    if Message.Msg = WM_MOUSEMOVE then
      SetHot(-1);
    Exit;
  end;
  case Message.Msg of
    WM_ERASEBKGND:
      Message.Result := 1;
    WM_PAINT:
      PaintBuffered(Self, Message,
        procedure(ACanvas: TCanvas)
        begin
          PaintRows(ACanvas);
        end);
    CN_DRAWITEM:
      begin
        // a list box paints a new selection at once, not in WM_PAINT
        Message.Result := 1;
        Invalidate;
      end;
    WM_NCCALCSIZE:
      begin
        if FBars <> nil then
          StripScrollBars(WindowHandle);
        inherited WndProc(Message);
      end;
    WM_SIZE:
      begin
        inherited WndProc(Message);
        Invalidate;
      end;
    WM_MOUSEMOVE:
      begin
        inherited WndProc(Message);
        SetHot(ItemAtPos(Point(TWMMouse(Message).XPos, TWMMouse(Message).YPos), True));
      end;
    CM_MOUSELEAVE:
      begin
        inherited WndProc(Message);
        SetHot(-1);
      end;
    WM_MOUSEWHEEL:
      begin
        // the native window scrolls by wheel only when it has native bars
        HostScrollInfo(True, LPosition, LRange, LViewport);
        SetScrollPosition(True, EnsureRange(LPosition +
          WheelRows(Message, ListWheelRows, FWheelRest) * ItemHeight, 0, LRange));
        Message.Result := 1;
      end;
    WM_VSCROLL, WM_KEYDOWN:
      begin
        // no ScrollWindow: it would move the painted scroll bar along
        SendMessage(Handle, WM_SETREDRAW, 0, 0);
        try
          inherited WndProc(Message);
        finally
          if HandleAllocated then
            SendMessage(Handle, WM_SETREDRAW, 1, 0);
        end;
        FHot := -1;
        Invalidate;
      end;
  else
    inherited WndProc(Message);
  end;
end;

end.
