unit CWS.Help.Vcl.Skin;

{ Extension points for a different look of the VCL controls. The names and the
  meaning are those of CWS.Help.Fmx.Skin:

    TCWSHelpScrollBars   base class of a pair of scroll bars that is painted over
                         the scrolled content (ScrollBarsClass of TCWSHelpViewer
                         and TCWSHelpContainer)
    ICWSHelpScrollHost   what such bars know about the control they scroll
    TCWSHelpChromePainter  base class of an object that paints the toolbar
                         buttons, tabs, edit frames and rows of the container,
                         gives their sizes and may supply the context menu of
                         the edits (ChromePainterClass of
                         TCWSHelpContainer)

  Differences from FMX: the bars are not a control but an object that takes part
  in the painting and in the messages of the scrolled window (a child window
  cannot be translucent), and the painter works in device pixels, so it knows
  the PPI of the container.

  The help window is replaced through TCWSHelpManager.FormClass. The colours
  are set through TCWSHelpViewer.StyleSheet,
  TCWSHelpContainer.ChromePalette and TCWSHelpManager.OnApplyStyle. }

interface

uses
  System.Types,
  Winapi.Windows, Winapi.Messages,
  Vcl.Controls, Vcl.Graphics, Vcl.StdCtrls, Vcl.Menus,
  CWS.Help.Core.Canvas, CWS.Help.Core.Texts;

type
  /// <summary>A control scrolled by TCWSHelpScrollBars. All values are client
  /// pixels (a zoomed viewer converts them), positions run from 0 to ARange.</summary>
  ICWSHelpScrollHost = interface
    ['{5B7F3A62-0C1D-4E58-A9B4-2D6E8F1C7A35}']
    procedure GetScrollInfo(AVertical: Boolean; out APosition, ARange, AViewport: Single);
    /// <summary>Scrolls one axis at once (clamped); stops a running animation.</summary>
    procedure SetScrollPosition(AVertical: Boolean; APosition: Single);
  end;

  /// <summary>Scroll bars over the content of a window. The control reserves no
  /// room for them. Created and owned by the scrolled control, which passes its
  /// messages to HandleMessage and calls Paint after its content.</summary>
  TCWSHelpScrollBars = class abstract
  private
    FControl: TWinControl;
    FHost: ICWSHelpScrollHost;
  protected
    property Control: TWinControl read FControl;
    property Host: ICWSHelpScrollHost read FHost;
  public
    constructor CreateFor(AControl: TWinControl; const AHost: ICWSHelpScrollHost); virtual;
    /// <summary>Called after the position, the range or the size changed.</summary>
    procedure ScrollChanged; virtual; abstract;
    /// <summary>Paints with the canvas of a Direct2D viewer (client pixels divided
    /// by ACanvas.Scale).</summary>
    procedure Paint(const ACanvas: ICWSHelpCanvas); overload; virtual; abstract;
    /// <summary>Paints on a device context in client pixels.</summary>
    procedure Paint(ADC: HDC); overload; virtual; abstract;
    /// <summary>Sees each message of the control first. True = handled, the control
    /// ignores it.</summary>
    function HandleMessage(var AMessage: TMessage): Boolean; virtual; abstract;
  end;

  TCWSHelpScrollBarsClass = class of TCWSHelpScrollBars;

  /// <summary>Buttons of the container toolbar (the last two are VCL only).</summary>
  TCWSHelpChromeButton = (hcbBack, hcbForward, hcbHome, hcbPrevious, hcbNext, hcbFindPrevious,
    hcbFindNext);

  /// <summary>Text boxes of the container: find in topic, full-text search.</summary>
  TCWSHelpChromeEdit = (hceFind, hceSearch);

  TCWSHelpChromeState = (hcsHot, hcsPressed, hcsDisabled, hcsSelected, hcsFocused);
  TCWSHelpChromeStates = set of TCWSHelpChromeState;

  /// <summary>Sizes (logical pixels, scaled by the container) and fonts of a painted
  /// chrome.</summary>
  TCWSHelpChromeMetrics = record
    /// <summary>Font of the tree, the edits and the result titles.</summary>
    FontFamily: string;
    FontSize: Single;
    /// <summary>Font of the breadcrumbs, the match count, the headings in the tree
    /// and the snippets.</summary>
    SmallFontFamily: string;
    SmallFontSize: Single;
    ButtonWidth: Single;
    /// <summary>Height of the toolbar buttons and of the edits.</summary>
    ControlHeight: Single;
    /// <summary>Room around the controls of the toolbar.</summary>
    ToolbarPadding: Single;
    TabBarHeight: Single;
    TreeRowHeight: Single;
    /// <summary>Left edge of the expand button of the first tree level.</summary>
    TreeMargin: Single;
    /// <summary>Width of an expand button and offset of each tree level.</summary>
    TreeIndent: Single;
    /// <summary>Height of a search result.</summary>
    ResultHeight: Single;
    /// <summary>Room between the frame of an edit and its text.</summary>
    EditPaddingLeft: Single;
    EditPaddingRight: Single;
  end;

  /// <summary>Paints the parts of the container chrome in place of the native look.
  /// Mouse, keyboard and layout stay with the container. Created and owned by it;
  /// the colours of texts and surfaces still come from ChromePalette. All
  /// rectangles are device pixels.</summary>
  TCWSHelpChromePainter = class abstract
  private
    FPPI: Integer;
  protected
    function Px(AValue: Single): Integer;
  public
    constructor Create; virtual;
    function Metrics: TCWSHelpChromeMetrics; virtual; abstract;
    /// <summary>Width of a tab in device pixels.</summary>
    function TabWidth(const AText: string): Integer; virtual; abstract;
    procedure PaintButton(ACanvas: TCanvas; const ARect: TRect; AButton: TCWSHelpChromeButton;
      AStates: TCWSHelpChromeStates); virtual; abstract;
    procedure PaintTab(ACanvas: TCanvas; const ARect: TRect; const AText: string;
      AStates: TCWSHelpChromeStates); virtual; abstract;
    /// <summary>Frame of an edit; the text is painted by the edit itself.</summary>
    procedure PaintEdit(ACanvas: TCanvas; const ARect: TRect; AEdit: TCWSHelpChromeEdit;
      AStates: TCWSHelpChromeStates); virtual; abstract;
    /// <summary>Colour inside the frame (a native edit is opaque).</summary>
    function EditColor(AStates: TCWSHelpChromeStates): TColor; virtual; abstract;
    /// <summary>Background of a tree item or a search result; ARect is the whole
    /// row between the edges of the panel.</summary>
    procedure PaintRow(ACanvas: TCanvas; const ARect: TRect;
      AStates: TCWSHelpChromeStates); virtual; abstract;
    /// <summary>Expand button of a tree item.</summary>
    procedure PaintChevron(ACanvas: TCanvas; const ARect: TRect; AExpanded: Boolean); virtual; abstract;
    /// <summary>Context menu for the present state of AEdit, made anew each time it
    /// opens and freed by the container. nil (default) = the menu of the container in
    /// the colours of ChromePalette.</summary>
    function CreateEditMenu(AEdit: TCustomEdit; ATexts: TCWSHelpTexts): TPopupMenu; virtual;
    /// <summary>Pixels per inch of the container; set by it.</summary>
    property PPI: Integer read FPPI write FPPI;
  end;

  TCWSHelpChromePainterClass = class of TCWSHelpChromePainter;

implementation

{ TCWSHelpScrollBars }

constructor TCWSHelpScrollBars.CreateFor(AControl: TWinControl; const AHost: ICWSHelpScrollHost);
begin
  inherited Create;
  FControl := AControl;
  FHost := AHost;
end;

{ TCWSHelpChromePainter }

constructor TCWSHelpChromePainter.Create;
begin
  inherited Create;
  FPPI := 96;
end;

function TCWSHelpChromePainter.CreateEditMenu(AEdit: TCustomEdit;
  ATexts: TCWSHelpTexts): TPopupMenu;
begin
  Result := nil;
end;

function TCWSHelpChromePainter.Px(AValue: Single): Integer;
begin
  Result := Round(AValue * FPPI / 96);
end;

end.
