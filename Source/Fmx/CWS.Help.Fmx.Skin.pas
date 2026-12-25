unit CWS.Help.Fmx.Skin;

{ Extension points for a different look of the FMX controls:

    TCWSHelpScrollBars   base class of a pair of scroll bars that lies over the
                         scrolled content (ScrollBarsClass of TCWSHelpViewer
                         and TCWSHelpContainer)
    ICWSHelpScrollHost   what such bars know about the control they scroll
    TCWSHelpChromePainter  base class of an object that paints the toolbar
                         buttons, tabs, edit frames and rows of the container,
                         gives their sizes and may supply the context menu of
                         the edits (ChromePainterClass of
                         TCWSHelpContainer)

  The help window is replaced through TCWSHelpManager.FormClass. The colours
  are set through TCWSHelpViewer.StyleSheet,
  TCWSHelpContainer.ChromePalette and TCWSHelpManager.OnApplyStyle. }

interface

uses
  System.Classes, System.Types, System.UITypes,
  FMX.Types, FMX.Controls, FMX.Graphics, FMX.Menus,
  CWS.Help.Core.Texts;

type
  /// <summary>A control scrolled by TCWSHelpScrollBars. All values are screen
  /// pixels (a zoomed viewer converts them), positions run from 0 to ARange.</summary>
  ICWSHelpScrollHost = interface
    ['{3C5E0B7A-61D2-4F0C-9B1E-7A2D4C8F5E16}']
    procedure GetScrollInfo(AVertical: Boolean; out APosition, ARange, AViewport: Single);
    /// <summary>Scrolls one axis at once (clamped); stops a running animation.</summary>
    procedure SetScrollPosition(AVertical: Boolean; APosition: Single);
  end;

  /// <summary>Transparent layer over a scrolled control that holds its scroll
  /// bars. The control reserves no room for them. Descendants create the bars
  /// and place them in ScrollChanged. Owned by the scrolled control or by the
  /// container around it.</summary>
  TCWSHelpScrollBars = class abstract(TControl)
  private
    FControl: TControl;
    FHost: ICWSHelpScrollHost;
  protected
    procedure MouseWheel(Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean); override;
    procedure Resize; override;
    property Host: ICWSHelpScrollHost read FHost;
  public
    /// <summary>AControl gets the wheel; AParent (AControl itself or a control
    /// of the same size around it) owns and shows the layer.</summary>
    constructor CreateFor(AControl, AParent: TControl; const AHost: ICWSHelpScrollHost); virtual;
    /// <summary>Called after the position, the range or the size changed.</summary>
    procedure ScrollChanged; virtual; abstract;
  end;

  TCWSHelpScrollBarsClass = class of TCWSHelpScrollBars;

  /// <summary>Buttons of the container toolbar.</summary>
  TCWSHelpChromeButton = (hcbBack, hcbForward, hcbHome, hcbPrevious, hcbNext);

  /// <summary>Text boxes of the container: find in topic, full-text search.</summary>
  TCWSHelpChromeEdit = (hceFind, hceSearch);

  TCWSHelpChromeState = (hcsHot, hcsPressed, hcsDisabled, hcsSelected, hcsFocused);
  TCWSHelpChromeStates = set of TCWSHelpChromeState;

  /// <summary>Sizes (logical pixels) and fonts of a painted chrome.</summary>
  TCWSHelpChromeMetrics = record
    /// <summary>Font of the tree, the edits and the result titles.</summary>
    FontFamily: string;
    FontSize: Single;
    /// <summary>Font of the breadcrumbs, the match count and the snippets.</summary>
    SmallFontFamily: string;
    SmallFontSize: Single;
    ButtonWidth: Single;
    /// <summary>Height of the toolbar buttons and of the edits.</summary>
    ControlHeight: Single;
    /// <summary>Room around the controls of the toolbar.</summary>
    ToolbarPadding: Single;
    TabBarHeight: Single;
    TreeRowHeight: Single;
    /// <summary>Left edge of the first tree level.</summary>
    TreeMargin: Single;
    /// <summary>Room between the frame of an edit and its text.</summary>
    EditPaddingLeft: Single;
    EditPaddingRight: Single;
    /// <summary>Selected text in the edits.</summary>
    EditSelection: TAlphaColor;
  end;

  /// <summary>Paints the parts of the container chrome in place of the built-in
  /// look. Mouse, keyboard and layout stay with the container. Created and owned
  /// by it; the colours of texts and surfaces still come from ChromePalette.
  /// AOpacity is the absolute opacity of the painted control.</summary>
  TCWSHelpChromePainter = class abstract
  public
    constructor Create; virtual;
    function Metrics: TCWSHelpChromeMetrics; virtual; abstract;
    function TabWidth(const AText: string): Single; virtual; abstract;
    procedure PaintButton(ACanvas: TCanvas; const ARect: TRectF; AButton: TCWSHelpChromeButton;
      AStates: TCWSHelpChromeStates; AOpacity: Single); virtual; abstract;
    procedure PaintTab(ACanvas: TCanvas; const ARect: TRectF; const AText: string;
      AStates: TCWSHelpChromeStates; AOpacity: Single); virtual; abstract;
    /// <summary>Frame of an edit; the text is painted by the edit itself.</summary>
    procedure PaintEdit(ACanvas: TCanvas; const ARect: TRectF; AEdit: TCWSHelpChromeEdit;
      AStates: TCWSHelpChromeStates; AOpacity: Single); virtual; abstract;
    /// <summary>Background of a tree item or a search result; ARect is the whole
    /// row between the edges of the panel.</summary>
    procedure PaintRow(ACanvas: TCanvas; const ARect: TRectF; AStates: TCWSHelpChromeStates;
      AOpacity: Single); virtual; abstract;
    /// <summary>Expand button of a tree item.</summary>
    procedure PaintChevron(ACanvas: TCanvas; const ARect: TRectF; AExpanded: Boolean;
      AOpacity: Single); virtual; abstract;
    /// <summary>Context menu for the present state of AEdit, made anew each time it
    /// opens and freed by the container. nil (default) = the menu of the container in
    /// the colours of ChromePalette.</summary>
    function CreateEditMenu(AEdit: TControl; ATexts: TCWSHelpTexts): TPopupMenu; virtual;
  end;

  TCWSHelpChromePainterClass = class of TCWSHelpChromePainter;

/// <summary>True for a colour that needs light text on it (transparent = False).</summary>
function CWSHelpIsDarkColor(AColor: TAlphaColor): Boolean;

implementation

uses
  CWS.Help.Core.Types;

type
  TControlAccess = class(TControl);

function CWSHelpIsDarkColor(AColor: TAlphaColor): Boolean;
begin
  Result := not CWSHelpIsNullColor(AColor) and
    (TAlphaColorRec(AColor).R * 0.299 + TAlphaColorRec(AColor).G * 0.587 +
    TAlphaColorRec(AColor).B * 0.114 < 127.5);
end;

{ TCWSHelpChromePainter }

constructor TCWSHelpChromePainter.Create;
begin
  inherited Create;
end;

function TCWSHelpChromePainter.CreateEditMenu(AEdit: TControl;
  ATexts: TCWSHelpTexts): TPopupMenu;
begin
  Result := nil;
end;

{ TCWSHelpScrollBars }

constructor TCWSHelpScrollBars.CreateFor(AControl, AParent: TControl;
  const AHost: ICWSHelpScrollHost);
begin
  inherited Create(AParent);
  FControl := AControl;
  FHost := AHost;
  Stored := False;
  Locked := True;
  HitTest := False;
  CanFocus := False;
  Align := TAlignLayout.Contents;
  Parent := AParent;
end;

procedure TCWSHelpScrollBars.MouseWheel(Shift: TShiftState; WheelDelta: Integer;
  var Handled: Boolean);
begin
  inherited;
  if not Handled then
    TControlAccess(FControl).MouseWheel(Shift, WheelDelta, Handled);
end;

procedure TCWSHelpScrollBars.Resize;
begin
  inherited;
  if ComponentState * [csLoading, csDestroying] = [] then
    ScrollChanged;
end;

end.
