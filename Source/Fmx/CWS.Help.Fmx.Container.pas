unit CWS.Help.Fmx.Container;

{ Composite help control: toolbar (back / forward / home, previous / next topic,
  in-topic find), breadcrumbs, a left panel with the table of contents (tree)
  and full-text search, a splitter and the viewer.

  Content comes from (first one that is set wins):
    Project       an external TCWSHelpProject (not owned - set Project := nil
                  or free the container before freeing the project)
    ResourceName  zip archive linked as RCDATA resource (owned project)
    ContentPath   folder or .zip file (owned project); ContentFolder is an
                  alias kept for compatibility

  In the form designer ContentPath is shown as well (tree and home topic). The
  content is read and closed again, nothing is written or kept open. Errors,
  ResourceName (which exists at run time only) and an empty container show a text.

  The chrome (toolbar, tabs, tree, search box and results) is painted with
  its own palette and follows the style sheet of the viewer (ChromeTheme). A
  ChromePainterClass (CWS.Help.Fmx.Skin) replaces how its parts are drawn. }

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes,
  System.Generics.Collections,
  FMX.Types, FMX.Graphics, FMX.Controls, FMX.StdCtrls, FMX.Edit, FMX.TreeView, FMX.Layouts,
  FMX.Objects, FMX.TextLayout, FMX.Menus,
  CWS.Help.Core.Types, CWS.Help.Core.Document, CWS.Help.Core.Layout,
  CWS.Help.Core.Project, CWS.Help.Core.Search, CWS.Help.Core.Viewer, CWS.Help.Core.Texts,
  CWS.Help.Fmx.Canvas, CWS.Help.Fmx.Viewer, CWS.Help.Fmx.Skin;

const
  /// <summary>Default OutlineWidth.</summary>
  CWSHelpDefaultOutlineWidth = 260;

type
  /// <summary>Colour scheme of the container chrome. Auto follows the
  /// background colour of the viewer style sheet (dark background = dark);
  /// Custom keeps the colours assigned to ChromePalette.</summary>
  TCWSHelpChromeTheme = (cctAuto, cctLight, cctDark, cctCustom);

  /// <summary>Colours of the container chrome. A transparent Panel shows the
  /// form behind the toolbar and the left panel.</summary>
  TCWSHelpChromePalette = record
    Panel: TAlphaColor;
    InputBack: TAlphaColor;
    Text: TAlphaColor;
    TextDim: TAlphaColor;
    Border: TAlphaColor;
    Hover: TAlphaColor;
    Pressed: TAlphaColor;
    Selected: TAlphaColor;
    Accent: TAlphaColor;
  end;

  /// <summary>Styled controls that report when their style was (re)applied, so the
  /// container can recolour style parts (see TCWSHelpContainer.ApplyChrome).</summary>
  TCWSHelpStyledTreeView = class(TTreeView)
  private
    FOnStyled: TNotifyEvent;
    FOptions: TCWSHelpTreeOptions;
    FHintItem: TTreeViewItem;
    FClicking: Boolean;
    FSelectionMoved: Boolean;
    procedure UpdateHint;
  protected
    procedure ApplyStyle; override;
    procedure DoMouseLeave; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
  public
    /// <summary>AOptions stays with the owner of the tree.</summary>
    constructor CreateFor(AOwner: TComponent; AOptions: TCWSHelpTreeOptions);
    /// <summary>Scrolls as little as possible until the row of AItem is visible.</summary>
    procedure ScrollToItem(AItem: TTreeViewItem);
    /// <summary>The selection is changed by the mouse, not by a key or by code.</summary>
    property Clicking: Boolean read FClicking;
    /// <summary>The topic changed without the tree: a click on the selected item is a
    /// choice, as a click on another one (OnChange fires).</summary>
    property SelectionMoved: Boolean read FSelectionMoved write FSelectionMoved;
    property OnStyled: TNotifyEvent read FOnStyled write FOnStyled;
  end;

  /// <summary>A topic (TagObject) or a heading of it (AnchorId).</summary>
  TCWSHelpStyledTreeItem = class(TTreeViewItem)
  private
    FOnStyled: TNotifyEvent;
    FOptions: TCWSHelpTreeOptions;
    FAnchorId: string;
    FSelRect: TRectangle;
    FButton: TControl;
    FPainter: TCWSHelpChromePainter;
    FHot: Boolean;
    function RowRect: TRectF;
    procedure SetHot(AValue: Boolean);
  protected
    procedure SetIsExpanded(const AValue: Boolean); override;
    procedure ApplyStyle; override;
    procedure FreeStyle; override;
    procedure Paint; override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
  public
    constructor CreateFor(AOwner: TComponent; AOptions: TCWSHelpTreeOptions);
    function PointInObject(X, Y: Single): Boolean; override;
    /// <summary>Expand button and offset of the children of the options.</summary>
    procedure ApplyOptions;
    /// <summary>Shows the state of IsExpanded in the button. The tree does not do it for
    /// an item that got its first children after the change.</summary>
    procedure RefreshButton;
    /// <summary>The end of the text is outside of the tree.</summary>
    function IsCutOff: Boolean;
    /// <summary>Anchor of a heading; '' = the item is a topic.</summary>
    property AnchorId: string read FAnchorId write FAnchorId;
    /// <summary>Paints the row and the expand button (nil = the style does).</summary>
    property Painter: TCWSHelpChromePainter read FPainter write FPainter;
    /// <summary>Selection background drawn by the container (owned by the style).</summary>
    property SelRect: TRectangle read FSelRect write FSelRect;
    property OnStyled: TNotifyEvent read FOnStyled write FOnStyled;
  end;

  TCWSHelpEditMenuEvent = procedure(AEdit: TEdit; const AScreenPos: TPointF) of object;

  TCWSHelpStyledEdit = class(TEdit)
  private
    FOnStyled: TNotifyEvent;
    FOnStateChange: TNotifyEvent;
    FOnMenu: TCWSHelpEditMenuEvent;
    procedure StateChange;
  protected
    function ShowContextMenu(const ScreenPosition: TPointF): Boolean; override;
    procedure DialogKey(var Key: Word; Shift: TShiftState); override;
    procedure ApplyStyle; override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
  public
    property OnStyled: TNotifyEvent read FOnStyled write FOnStyled;
    /// <summary>The focus or the pointer entered or left the edit.</summary>
    property OnStateChange: TNotifyEvent read FOnStateChange write FOnStateChange;
    /// <summary>Opens the context menu, unless the application assigned a PopupMenu.</summary>
    property OnMenu: TCWSHelpEditMenuEvent read FOnMenu write FOnMenu;
  end;

  /// <summary>Frame around an edit of the container.</summary>
  TCWSHelpEditHost = class(TRectangle)
  private
    FKind: TCWSHelpChromeEdit;
    FEdit: TCWSHelpStyledEdit;
    FPainter: TCWSHelpChromePainter;
    procedure SetPainter(const AValue: TCWSHelpChromePainter);
    procedure EditStateChange(Sender: TObject);
  protected
    procedure Paint; override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
  public
    property Kind: TCWSHelpChromeEdit read FKind write FKind;
    property Edit: TCWSHelpStyledEdit read FEdit;
    property Painter: TCWSHelpChromePainter read FPainter write SetPainter;
  end;

  /// <summary>Flat toolbar / tab button painted with the chrome palette.</summary>
  TCWSHelpFlatButton = class(TControl)
  private
    FKind: TCWSHelpChromeButton;
    FPainter: TCWSHelpChromePainter;
    FText: string;
    FPalette: TCWSHelpChromePalette;
    FActive: Boolean;
    FUnderline: Boolean;
    FHot: Boolean;
    FDown: Boolean;
    procedure SetText(const AValue: string);
    procedure SetActive(const AValue: Boolean);
    procedure SetPalette(const AValue: TCWSHelpChromePalette);
    procedure SetPainter(const AValue: TCWSHelpChromePainter);
    procedure UpdateCursor;
  protected
    procedure Paint; override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure EnabledChanged; override;
  public
    constructor Create(AOwner: TComponent); override;
    property Text: string read FText write SetText;
    property Palette: TCWSHelpChromePalette read FPalette write SetPalette;
    property Kind: TCWSHelpChromeButton read FKind write FKind;
    /// <summary>Paints the button in place of the built-in look; may show Kind as
    /// an icon only.</summary>
    property Painter: TCWSHelpChromePainter read FPainter write SetPainter;
    /// <summary>Tab style: bold text with an accent underline.</summary>
    property Underline: Boolean read FUnderline write FUnderline;
    property Active: Boolean read FActive write SetActive;
  end;

  /// <summary>Vertical splitter resizing a left-aligned Target; painted with the
  /// chrome palette (the styled TSplitter is always light).</summary>
  TCWSHelpSplitter = class(TControl)
  private
    FTarget: TControl;
    FColor: TAlphaColor;
    FDragging: Boolean;
    FDownX: Single;
    FDownWidth: Single;
    FSlim: Boolean;
    FBackColor: TAlphaColor;
    procedure SetColor(const AValue: TAlphaColor);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
  public
    constructor Create(AOwner: TComponent); override;
    property Target: TControl read FTarget write FTarget;
    property Color: TAlphaColor read FColor write SetColor;
    /// <summary>Paints only a line at the right edge, over BackColor.</summary>
    property Slim: Boolean read FSlim write FSlim;
    property BackColor: TAlphaColor read FBackColor write FBackColor;
  end;

  /// <summary>One full-text search hit: title, heading and a snippet with
  /// emphasised matches.</summary>
  TCWSHelpResultItem = class(TControl)
  private
    FPalette: TCWSHelpChromePalette;
    FTitle: string;
    FHeading: string;
    FSnippet: string;
    FMatches: TArray<TCWSHelpSearchMatch>;
    FResultIndex: Integer;
    FSelected: Boolean;
    FHot: Boolean;
    FTextInset: Single;
    FPainter: TCWSHelpChromePainter;
    procedure SetSelected(const AValue: Boolean);
    procedure SetPalette(const AValue: TCWSHelpChromePalette);
    procedure SetPainter(const AValue: TCWSHelpChromePainter);
    procedure DrawText(const ARect: TRectF; const AText: string; ABold: Boolean;
      AColor: TAlphaColor; const AFamily: string; ASize: Single;
      const AMatches: TArray<TCWSHelpSearchMatch>);
  protected
    procedure Paint; override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Fill(const AResult: TCWSHelpSearchResult; AIndex: Integer);
    property Palette: TCWSHelpChromePalette read FPalette write SetPalette;
    property Painter: TCWSHelpChromePainter read FPainter write SetPainter;
    property ResultIndex: Integer read FResultIndex;
    /// <summary>Extra room right of the text (for scroll bars over it).</summary>
    property TextInset: Single read FTextInset write FTextInset;
    property Selected: Boolean read FSelected write SetSelected;
  end;

  TCWSHelpContainer = class(TControl)
  private type
    THistoryEntry = record
      Topic: TCWSHelpTopic;
      Anchor: string;
      ScrollY: Single;
    end;
  private
    FToolbar: TRectangle;
    FCrumbBar: TRectangle;
    FCrumbLabel: TLabel;
    FBackButton: TCWSHelpFlatButton;
    FForwardButton: TCWSHelpFlatButton;
    FHomeButton: TCWSHelpFlatButton;
    FPrevButton: TCWSHelpFlatButton;
    FNextButton: TCWSHelpFlatButton;
    FFindHost: TCWSHelpEditHost;
    FFindEdit: TCWSHelpStyledEdit;
    FCountLabel: TLabel;
    FLeftPanel: TRectangle;
    FTabBar: TRectangle;
    FTabContentsButton: TCWSHelpFlatButton;
    FTabSearchButton: TCWSHelpFlatButton;
    FTabs: TLayout;
    FTabContents: TLayout;
    FTabSearch: TLayout;
    FTree: TCWSHelpStyledTreeView;
    FSearchHost: TCWSHelpEditHost;
    FSearchBar: TLayout;
    FSearchEdit: TCWSHelpStyledEdit;
    FResultsInfo: TLabel;
    FResultsPane: TLayout;
    FResultsBox: TVertScrollBox;
    FChromePainterClass: TCWSHelpChromePainterClass;
    FPainter: TCWSHelpChromePainter;
    FScrollBarsClass: TCWSHelpScrollBarsClass;
    FTreeBars: TCWSHelpScrollBars;
    FResultsBars: TCWSHelpScrollBars;
    FSearchTimer: TTimer;
    FSplitter: TCWSHelpSplitter;
    FViewer: TCWSHelpViewer;
    FExternalProject: TCWSHelpProject;
    FOwnedProject: TCWSHelpProject;
    FActive: TCWSHelpProject;
    FSearchIndex: TCWSHelpSearchIndex;
    FContentPath: string;
    FResourceName: string;
    FHomeTopic: string;
    FShowOutline: Boolean;
    FShowToolbar: Boolean;
    FChromeTheme: TCWSHelpChromeTheme;
    FPalette: TCWSHelpChromePalette;
    FDark: Boolean;
    FHistory: TList<THistoryEntry>;
    FHistoryIndex: Integer;
    FCurrentTopic: TCWSHelpTopic;
    FTreeItems: TDictionary<TCWSHelpTopic, TCWSHelpStyledTreeItem>;
    FHeadingItems: TList<TCWSHelpStyledTreeItem>;
    FTexts: TCWSHelpTexts;
    FEditMenu: TPopupMenu;
    /// <summary>The page in place of a topic, to show it again in another language.</summary>
    FPage: TCWSHelpPage;
    FPageArgument: string;
    FShowingPage: Boolean;
    FTreeOptions: TCWSHelpTreeOptions;
    FAppliedOptions: TCWSHelpTreeOptions;
    /// <summary>Topic of the tree: selected and with its headings below it. The current
    /// topic, unless SyncSelection is off.</summary>
    FTreeTopic: TCWSHelpTopic;
    FTreeChoice: Boolean;
    FKeepTree: Boolean;
    FSyncing: Boolean;
    FResults: TArray<TCWSHelpSearchResult>;
    FResultRows: TList<TCWSHelpResultItem>;
    FOnLinkClick: TCWSHelpLinkClickEvent;
    FOnTopicLink: TCWSHelpContainerTopicLinkEvent;
    FOnAppLink: TCWSHelpAppLinkEvent;
    FOnResolveImage: TCWSHelpResolveImageEvent;
    FOnTopicChange: TCWSHelpTopicChangeEvent;
    FOnTextsChange: TNotifyEvent;
    function NewButton(AKind: TCWSHelpChromeButton; AHandler: TNotifyEvent): TCWSHelpFlatButton;
    function NewEdit(AHost: TCWSHelpEditHost): TCWSHelpStyledEdit;
    procedure EditMenu(AEdit: TEdit; const AScreenPos: TPointF);
    function NewLabel(AParent: TFmxObject; AAlign: TAlignLayout; AWidth: Single): TLabel;
    procedure SetProject(const AValue: TCWSHelpProject);
    procedure SetContentPath(const AValue: string);
    procedure SetResourceName(const AValue: string);
    procedure SetHomeTopic(const AValue: string);
    procedure SetShowOutline(const AValue: Boolean);
    procedure SetShowToolbar(const AValue: Boolean);
    procedure SetTreeOptions(const AValue: TCWSHelpTreeOptions);
    procedure SetTexts(const AValue: TCWSHelpTexts);
    procedure TextsChange(Sender: TObject);
    procedure ApplyTexts;
    function GetOutlineWidth: Integer;
    procedure SetOutlineWidth(const AValue: Integer);
    procedure SetChromeTheme(const AValue: TCWSHelpChromeTheme);
    procedure SetChromePalette(const AValue: TCWSHelpChromePalette);
    procedure SetScrollBarsClass(AValue: TCWSHelpScrollBarsClass);
    procedure SetChromePainterClass(AValue: TCWSHelpChromePainterClass);
    function ChromeMetrics: TCWSHelpChromeMetrics;
    procedure ApplyChromeMetrics;
    procedure LayoutButtons;
    procedure LayoutFind(Sender: TObject);
    procedure ApplyFont(const ASettings: ITextSettings; ASmall: Boolean);
    function OverlayInset: Single;
    procedure BoxViewportChange(Sender: TObject; const AOldPosition, ANewPosition: TPointF;
      const AContentSizeChanged: Boolean);
    function GetCurrentTopicId: string;
    function GetOwnsProject: Boolean;
    procedure ReleaseProject;
    procedure ActivateProject;
    procedure OpenHome;
    procedure ProjectChanged(Sender: TObject);
    function AllTreeItems: TArray<TCWSHelpStyledTreeItem>;
    function NewTreeItem(const AText: string): TCWSHelpStyledTreeItem;
    procedure BuildTree;
    procedure AddTreeItems(AParent: TFmxObject; ATopic: TCWSHelpTopic);
    procedure BeginTreeUpdate;
    procedure RemoveHeadings;
    procedure AddHeadings;
    procedure RefreshHeadings;
    procedure ExpandTree;
    procedure ExpandTopic;
    procedure SyncTree;
    procedure ApplyTreeMetrics;
    procedure TreeOptionsChange(Sender: TObject);
    function Navigate(ATopic: TCWSHelpTopic; const AAnchor: string): Boolean;
    procedure SaveScrollPosition;
    procedure PushHistory(ATopic: TCWSHelpTopic; const AAnchor: string);
    procedure SetFindText(const AText: string);
    procedure UpdateButtons;
    procedure UpdateCount;
    procedure UpdateResultsInfo;
    procedure UpdateBreadcrumbs;
    procedure ShowPage(APage: TCWSHelpPage; const AArgument: string = '');
    procedure ShowEmptyPage;
    procedure OpenResult(AIndex: Integer);
    procedure RunSearch;
    procedure ClearResults;
    procedure ApplyChrome;
    function ResolveDark: Boolean;
    procedure ApplyEditStyle(AEdit: TEdit);
    procedure ApplyTreeItemColors(AItem: TCWSHelpStyledTreeItem);
    procedure TreeApplyStyle(Sender: TObject);
    procedure ItemApplyStyle(Sender: TObject);
    procedure UpdateSelection;
    procedure ColorPaths(AObject: TFmxObject);
    procedure EditApplyStyle(Sender: TObject);
    procedure BackClick(Sender: TObject);
    procedure ForwardClick(Sender: TObject);
    procedure HomeClick(Sender: TObject);
    procedure PrevClick(Sender: TObject);
    procedure NextClick(Sender: TObject);
    procedure TabContentsClick(Sender: TObject);
    procedure TabSearchClick(Sender: TObject);
    procedure FindChange(Sender: TObject);
    procedure FindKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    procedure SearchChange(Sender: TObject);
    procedure SearchKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    procedure SearchTimerTick(Sender: TObject);
    procedure ResultClick(Sender: TObject);
    procedure TreeChange(Sender: TObject);
    procedure ViewerLinkClick(Sender: TObject; const ATarget: TCWSHelpLinkTarget;
      var AHandled: Boolean);
    procedure ViewerTopicLink(Sender: TObject; const ATopic, AAnchor: string);
    procedure ViewerAppLink(Sender: TObject; const AAction: string; AParams: TStrings);
    procedure ViewerResolveImage(Sender: TObject; const ASource: string;
      var AFileName: string; var AStream: TStream);
    function DoTopicLink(const ATopic, AAnchor: string): Boolean;
    procedure ViewerDocumentChange(Sender: TObject);
    procedure ViewerStyleSheetChanged(Sender: TObject);
    procedure ViewerKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
  protected
    procedure Loaded; override;
    procedure DoTopicChange(const ATopic: string); virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>(Re)creates the owned project from ResourceName / ContentPath
    /// (or takes Project) and opens the home topic. Called automatically.</summary>
    procedure Reload;
    /// <summary>Rebuilds tree and search after the content of an EXTERNAL
    /// project changed (Load / Reindex) and opens the home topic.</summary>
    procedure RefreshProject;
    /// <summary>Opens a topic by reference ("id", "id#anchor", "topic:id#anchor",
    /// file name) and optionally scrolls to AAnchor. Returns False when it does
    /// not exist (an error page is shown).</summary>
    function GoTopic(const ATopic: string; const AAnchor: string = ''): Boolean; overload;
    /// <summary>Opens ATopic (a grouping node opens its first content topic).</summary>
    function GoTopic(ATopic: TCWSHelpTopic; const AAnchor: string = ''): Boolean; overload;
    function GoHome: Boolean;
    function GoBack: Boolean;
    function GoForward: Boolean;
    function GoPreviousTopic: Boolean;
    function GoNextTopic: Boolean;
    function CanGoBack: Boolean;
    function CanGoForward: Boolean;
    /// <summary>Opens the topic that declares the help context.</summary>
    function GoContext(AContext: Integer): Boolean;
    /// <summary>Opens the first topic (in reading order) that declares the keyword.</summary>
    function GoKeyword(const AKeyword: string): Boolean;
    /// <summary>Moves the focus to the in-topic find box.</summary>
    procedure FocusSearch;
    /// <summary>Activates the "Search" tab, optionally runs a query.</summary>
    procedure ShowSearchTab(const AText: string = '');
    /// <summary>Activates the "Contents" tab.</summary>
    procedure ShowContentsTab;
    /// <summary>Opens search result AIndex (0-based) as if it was clicked.</summary>
    procedure OpenSearchResult(AIndex: Integer);
    function SearchResultCount: Integer;
    procedure ClearHistory;
    /// <summary>Project in use (external, owned or nil). Assign an external
    /// project; set it to nil before freeing that project.</summary>
    property Project: TCWSHelpProject read FActive write SetProject;
    /// <summary>True when the project was created by the container (ContentPath
    /// or ResourceName) and is freed by it.</summary>
    property OwnsProject: Boolean read GetOwnsProject;
    /// <summary>Id of the current topic ('' when none is shown).</summary>
    property CurrentTopic: string read GetCurrentTopicId;
    property Topic: TCWSHelpTopic read FCurrentTopic;
    /// <summary>The colours in use. Assigning them sets ChromeTheme to cctCustom.</summary>
    property ChromePalette: TCWSHelpChromePalette read FPalette write SetChromePalette;
    /// <summary>Own scroll bars over the viewer, the contents tree and the search
    /// results; nil (default) = FMX scroll bars.</summary>
    property ScrollBarsClass: TCWSHelpScrollBarsClass read FScrollBarsClass write SetScrollBarsClass;
    /// <summary>Another look of the toolbar, the tabs, the edits and the rows; nil
    /// (default) = the built-in one.</summary>
    property ChromePainterClass: TCWSHelpChromePainterClass read FChromePainterClass
      write SetChromePainterClass;
    /// <summary>The painter in use (nil without ChromePainterClass). Assign
    /// ChromePalette after changing its colours: that repaints the chrome.</summary>
    property ChromePainter: TCWSHelpChromePainter read FPainter;
    /// <summary>Fires after a change of Texts was applied (used by the help window).</summary>
    property OnTextsChange: TNotifyEvent read FOnTextsChange write FOnTextsChange;
  published
    property Align;
    property Anchors;
    property ClipChildren;
    property ClipParent;
    property Enabled;
    property Locked;
    property Height;
    property Hint;
    property HitTest;
    property Padding;
    property Opacity;
    property Margins;
    property PopupMenu;
    property Position;
    property RotationAngle;
    property RotationCenter;
    property Scale;
    property Size;
    property TouchTargetExpansion;
    property Visible;
    property Width;
    property ParentShowHint;
    property ShowHint;
    property TabOrder;
    property TabStop;
    property OnPainting;
    property OnPaint;
    property OnResize;
    property OnResized;
    property OnClick;
    property OnDblClick;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    property OnMouseWheel;
    property OnMouseEnter;
    property OnMouseLeave;
    property Viewer: TCWSHelpViewer read FViewer;
    /// <summary>Folder or .zip file with the help content (help.json or *.md), also
    /// shown in the form designer;
    /// the container creates and owns the project.</summary>
    property ContentPath: string read FContentPath write SetContentPath;
    /// <summary>Alias of ContentPath.</summary>
    property ContentFolder: string read FContentPath write SetContentPath stored False;
    /// <summary>Name of an RCDATA resource holding the help content as a zip.</summary>
    property ResourceName: string read FResourceName write SetResourceName;
    /// <summary>Topic id opened by GoHome; '' = home topic of the project.</summary>
    property HomeTopic: string read FHomeTopic write SetHomeTopic;
    /// <summary>Shows the left panel (Contents / Search tabs).</summary>
    property ShowOutline: Boolean read FShowOutline write SetShowOutline default True;
    /// <summary>Shows the toolbar and the breadcrumbs below it.</summary>
    property ShowToolbar: Boolean read FShowToolbar write SetShowToolbar default True;
    property OutlineWidth: Integer read GetOutlineWidth write SetOutlineWidth
      default CWSHelpDefaultOutlineWidth;
    /// <summary>What the contents tree shows and does.</summary>
    property TreeOptions: TCWSHelpTreeOptions read FTreeOptions write SetTreeOptions;
    /// <summary>Language of the captions, prompts and messages, and own texts.</summary>
    property Texts: TCWSHelpTexts read FTexts write SetTexts;
    property ChromeTheme: TCWSHelpChromeTheme read FChromeTheme write SetChromeTheme default cctAuto;
    property OnLinkClick: TCWSHelpLinkClickEvent read FOnLinkClick write FOnLinkClick;
    /// <summary>Fires before the container follows a link to a topic ("topic:id" or
    /// a relative link to a topic file); set AHandled to take over.</summary>
    property OnTopicLink: TCWSHelpContainerTopicLinkEvent read FOnTopicLink write FOnTopicLink;
    property OnAppLink: TCWSHelpAppLinkEvent read FOnAppLink write FOnAppLink;
    /// <summary>Supplies an image as file name or stream (the viewer frees the
    /// stream, see TCWSHelpResolveImageEvent).</summary>
    property OnResolveImage: TCWSHelpResolveImageEvent read FOnResolveImage write FOnResolveImage;
    /// <summary>Fires after every topic that was opened.</summary>
    property OnTopicChange: TCWSHelpTopicChangeEvent read FOnTopicChange write FOnTopicChange;
  end;

implementation

uses
  System.Math, System.StrUtils, System.IOUtils, FMX.Forms, FMX.Ani, CWS.Help.Core.Content,
  CWS.Help.Fmx.EditMenu;

type
  TStyledAccess = class(TStyledControl);

  /// <summary>ICWSHelpScrollHost of an FMX scroll box (owned by the scroll bars).</summary>
  TScrollBoxHost = class(TInterfacedObject, ICWSHelpScrollHost)
  private
    FBox: TCustomScrollBox;
    procedure GetScrollInfo(AVertical: Boolean; out APosition, ARange, AViewport: Single);
    procedure SetScrollPosition(AVertical: Boolean; APosition: Single);
  public
    constructor Create(ABox: TCustomScrollBox);
  end;

const
  EmptyContainerHint = 'Set **ContentPath** to a folder or a `.zip` file with the help.' + sLineBreak +
    sLineBreak + '*This hint is shown in the designer only.*';
  /// <summary>Headings in the tree of the built-in look.</summary>
  HeadingFontSize = 11;
  OverlayBarWidth = 16; // room for scroll bars over the tree and the results
  ToolbarHeight = 36;
  ToolbarPadding = 4;
  TabBarHeight = 30;
  // the built-in look: least widths, longer texts get more
  TabWidth = 100;
  TabPadding = 12;
  WideButtonWidth = 62;
  ButtonWidth = 52;
  ButtonPadding = 7;
  ButtonFontSize = 12;
  FindWidth = 190;
  MinFindWidth = 80;
  CountWidth = 70;
  ButtonGap = 2;
  HomeGap = 10; // right of the Home button
  FindGap = 6;
  SearchBarPadding: TRectF = (Left: 8; Top: 8; Right: 8; Bottom: 4);
  SearchEditHeight = 28;
  EditMargin = 4;
  ResultHeight = 92;
  MaxResults = 100;

function LightPalette: TCWSHelpChromePalette;
begin
  Result.Panel := $FFF3F3F3;
  Result.InputBack := $FFFFFFFF;
  Result.Text := $FF1F1F1F;
  Result.TextDim := $FF6B6B6B;
  Result.Border := $FFD4D4D4;
  Result.Hover := $FFE3E3E3;
  Result.Pressed := $FFD2D2D2;
  Result.Selected := $FFCCE4F7;
  Result.Accent := $FF0067C0;
end;

function DarkPalette: TCWSHelpChromePalette;
begin
  Result.Panel := $FF2B2B2B;
  Result.InputBack := $FF1E1E1E;
  Result.Text := $FFE6E6E6;
  Result.TextDim := $FF9A9A9A;
  Result.Border := $FF454545;
  Result.Hover := $FF3A3A3A;
  Result.Pressed := $FF4A4A4A;
  Result.Selected := $FF0B4F7D;
  Result.Accent := $FF4CC2FF;
end;

/// <summary>The FMX default font. The font of a canvas keeps what the control painted
/// before has set (a symbol font, for example), so it must be assigned each time.</summary>
function DefaultFontFamily: string;
var
  LFont: TFont;
begin
  LFont := TFont.Create;
  try
    Result := LFont.Family;
  finally
    LFont.Free;
  end;
end;

function TextWidth(const AText, AFamily: string; ASize: Single;
  AStyle: TFontStyles = []): Single;
var
  LLayout: TTextLayout;
begin
  LLayout := TTextLayoutManager.DefaultTextLayout.Create;
  try
    LLayout.BeginUpdate;
    LLayout.Font.Family := AFamily;
    LLayout.Font.Size := ASize;
    LLayout.Font.Style := AStyle;
    LLayout.WordWrap := False;
    LLayout.Text := AText;
    LLayout.EndUpdate;
    Result := Ceil(LLayout.TextWidth);
  finally
    LLayout.Free;
  end;
end;

/// <summary>Width of AText in the font AControl uses.</summary>
function TextWidthOf(const AControl: ITextSettings; const AText: string): Single;
var
  LFont: TFont;
begin
  LFont := AControl.ResultingTextSettings.Font;
  Result := TextWidth(AText, LFont.Family, LFont.Size, LFont.Style);
end;

{ TScrollBoxHost }

constructor TScrollBoxHost.Create(ABox: TCustomScrollBox);
begin
  inherited Create;
  FBox := ABox;
end;

procedure TScrollBoxHost.GetScrollInfo(AVertical: Boolean; out APosition, ARange,
  AViewport: Single);
begin
  if AVertical then
  begin
    AViewport := FBox.ClientHeight;
    APosition := FBox.ViewportPosition.Y - FBox.ContentBounds.Top;
    ARange := Max(0, FBox.ContentBounds.Height - AViewport);
  end
  else
  begin
    AViewport := FBox.ClientWidth;
    APosition := FBox.ViewportPosition.X - FBox.ContentBounds.Left;
    ARange := Max(0, FBox.ContentBounds.Width - AViewport);
  end;
end;

procedure TScrollBoxHost.SetScrollPosition(AVertical: Boolean; APosition: Single);
var
  LPosition, LRange, LViewport: Single;
begin
  GetScrollInfo(AVertical, LPosition, LRange, LViewport);
  LPosition := EnsureRange(APosition, 0, LRange);
  if AVertical then
    FBox.ViewportPosition := PointF(FBox.ViewportPosition.X, FBox.ContentBounds.Top + LPosition)
  else
    FBox.ViewportPosition := PointF(FBox.ContentBounds.Left + LPosition, FBox.ViewportPosition.Y);
end;

{ TCWSHelpStyledTreeView }

constructor TCWSHelpStyledTreeView.CreateFor(AOwner: TComponent; AOptions: TCWSHelpTreeOptions);
begin
  inherited Create(AOwner);
  FOptions := AOptions;
end;

procedure TCWSHelpStyledTreeView.MouseDown(Button: TMouseButton; Shift: TShiftState;
  X, Y: Single);
var
  LSelected: TTreeViewItem;
begin
  LSelected := Selected;
  FClicking := Button = TMouseButton.mbLeft;
  try
    inherited;
    if FClicking and FSelectionMoved and (LSelected <> nil) and (Selected = LSelected) and
      (ItemByPoint(X, Y) = LSelected) then
      DoChange;
  finally
    FClicking := False;
  end;
end;

procedure TCWSHelpStyledTreeView.MouseMove(Shift: TShiftState; X, Y: Single);
begin
  inherited;
  UpdateHint;
end;

/// <summary>The form reads the hint after each mouse move, but not again while the pointer
/// stays over the same control: over another row there is none for one move.</summary>
procedure TCWSHelpStyledTreeView.UpdateHint;
var
  LSame: Boolean;
begin
  LSame := HoveredItem = FHintItem;
  FHintItem := HoveredItem;
  if LSame and FOptions.ShowHints and (HoveredItem is TCWSHelpStyledTreeItem) and
    TCWSHelpStyledTreeItem(HoveredItem).IsCutOff then
    Hint := HoveredItem.Text
  else
    Hint := '';
end;

procedure TCWSHelpStyledTreeView.ScrollToItem(AItem: TTreeViewItem);
var
  LTop, LView: Single;
begin
  if (AItem = nil) or (Content = nil) or (ClientHeight <= 0) then
    Exit;
  LTop := Content.AbsoluteToLocal(AItem.LocalToAbsolute(PointF(0, 0))).Y;
  LView := Min(LTop, Max(ViewportPosition.Y, LTop + AItem.Height - ClientHeight));
  if not SameValue(LView, ViewportPosition.Y, 0.5) then
    ViewportPosition := PointF(ViewportPosition.X, LView);
end;

procedure TCWSHelpStyledTreeView.ApplyStyle;
begin
  inherited;
  if Assigned(FOnStyled) then
    FOnStyled(Self);
end;

procedure TCWSHelpStyledTreeView.DoMouseLeave;
var
  LPoint: TPointF;
begin
  inherited;
  // FMX keeps the last hovered item. The expand button of an item takes the
  // pointer from the tree too, but the row stays hovered then.
  LPoint := ScreenToLocal(Screen.MousePos);
  if (HoveredItem <> nil) and not LocalRect.Contains(LPoint) then
    HoveredItem := nil;
end;

{ TCWSHelpStyledTreeItem }

constructor TCWSHelpStyledTreeItem.CreateFor(AOwner: TComponent; AOptions: TCWSHelpTreeOptions);
begin
  inherited Create(AOwner);
  FOptions := AOptions;
  ApplyOptions;
end;

procedure TCWSHelpStyledTreeItem.ApplyOptions;
begin
  if FOptions.Indent > 0 then
    CustomChildrenOffset := FOptions.Indent
  else
    CustomChildrenOffset := -1;
  if FButton <> nil then
  begin
    // the tree itself sets Visible, by the number of children
    FButton.Opacity := IfThen(FOptions.ShowExpandButtons, 1, 0);
    FButton.HitTest := FOptions.ShowExpandButtons;
  end;
end;

procedure TCWSHelpStyledTreeItem.RefreshButton;
begin
  if FButton <> nil then
    TAnimator.StartTriggerAnimation(FButton, Self, 'IsExpanded');
end;

procedure TCWSHelpStyledTreeItem.SetIsExpanded(const AValue: Boolean);
begin
  if AValue or FOptions.ShowExpandButtons then
    inherited;
end;

function TCWSHelpStyledTreeItem.IsCutOff: Boolean;
var
  LText: TControl;
  LLayout: TTextLayout;
  LTree: TCustomTreeView;
  LWidth: Single;
begin
  Result := False;
  LTree := TreeView;
  if (LTree = nil) or not FindStyleResource<TControl>('text', LText) then
    Exit;
  LLayout := TTextLayoutManager.DefaultTextLayout.Create;
  try
    LLayout.BeginUpdate;
    LLayout.Font := ResultingTextSettings.Font;
    LLayout.WordWrap := False;
    LLayout.Text := Text;
    LLayout.EndUpdate;
    LWidth := LLayout.TextWidth;
  finally
    LLayout.Free;
  end;
  Result := LTree.AbsoluteToLocal(LText.LocalToAbsolute(PointF(LWidth, 0))).X >
    LTree.LocalRect.Left + TCWSHelpStyledTreeView(LTree).ClientWidth - Margins.Right;
end;

procedure TCWSHelpStyledTreeItem.ApplyStyle;
begin
  FSelRect := nil;
  inherited;
  if not FindStyleResource<TControl>('button', FButton) then
    FButton := nil;
  ApplyOptions;
  if Assigned(FOnStyled) then
    FOnStyled(Self);
end;

procedure TCWSHelpStyledTreeItem.FreeStyle;
begin
  FSelRect := nil;
  FButton := nil;
  inherited;
end;

function TCWSHelpStyledTreeItem.RowRect: TRectF;
var
  LTree: TCustomTreeView;
begin
  // an item starts at its level: the row covers the tree from edge to edge
  Result := LocalRect;
  LTree := TreeView;
  if LTree <> nil then
  begin
    Result.Left := AbsoluteToLocal(LTree.LocalToAbsolute(PointF(0, 0))).X;
    Result.Right := Result.Left + LTree.Width;
  end;
end;

procedure TCWSHelpStyledTreeItem.SetHot(AValue: Boolean);
begin
  FHot := AValue;
  // the row is wider than the item
  if (FPainter <> nil) and (TreeView <> nil) then
    TreeView.Repaint;
end;

procedure TCWSHelpStyledTreeItem.DoMouseEnter;
begin
  inherited;
  SetHot(True);
end;

procedure TCWSHelpStyledTreeItem.DoMouseLeave;
begin
  inherited;
  SetHot(False);
end;

function TCWSHelpStyledTreeItem.PointInObject(X, Y: Single): Boolean;
begin
  if FPainter <> nil then
    Result := RowRect.Contains(AbsoluteToLocal(PointF(X, Y)))
  else
    Result := inherited;
end;

procedure TCWSHelpStyledTreeItem.Paint;
var
  LStates: TCWSHelpChromeStates;
begin
  inherited;
  if FPainter = nil then
    Exit;
  LStates := [];
  if FHot and FOptions.HotTrack then
    Include(LStates, hcsHot);
  if IsSelected then
    Include(LStates, hcsSelected);
  FPainter.PaintRow(Canvas, RowRect, LStates, AbsoluteOpacity);
  if (FButton <> nil) and FButton.Visible and FOptions.ShowExpandButtons then
    FPainter.PaintChevron(Canvas, AbsoluteToLocal(FButton.AbsoluteRect), IsExpanded,
      AbsoluteOpacity);
end;

{ TCWSHelpStyledEdit }

procedure TCWSHelpStyledEdit.ApplyStyle;
begin
  inherited;
  if Assigned(FOnStyled) then
    FOnStyled(Self);
end;

function TCWSHelpStyledEdit.ShowContextMenu(const ScreenPosition: TPointF): Boolean;
begin
{$IF DEFINED(MSWINDOWS) or DEFINED(OSX) or DEFINED(LINUX)}
  Result := (PopupMenu = nil) and Assigned(FOnMenu);
  if Result then
    FOnMenu(Self, ScreenPosition)
  else
{$ENDIF}
    Result := inherited;
end;

procedure TCWSHelpStyledEdit.DialogKey(var Key: Word; Shift: TShiftState);
var
  LPos: TPointF;
begin
  // FMX opens the menu in the middle of the control
  if IsFocused and (((Key = vkF10) and (Shift = [ssShift])) or
    ((Key = vkApps) and not (ssAlt in Shift))) then
  begin
    LPos := TPointF.Create(EnsureRange(Caret.Pos.X, 0, Width), Height);
    if ShowContextMenu(LocalToScreen(LPos)) then
      Key := 0;
  end;
  if Key <> 0 then
    inherited;
end;

procedure TCWSHelpStyledEdit.StateChange;
begin
  if Assigned(FOnStateChange) then
    FOnStateChange(Self);
end;

procedure TCWSHelpStyledEdit.DoEnter;
begin
  inherited;
  StateChange;
end;

procedure TCWSHelpStyledEdit.DoExit;
begin
  inherited;
  StateChange;
end;

procedure TCWSHelpStyledEdit.DoMouseEnter;
begin
  inherited;
  StateChange;
end;

procedure TCWSHelpStyledEdit.DoMouseLeave;
begin
  inherited;
  StateChange;
end;

{ TCWSHelpEditHost }

procedure TCWSHelpEditHost.SetPainter(const AValue: TCWSHelpChromePainter);
begin
  FPainter := AValue;
  Cursor := IfThen(AValue <> nil, crIBeam, crDefault);
  Repaint;
end;

procedure TCWSHelpEditHost.EditStateChange(Sender: TObject);
begin
  if FPainter <> nil then
    Repaint;
end;

procedure TCWSHelpEditHost.DoMouseEnter;
begin
  inherited;
  EditStateChange(Self);
end;

procedure TCWSHelpEditHost.DoMouseLeave;
begin
  inherited;
  EditStateChange(Self);
end;

procedure TCWSHelpEditHost.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  // a click beside the text
  if (FPainter <> nil) and (Button = TMouseButton.mbLeft) and FEdit.CanFocus then
    FEdit.SetFocus;
end;

procedure TCWSHelpEditHost.Paint;
var
  LStates: TCWSHelpChromeStates;
begin
  if FPainter = nil then
  begin
    inherited;
    Exit;
  end;
  LStates := [];
  if not AbsoluteEnabled then
    Include(LStates, hcsDisabled);
  if IsMouseOver or FEdit.IsMouseOver then
    Include(LStates, hcsHot);
  if FEdit.IsFocused then
    Include(LStates, hcsFocused);
  FPainter.PaintEdit(Canvas, LocalRect, FKind, LStates, AbsoluteOpacity);
end;

{ TCWSHelpFlatButton }

constructor TCWSHelpFlatButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FPalette := LightPalette;
  CanFocus := False;
  HitTest := True;
  Cursor := crHandPoint;
  Height := 28;
end;

procedure TCWSHelpFlatButton.SetText(const AValue: string);
begin
  if AValue <> FText then
  begin
    FText := AValue;
    Repaint;
  end;
end;

procedure TCWSHelpFlatButton.SetActive(const AValue: Boolean);
begin
  if AValue <> FActive then
  begin
    FActive := AValue;
    Repaint;
  end;
end;

procedure TCWSHelpFlatButton.SetPalette(const AValue: TCWSHelpChromePalette);
begin
  FPalette := AValue;
  Repaint;
end;

procedure TCWSHelpFlatButton.SetPainter(const AValue: TCWSHelpChromePainter);
begin
  FPainter := AValue;
  UpdateCursor;
  Repaint;
end;

procedure TCWSHelpFlatButton.UpdateCursor;
begin
  Cursor := IfThen(Enabled and (FPainter = nil), crHandPoint, crDefault);
end;

procedure TCWSHelpFlatButton.DoMouseEnter;
begin
  inherited;
  FHot := True;
  Repaint;
end;

procedure TCWSHelpFlatButton.DoMouseLeave;
begin
  inherited;
  FHot := False;
  FDown := False;
  Repaint;
end;

procedure TCWSHelpFlatButton.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  FDown := True;
  Repaint;
end;

procedure TCWSHelpFlatButton.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  FDown := False;
  Repaint;
end;

procedure TCWSHelpFlatButton.EnabledChanged;
begin
  inherited;
  UpdateCursor;
  Repaint;
end;

procedure TCWSHelpFlatButton.Paint;
var
  LRect: TRectF;
  LColor: TAlphaColor;
  LStates: TCWSHelpChromeStates;
begin
  LRect := LocalRect;
  if FPainter <> nil then
  begin
    LStates := [];
    if not Enabled then
      Include(LStates, hcsDisabled);
    if FHot then
      Include(LStates, hcsHot);
    if FDown then
      Include(LStates, hcsPressed);
    if FActive then
      Include(LStates, hcsSelected);
    if FUnderline then
      FPainter.PaintTab(Canvas, LRect, FText, LStates, AbsoluteOpacity)
    else
      FPainter.PaintButton(Canvas, LRect, FKind, LStates, AbsoluteOpacity);
    Exit;
  end;
  if Enabled and not FUnderline and (FHot or FDown) then
  begin
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := IfThen(FDown, FPalette.Pressed, FPalette.Hover);
    Canvas.FillRect(RectF(LRect.Left + 1, LRect.Top + 1, LRect.Right - 1, LRect.Bottom - 1),
      4, 4, AllCorners, 1);
  end
  else if Enabled and FUnderline and FHot and not FActive then
  begin
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := FPalette.Hover;
    Canvas.FillRect(LRect, 0, 0, [], 1);
  end;
  if not Enabled then
    LColor := FPalette.TextDim and $60FFFFFF or $60000000
  else if FUnderline and not FActive then
    LColor := FPalette.TextDim
  else
    LColor := FPalette.Text;
  Canvas.Fill.Kind := TBrushKind.Solid;
  Canvas.Fill.Color := LColor;
  if FUnderline and FActive then
    Canvas.Font.Style := [TFontStyle.fsBold]
  else
    Canvas.Font.Style := [];
  Canvas.Font.Family := DefaultFontFamily;
  Canvas.Font.Size := ButtonFontSize;
  Canvas.FillText(LRect, FText, False, 1, [], TTextAlign.Center, TTextAlign.Center);
  if FUnderline and FActive then
  begin
    Canvas.Fill.Color := FPalette.Accent;
    Canvas.FillRect(RectF(LRect.Left + 10, LRect.Bottom - 3, LRect.Right - 10, LRect.Bottom),
      0, 0, [], 1);
  end;
end;

{ TCWSHelpSplitter }

constructor TCWSHelpSplitter.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Cursor := crHSplit;
  HitTest := True;
  CanFocus := False;
  AutoCapture := True;
  Width := 5;
end;

procedure TCWSHelpSplitter.SetColor(const AValue: TAlphaColor);
begin
  FColor := AValue;
  Repaint;
end;

procedure TCWSHelpSplitter.Paint;
var
  LRect: TRectF;
begin
  LRect := LocalRect;
  Canvas.Fill.Kind := TBrushKind.Solid;
  if FSlim then
  begin
    Canvas.Fill.Color := FBackColor;
    Canvas.FillRect(LRect, 0, 0, [], 1);
    LRect.Left := LRect.Right - 1;
  end;
  Canvas.Fill.Color := FColor;
  Canvas.FillRect(LRect, 0, 0, [], 1);
end;

procedure TCWSHelpSplitter.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if (Button = TMouseButton.mbLeft) and (FTarget <> nil) then
  begin
    FDragging := True;
    FDownX := LocalToAbsolute(PointF(X, Y)).X;
    FDownWidth := FTarget.Width;
  end;
end;

procedure TCWSHelpSplitter.MouseMove(Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if FDragging then
    FTarget.Width := Max(120, Min(FDownWidth + LocalToAbsolute(PointF(X, Y)).X - FDownX,
      TControl(Parent).Width - 200));
end;

procedure TCWSHelpSplitter.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
begin
  inherited;
  FDragging := False;
end;

{ TCWSHelpResultItem }

constructor TCWSHelpResultItem.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FPalette := LightPalette;
  CanFocus := False;
  HitTest := True;
  Cursor := crHandPoint;
  Height := ResultHeight;
end;

procedure TCWSHelpResultItem.Fill(const AResult: TCWSHelpSearchResult; AIndex: Integer);
begin
  FResultIndex := AIndex;
  FTitle := AResult.Topic.Title;
  if FTitle = '' then
    FTitle := AResult.Topic.Id;
  FHeading := AResult.Heading;
  FSnippet := AResult.Snippet;
  FMatches := AResult.Matches;
  Repaint;
end;

procedure TCWSHelpResultItem.SetSelected(const AValue: Boolean);
begin
  if AValue <> FSelected then
  begin
    FSelected := AValue;
    Repaint;
  end;
end;

procedure TCWSHelpResultItem.SetPalette(const AValue: TCWSHelpChromePalette);
begin
  FPalette := AValue;
  Repaint;
end;

procedure TCWSHelpResultItem.SetPainter(const AValue: TCWSHelpChromePainter);
begin
  FPainter := AValue;
  Cursor := IfThen(AValue = nil, crHandPoint, crDefault);
  Repaint;
end;

procedure TCWSHelpResultItem.DoMouseEnter;
begin
  inherited;
  FHot := True;
  Repaint;
end;

procedure TCWSHelpResultItem.DoMouseLeave;
begin
  inherited;
  FHot := False;
  Repaint;
end;

procedure TCWSHelpResultItem.DrawText(const ARect: TRectF; const AText: string; ABold: Boolean;
  AColor: TAlphaColor; const AFamily: string; ASize: Single;
  const AMatches: TArray<TCWSHelpSearchMatch>);
var
  LLayout: TTextLayout;
  LBoldFont: TFont;
  LMatch: TCWSHelpSearchMatch;
begin
  if AText = '' then
    Exit;
  LBoldFont := TFont.Create;
  LLayout := TTextLayoutManager.DefaultTextLayout.Create(Canvas);
  try
    LBoldFont.Family := AFamily;
    LBoldFont.Size := ASize;
    LBoldFont.Style := [TFontStyle.fsBold];
    LLayout.BeginUpdate;
    try
      LLayout.Font.Family := LBoldFont.Family;
      LLayout.Font.Size := ASize;
      if ABold then
        LLayout.Font.Style := [TFontStyle.fsBold]
      else
        LLayout.Font.Style := [];
      LLayout.Text := AText;
      LLayout.Color := AColor;
      LLayout.WordWrap := True;
      LLayout.Trimming := TTextTrimming.Character;
      LLayout.HorizontalAlign := TTextAlign.Leading;
      LLayout.VerticalAlign := TTextAlign.Leading;
      LLayout.MaxSize := PointF(ARect.Width, ARect.Height);
      LLayout.TopLeft := ARect.TopLeft;
      LLayout.Opacity := AbsoluteOpacity;
      for LMatch in AMatches do
        if (LMatch.StartPos >= 0) and (LMatch.StartPos + LMatch.Length <= Length(AText)) then
          LLayout.AddAttribute(TTextRange.Create(LMatch.StartPos, LMatch.Length),
            TTextAttribute.Create(LBoldFont, FPalette.Accent));
    finally
      LLayout.EndUpdate;
    end;
    LLayout.RenderLayout(Canvas);
  finally
    LLayout.Free;
    LBoldFont.Free;
  end;
end;

procedure TCWSHelpResultItem.Paint;
var
  LRect: TRectF;
  LTop, LRight: Single;
  LStates: TCWSHelpChromeStates;
  LMetrics: TCWSHelpChromeMetrics;
begin
  LRect := LocalRect;
  if FPainter <> nil then
  begin
    LStates := [];
    if FHot then
      Include(LStates, hcsHot);
    if FSelected then
      Include(LStates, hcsSelected);
    FPainter.PaintRow(Canvas, LRect, LStates, AbsoluteOpacity);
    LMetrics := FPainter.Metrics;
    LRight := LRect.Right - Max(12, FTextInset);
    LTop := 8;
    DrawText(RectF(16, LTop, LRight, LTop + 20), FTitle, True, FPalette.Text,
      LMetrics.FontFamily, LMetrics.FontSize, nil);
    LTop := LTop + 20;
    if FHeading <> '' then
    begin
      DrawText(RectF(16, LTop, LRight, LTop + 16), FHeading, False, FPalette.Accent,
        LMetrics.SmallFontFamily, LMetrics.SmallFontSize, nil);
      LTop := LTop + 17;
    end;
    // room for two lines
    DrawText(RectF(16, LTop, LRight, LTop + 34), FSnippet, False, FPalette.TextDim,
      LMetrics.SmallFontFamily, LMetrics.SmallFontSize, FMatches);
    Exit;
  end;
  if FSelected or FHot then
  begin
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := IfThen(FSelected, FPalette.Selected, FPalette.Hover);
    Canvas.FillRect(LRect, 0, 0, [], 1);
  end;
  Canvas.Stroke.Kind := TBrushKind.Solid;
  Canvas.Stroke.Color := FPalette.Border;
  Canvas.Stroke.Thickness := 1;
  Canvas.DrawLine(PointF(0, LRect.Bottom - 0.5), PointF(LRect.Right, LRect.Bottom - 0.5), 1);
  LTop := 6;
  LRight := LRect.Right - Max(8, FTextInset);
  DrawText(RectF(10, LTop, LRight, LTop + 18), FTitle, True, FPalette.Text,
    DefaultFontFamily, 13, nil);
  LTop := LTop + 19;
  if FHeading <> '' then
  begin
    DrawText(RectF(10, LTop, LRight, LTop + 15), FHeading, False, FPalette.Accent,
      DefaultFontFamily, 11, nil);
    LTop := LTop + 16;
  end;
  DrawText(RectF(10, LTop, LRight, LRect.Bottom - 4), FSnippet, False, FPalette.TextDim,
    DefaultFontFamily, 11, FMatches);
end;

{ TCWSHelpContainer }

constructor TCWSHelpContainer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FHistory := TList<THistoryEntry>.Create;
  FHistoryIndex := -1;
  FTreeItems := TDictionary<TCWSHelpTopic, TCWSHelpStyledTreeItem>.Create;
  FHeadingItems := TList<TCWSHelpStyledTreeItem>.Create;
  FTexts := TCWSHelpTexts.Create(Self);
  FTexts.OnChange := TextsChange;
  FTreeOptions := TCWSHelpTreeOptions.Create(Self);
  FTreeOptions.OnChange := TreeOptionsChange;
  FAppliedOptions := TCWSHelpTreeOptions.Create;
  FResultRows := TList<TCWSHelpResultItem>.Create;
  FShowOutline := True;
  FShowToolbar := True;
  FChromeTheme := cctAuto;
  FPalette := LightPalette;
  SetAcceptsControls(False);
  Width := 720;
  Height := 440;

  FToolbar := TRectangle.Create(Self);
  FToolbar.Stored := False;
  FToolbar.Locked := True;
  FToolbar.HitTest := False;
  FToolbar.Parent := Self;
  FToolbar.Align := TAlignLayout.Top;
  FToolbar.Stroke.Kind := TBrushKind.None;

  // LayoutButtons puts them in order
  FNextButton := NewButton(hcbNext, NextClick);
  FPrevButton := NewButton(hcbPrevious, PrevClick);
  FHomeButton := NewButton(hcbHome, HomeClick);
  FForwardButton := NewButton(hcbForward, ForwardClick);
  FBackButton := NewButton(hcbBack, BackClick);
  FHomeButton.Margins.Right := HomeGap;

  FFindHost := TCWSHelpEditHost.Create(Self);
  FFindHost.Kind := hceFind;
  FFindHost.Stored := False;
  FFindHost.Parent := FToolbar;
  FFindHost.Align := TAlignLayout.Right;
  FFindHost.Width := FindWidth;
  FFindHost.Margins.Left := FindGap;
  FFindHost.XRadius := 4;
  FFindHost.YRadius := 4;
  FCountLabel := NewLabel(FToolbar, TAlignLayout.Right, CountWidth);
  FCountLabel.TextSettings.HorzAlign := TTextAlign.Center;
  FFindEdit := NewEdit(FFindHost);
  FFindEdit.OnChangeTracking := FindChange;
  FFindEdit.OnKeyDown := FindKeyDown;
  FToolbar.OnResize := LayoutFind;

  FCrumbBar := TRectangle.Create(Self);
  FCrumbBar.Stored := False;
  FCrumbBar.Locked := True;
  FCrumbBar.HitTest := False;
  FCrumbBar.Parent := Self;
  FCrumbBar.Align := TAlignLayout.Top;
  FCrumbBar.Height := 24;
  FCrumbBar.Stroke.Kind := TBrushKind.None;
  FCrumbLabel := NewLabel(FCrumbBar, TAlignLayout.Client, 0);
  FCrumbLabel.Margins.Left := 10;
  FCrumbLabel.TextSettings.Trimming := TTextTrimming.Character;
  FCrumbLabel.TextSettings.WordWrap := False;

  FLeftPanel := TRectangle.Create(Self);
  FLeftPanel.Stored := False;
  FLeftPanel.Parent := Self;
  FLeftPanel.Align := TAlignLayout.Left;
  FLeftPanel.Width := CWSHelpDefaultOutlineWidth;
  FLeftPanel.Stroke.Kind := TBrushKind.None;

  FTabBar := TRectangle.Create(Self);
  FTabBar.Stored := False;
  FTabBar.Locked := True;
  FTabBar.Parent := FLeftPanel;
  FTabBar.Align := TAlignLayout.Top;

  FTabBar.Fill.Kind := TBrushKind.None;
  FTabBar.Stroke.Kind := TBrushKind.None;
  FTabContentsButton := TCWSHelpFlatButton.Create(Self);
  FTabContentsButton.Stored := False;
  FTabContentsButton.Parent := FTabBar;
  FTabContentsButton.Align := TAlignLayout.MostLeft;
  FTabContentsButton.Underline := True;
  FTabContentsButton.Active := True;
  FTabContentsButton.OnClick := TabContentsClick;
  FTabSearchButton := TCWSHelpFlatButton.Create(Self);
  FTabSearchButton.Stored := False;
  FTabSearchButton.Parent := FTabBar;
  FTabSearchButton.Align := TAlignLayout.Left;
  FTabSearchButton.Underline := True;
  FTabSearchButton.OnClick := TabSearchClick;

  // Two plain panes instead of a TTabControl: the styled tab control paints an
  // opaque light background that cannot be themed reliably.
  FTabs := TLayout.Create(Self);
  FTabs.Stored := False;
  FTabs.Parent := FLeftPanel;
  FTabs.Align := TAlignLayout.Client;
  FTabContents := TLayout.Create(Self);
  FTabContents.Stored := False;
  FTabContents.Parent := FTabs;
  FTabContents.Align := TAlignLayout.Client;
  FTabSearch := TLayout.Create(Self);
  FTabSearch.Stored := False;
  FTabSearch.Parent := FTabs;
  FTabSearch.Align := TAlignLayout.Client;
  FTabSearch.Visible := False;

  FTree := TCWSHelpStyledTreeView.CreateFor(Self, FTreeOptions);
  FTree.Stored := False;
  FTree.Parent := FTabContents;
  FTree.Align := TAlignLayout.Client;
  FTree.OnChange := TreeChange;
  FTree.OnStyled := TreeApplyStyle;
  FTree.OnViewportPositionChange := BoxViewportChange;

  FSearchBar := TLayout.Create(Self);
  FSearchBar.Stored := False;
  FSearchBar.Parent := FTabSearch;
  FSearchBar.Align := TAlignLayout.Top;
  FSearchBar.Padding.Rect := SearchBarPadding;
  FSearchHost := TCWSHelpEditHost.Create(Self);
  FSearchHost.Kind := hceSearch;
  FSearchHost.Stored := False;
  FSearchHost.Parent := FSearchBar;
  FSearchHost.Align := TAlignLayout.Client;
  FSearchHost.XRadius := 4;
  FSearchHost.YRadius := 4;
  FSearchEdit := NewEdit(FSearchHost);
  FSearchEdit.OnChangeTracking := SearchChange;
  FSearchEdit.OnKeyDown := SearchKeyDown;
  FResultsInfo := NewLabel(FTabSearch, TAlignLayout.Top, 0);
  FResultsInfo.Height := 22;
  FResultsInfo.Margins.Left := 10;
  FResultsInfo.Margins.Right := 10;
  FResultsPane := TLayout.Create(Self);
  FResultsPane.Stored := False;
  FResultsPane.Parent := FTabSearch;
  FResultsPane.Align := TAlignLayout.Client;
  FResultsBox := TVertScrollBox.Create(Self);
  FResultsBox.Stored := False;
  FResultsBox.Parent := FResultsPane;
  FResultsBox.Align := TAlignLayout.Client;
  FResultsBox.ShowScrollBars := True;
  FResultsBox.OnViewportPositionChange := BoxViewportChange;

  FSearchTimer := TTimer.Create(Self);
  FSearchTimer.Enabled := False;
  FSearchTimer.Interval := 300;
  FSearchTimer.OnTimer := SearchTimerTick;

  FSplitter := TCWSHelpSplitter.Create(Self);
  FSplitter.Target := FLeftPanel;
  FSplitter.Stored := False;
  FSplitter.Parent := Self;
  FSplitter.Align := TAlignLayout.Left;
  FSplitter.Width := 5;

  FViewer := TCWSHelpViewer.Create(Self);
  FViewer.Name := 'Viewer';
  FViewer.DesignHint := EmptyContainerHint;
  FViewer.SetSubComponent(True);
  FViewer.Stored := False;
  FViewer.Parent := Self;
  FViewer.Align := TAlignLayout.Client;
  FViewer.OnLinkClick := ViewerLinkClick;
  FViewer.OnTopicLink := ViewerTopicLink;
  FViewer.OnAppLink := ViewerAppLink;
  FViewer.OnResolveImage := ViewerResolveImage;
  FViewer.OnDocumentChange := ViewerDocumentChange;
  FViewer.OnKeyDown := ViewerKeyDown;
  FViewer.OnStyleSheetChanged := ViewerStyleSheetChanged;
  ApplyTexts;
  ApplyChromeMetrics;
  ApplyChrome;
  UpdateButtons;
end;

destructor TCWSHelpContainer.Destroy;
begin
  FSearchTimer.Enabled := False;
  FViewer.OnDocumentChange := nil;
  FTreeOptions.OnChange := nil;
  FTexts.OnChange := nil;
  FEditMenu.Free;
  ReleaseProject;
  FResultRows.Free;
  FHeadingItems.Free;
  FTreeItems.Free;
  FHistory.Free;
  FAppliedOptions.Free;
  inherited;
  FPainter.Free; // the parts refer to it
  FTreeOptions.Free;
  FTexts.Free;
end;

function TCWSHelpContainer.NewButton(AKind: TCWSHelpChromeButton;
  AHandler: TNotifyEvent): TCWSHelpFlatButton;
begin
  Result := TCWSHelpFlatButton.Create(Self);
  Result.Stored := False;
  Result.Parent := FToolbar;
  Result.Align := TAlignLayout.Left;
  Result.Kind := AKind;
  Result.Margins.Right := ButtonGap;
  Result.OnClick := AHandler;
end;

function TCWSHelpContainer.NewLabel(AParent: TFmxObject; AAlign: TAlignLayout;
  AWidth: Single): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Stored := False;
  Result.Parent := AParent;
  Result.Align := AAlign;
  if AWidth > 0 then
    Result.Width := AWidth;
  Result.StyledSettings := Result.StyledSettings - [TStyledSetting.FontColor];
  Result.HitTest := False;
end;

function TCWSHelpContainer.NewEdit(AHost: TCWSHelpEditHost): TCWSHelpStyledEdit;
begin
  Result := TCWSHelpStyledEdit.Create(Self);
  Result.Stored := False;
  Result.StyleLookup := 'transparentedit';
  Result.Parent := AHost;
  Result.Align := TAlignLayout.Client;
  Result.StyledSettings := Result.StyledSettings - [TStyledSetting.FontColor];
  Result.OnStyled := EditApplyStyle;
  Result.OnStateChange := AHost.EditStateChange;
  Result.OnMenu := EditMenu;
  AHost.FEdit := Result;
end;

/// <summary>Context menu of the two edits, in place of the light one of FMX.</summary>
procedure TCWSHelpContainer.EditMenu(AEdit: TEdit; const AScreenPos: TPointF);
begin
  // the click on an item comes after Popup, so the menu stays until the next one
  FreeAndNil(FEditMenu);
  if FPainter <> nil then
    FEditMenu := FPainter.CreateEditMenu(AEdit, FTexts);
  if FEditMenu = nil then
    FEditMenu := TCWSHelpChromeEditMenu.CreateFor(AEdit, FTexts, FPalette);
  FEditMenu.PopupComponent := AEdit;
  FEditMenu.Popup(Round(AScreenPos.X), Round(AScreenPos.Y));
  { FMX sends no release for the right click that opened the menu: the pointer stays
    captured and the next click in the window would go to the edit. }
  if AEdit.Root <> nil then
    AEdit.Root.SetCaptured(nil);
end;

procedure TCWSHelpContainer.Loaded;
begin
  inherited;
  ApplyTexts;
  Reload;
  ApplyChrome;
end;

{ ---- properties ---- }

function TCWSHelpContainer.GetCurrentTopicId: string;
begin
  if FCurrentTopic <> nil then
    Result := FCurrentTopic.Id
  else
    Result := '';
end;

procedure TCWSHelpContainer.SetProject(const AValue: TCWSHelpProject);
begin
  if AValue <> FExternalProject then
  begin
    FExternalProject := AValue;
    if ComponentState * [csLoading, csDesigning] = [] then
      Reload;
  end;
end;

function TCWSHelpContainer.GetOwnsProject: Boolean;
begin
  Result := (FActive <> nil) and (FActive = FOwnedProject);
end;

procedure TCWSHelpContainer.SetContentPath(const AValue: string);
begin
  if AValue <> FContentPath then
  begin
    FContentPath := AValue;
    if not (csLoading in ComponentState) then
      Reload;
  end;
end;

procedure TCWSHelpContainer.SetResourceName(const AValue: string);
begin
  if AValue <> FResourceName then
  begin
    FResourceName := AValue;
    if not (csLoading in ComponentState) then
      Reload;
  end;
end;

procedure TCWSHelpContainer.SetHomeTopic(const AValue: string);
begin
  FHomeTopic := AValue;
  if (csDesigning in ComponentState) and not (csLoading in ComponentState) then
    Reload;
end;

procedure TCWSHelpContainer.SetShowOutline(const AValue: Boolean);
begin
  FShowOutline := AValue;
  FLeftPanel.Visible := AValue;
  FSplitter.Visible := AValue;
end;

procedure TCWSHelpContainer.SetTreeOptions(const AValue: TCWSHelpTreeOptions);
begin
  FTreeOptions.Assign(AValue);
end;

procedure TCWSHelpContainer.SetTexts(const AValue: TCWSHelpTexts);
begin
  FTexts.Assign(AValue);
end;

procedure TCWSHelpContainer.TextsChange(Sender: TObject);
begin
  if csLoading in ComponentState then
    Exit; // Loaded applies them
  ApplyTexts;
  if FPage <> hpgNone then
    ShowPage(FPage, FPageArgument);
  if Assigned(FOnTextsChange) then
    FOnTextsChange(Self);
end;

/// <summary>All texts except those of a page in the viewer.</summary>
procedure TCWSHelpContainer.ApplyTexts;
begin
  FBackButton.Text := FTexts.Back;
  FForwardButton.Text := FTexts.Forward;
  FHomeButton.Text := FTexts.Home;
  FPrevButton.Text := #$25C0' ' + FTexts.PreviousButton;
  FNextButton.Text := FTexts.NextButton + ' '#$25B6;
  FPrevButton.Hint := FTexts.PreviousTopic;
  FNextButton.Hint := FTexts.NextTopic;
  FTabContentsButton.Text := FTexts.Contents;
  FTabSearchButton.Text := FTexts.Search;
  FFindEdit.TextPrompt := FTexts.FindInTopic;
  FSearchEdit.TextPrompt := FTexts.SearchAllTopics;
  UpdateCount;
  if FResultsInfo.Text <> '' then
    UpdateResultsInfo;
  LayoutButtons;
end;

procedure TCWSHelpContainer.SetShowToolbar(const AValue: Boolean);
begin
  if AValue <> FShowToolbar then
  begin
    FShowToolbar := AValue;
    FToolbar.Visible := AValue;
    FCrumbBar.Visible := AValue;
    if AValue then
      FCrumbBar.Position.Y := FToolbar.Position.Y + FToolbar.Height; // keep it below the toolbar
  end;
end;

function TCWSHelpContainer.GetOutlineWidth: Integer;
begin
  Result := Round(FLeftPanel.Width);
end;

procedure TCWSHelpContainer.SetOutlineWidth(const AValue: Integer);
begin
  FLeftPanel.Width := Max(80, AValue);
end;

procedure TCWSHelpContainer.SetChromeTheme(const AValue: TCWSHelpChromeTheme);
begin
  if AValue <> FChromeTheme then
  begin
    FChromeTheme := AValue;
    ApplyChrome;
  end;
end;

procedure TCWSHelpContainer.SetChromePalette(const AValue: TCWSHelpChromePalette);
begin
  FPalette := AValue;
  FChromeTheme := cctCustom;
  ApplyChrome;
end;

{ ---- scroll bars ---- }

procedure TCWSHelpContainer.SetScrollBarsClass(AValue: TCWSHelpScrollBarsClass);
var
  LItem: TTreeViewItem;
  LRow: TCWSHelpResultItem;
begin
  if AValue = FScrollBarsClass then
    Exit;
  FScrollBarsClass := AValue;
  FViewer.ScrollBarsClass := AValue;
  FreeAndNil(FTreeBars);
  FreeAndNil(FResultsBars);
  FTree.ShowScrollBars := AValue = nil;
  FResultsBox.ShowScrollBars := AValue = nil;
  FTree.BeginUpdate;
  try
    for LItem in AllTreeItems do
      LItem.Margins.Right := OverlayInset;
  finally
    FTree.EndUpdate;
  end;
  for LRow in FResultRows do
    LRow.TextInset := OverlayInset;
  if AValue <> nil then
  begin
    FTreeBars := AValue.CreateFor(FTree, FTabContents, TScrollBoxHost.Create(FTree));
    FResultsBars := AValue.CreateFor(FResultsBox, FResultsPane, TScrollBoxHost.Create(FResultsBox));
  end;
end;

function TCWSHelpContainer.OverlayInset: Single;
begin
  Result := IfThen(FScrollBarsClass <> nil, OverlayBarWidth, 0);
end;

{ ---- chrome painter ---- }

procedure TCWSHelpContainer.SetChromePainterClass(AValue: TCWSHelpChromePainterClass);
var
  LOld: TCWSHelpChromePainter;
begin
  if AValue = FChromePainterClass then
    Exit;
  LOld := FPainter;
  FPainter := nil;
  FChromePainterClass := AValue;
  if AValue <> nil then
    FPainter := AValue.Create;
  ApplyChromeMetrics;
  LOld.Free;
  ApplyChrome;
end;

/// <summary>The sizes of the painter or of the built-in look.</summary>
function TCWSHelpContainer.ChromeMetrics: TCWSHelpChromeMetrics;
begin
  if FPainter <> nil then
    Exit(FPainter.Metrics);
  Result := Default(TCWSHelpChromeMetrics);
  Result.ToolbarPadding := ToolbarPadding;
  Result.ControlHeight := SearchEditHeight;
  Result.TabBarHeight := TabBarHeight;
  Result.EditPaddingLeft := EditMargin;
  Result.EditPaddingRight := EditMargin;
end;

/// <summary>Order and widths of the toolbar buttons and the tabs.</summary>
procedure TCWSHelpContainer.LayoutButtons;
var
  LLeft: Single;

  procedure SetButton(AButton: TCWSHelpFlatButton; AWidth: Single);
  begin
    AButton.Painter := FPainter;
    AButton.Position.X := LLeft; // left-aligned controls are ordered by position
    if FPainter <> nil then
      AButton.Width := FPainter.Metrics.ButtonWidth
    else
      AButton.Width := Max(AWidth,
        TextWidth(AButton.Text, DefaultFontFamily, ButtonFontSize) + 2 * ButtonPadding);
    LLeft := LLeft + AButton.Width + AButton.Margins.Right;
  end;

  procedure SetTab(ATab: TCWSHelpFlatButton);
  begin
    ATab.Painter := FPainter;
    if FPainter <> nil then
      ATab.Width := FPainter.TabWidth(ATab.Text)
    else
      ATab.Width := Max(TabWidth, TextWidth(ATab.Text, DefaultFontFamily, ButtonFontSize,
        [TFontStyle.fsBold]) + 2 * TabPadding);
  end;

begin
  LLeft := ChromeMetrics.ToolbarPadding;
  FToolbar.BeginUpdate;
  try
    SetButton(FBackButton, ButtonWidth);
    SetButton(FForwardButton, WideButtonWidth);
    SetButton(FHomeButton, ButtonWidth);
    SetButton(FPrevButton, WideButtonWidth);
    SetButton(FNextButton, WideButtonWidth);
  finally
    FToolbar.EndUpdate;
  end;
  // the painted buttons may show an icon only
  FBackButton.Hint := IfThen(FPainter <> nil, FBackButton.Text, '');
  FForwardButton.Hint := IfThen(FPainter <> nil, FForwardButton.Text, '');
  FHomeButton.Hint := IfThen(FPainter <> nil, FHomeButton.Text, '');
  SetTab(FTabContentsButton);
  SetTab(FTabSearchButton);
  LayoutFind(nil);
end;

/// <summary>Widths at the right end of the toolbar: the whole prompt when there is room
/// for it, less in a narrow container.</summary>
procedure TCWSHelpContainer.LayoutFind(Sender: TObject);
var
  LMetrics: TCWSHelpChromeMetrics;
  LRoom, LWidth: Single;
begin
  LMetrics := ChromeMetrics;
  LWidth := TextWidthOf(FCountLabel, FTexts.NoMatches) + 6;
  FCountLabel.Width := Max(CountWidth, LWidth);
  LRoom := FToolbar.Width - LMetrics.ToolbarPadding - FCountLabel.Width - FFindHost.Margins.Left -
    (FNextButton.Position.X + FNextButton.Width);
  LWidth := TextWidthOf(FFindEdit, FFindEdit.TextPrompt) + LMetrics.EditPaddingLeft +
    LMetrics.EditPaddingRight + 6;
  FFindHost.Width := Max(MinFindWidth, Min(LRoom, Max(FindWidth, LWidth)));
end;

procedure TCWSHelpContainer.ApplyChromeMetrics;
var
  LMetrics: TCWSHelpChromeMetrics;
  LRow: TCWSHelpResultItem;

  procedure SetHost(AHost: TCWSHelpEditHost);
  begin
    AHost.Painter := FPainter;
    AHost.Edit.Margins.Rect := RectF(LMetrics.EditPaddingLeft, 0, LMetrics.EditPaddingRight, 0);
  end;

begin
  LMetrics := ChromeMetrics;
  FToolbar.Height := LMetrics.ControlHeight + 2 * LMetrics.ToolbarPadding;
  FToolbar.Padding.Rect := RectF(LMetrics.ToolbarPadding, LMetrics.ToolbarPadding,
    LMetrics.ToolbarPadding, LMetrics.ToolbarPadding);
  FTabBar.Height := LMetrics.TabBarHeight;
  SetHost(FFindHost);
  SetHost(FSearchHost);
  LayoutButtons;
  FSearchBar.Height := SearchBarPadding.Top + LMetrics.ControlHeight + SearchBarPadding.Bottom;
  FSplitter.Slim := FPainter <> nil;
  ApplyTreeMetrics;
  for LRow in FResultRows do
    LRow.Painter := FPainter;
end;

/// <summary>Painter, sizes and expand buttons of the tree.</summary>
procedure TCWSHelpContainer.ApplyTreeMetrics;
var
  LItem: TCWSHelpStyledTreeItem;
  LMargin, LHeight: Single;
begin
  LMargin := 0;
  LHeight := 0; // from the style
  if FPainter <> nil then
  begin
    LMargin := FPainter.Metrics.TreeMargin;
    LHeight := FPainter.Metrics.TreeRowHeight;
  end;
  if FTreeOptions.RowHeight > 0 then
    LHeight := FTreeOptions.RowHeight;
  FTree.BeginUpdate;
  try
    for LItem in AllTreeItems do
    begin
      LItem.Painter := FPainter;
      LItem.Margins.Left := LMargin;
      LItem.ApplyOptions;
    end;
    FTree.ItemHeight := LHeight;
  finally
    FTree.EndUpdate;
  end;
  FTree.RealignContent; // another indent
  FTree.Repaint;
end;

procedure TCWSHelpContainer.ApplyFont(const ASettings: ITextSettings; ASmall: Boolean);
const
  FontSettings = [TStyledSetting.Family, TStyledSetting.Size];
var
  LMetrics: TCWSHelpChromeMetrics;
begin
  if FPainter = nil then
  begin
    ASettings.StyledSettings := ASettings.StyledSettings + FontSettings;
    Exit;
  end;
  LMetrics := FPainter.Metrics;
  ASettings.StyledSettings := ASettings.StyledSettings - FontSettings;
  if ASmall then
  begin
    ASettings.TextSettings.Font.Family := LMetrics.SmallFontFamily;
    ASettings.TextSettings.Font.Size := LMetrics.SmallFontSize;
  end
  else
  begin
    ASettings.TextSettings.Font.Family := LMetrics.FontFamily;
    ASettings.TextSettings.Font.Size := LMetrics.FontSize;
  end;
end;

procedure TCWSHelpContainer.BoxViewportChange(Sender: TObject; const AOldPosition,
  ANewPosition: TPointF; const AContentSizeChanged: Boolean);
begin
  if (Sender = FTree) and (FTreeBars <> nil) then
    FTreeBars.ScrollChanged
  else if (Sender = FResultsBox) and (FResultsBars <> nil) then
    FResultsBars.ScrollChanged;
end;

{ ---- project ---- }

procedure TCWSHelpContainer.ReleaseProject;
begin
  FViewer.DetachProject(FActive);
  if FOwnedProject <> nil then
    FOwnedProject.OnChange := nil;
  FCurrentTopic := nil;
  FTreeTopic := nil;
  FSyncing := True;
  try
    FHeadingItems.Clear;
    FTreeItems.Clear;
    FTree.Clear;
  finally
    FSyncing := False;
  end;
  ClearResults;
  FResultsInfo.Text := '';
  FreeAndNil(FSearchIndex);
  FHistory.Clear;
  FHistoryIndex := -1;
  FActive := nil;
  FreeAndNil(FOwnedProject);
end;

procedure TCWSHelpContainer.ActivateProject;
begin
  if FExternalProject <> nil then
    FActive := FExternalProject
  else
    FActive := FOwnedProject;
  if FActive <> nil then
    FSearchIndex := TCWSHelpSearchIndex.Create(FActive);
end;

procedure TCWSHelpContainer.Reload;
var
  LPath: string;
  LDesigning: Boolean;
begin
  ReleaseProject;
  FViewer.ShowMessagePage('', '');
  LDesigning := csDesigning in ComponentState;
  if FExternalProject = nil then
  try
    LPath := CWSHelpResolvePath(FContentPath, LDesigning);
    if (FResourceName <> '') and LDesigning then
      ShowPage(hpgResource, FResourceName)
    else if FResourceName <> '' then
    begin
      FOwnedProject := TCWSHelpProject.Create(TCWSHelpResourceSource.Create(FResourceName), True);
      FOwnedProject.Load;
    end
    else if (LPath <> '') and (TDirectory.Exists(LPath) or TFile.Exists(LPath)) then
      FOwnedProject := TCWSHelpProject.CreateFromPath(LPath, LDesigning)
    else if LPath <> '' then
      ShowPage(hpgNotFound, LPath);
  except
    on E: Exception do
    begin
      FreeAndNil(FOwnedProject);
      ShowPage(hpgLoadError, E.Message);
    end;
  end;
  if FOwnedProject <> nil then
    FOwnedProject.OnChange := ProjectChanged;
  ActivateProject;
  BuildTree;
  OpenHome;
  UpdateBreadcrumbs;
end;

/// <summary>The end of Reload: a home topic that cannot be read is a message.</summary>
procedure TCWSHelpContainer.OpenHome;
begin
  if FActive = nil then
    Exit;
  try
    GoHome;
    if FCurrentTopic = nil then
      ShowEmptyPage;
  except
    on E: EStreamError do
      ShowPage(hpgLoadError, E.Message);
  end;
end;

procedure TCWSHelpContainer.RefreshProject;
begin
  if FActive = nil then
    Exit;
  FViewer.DetachProject(FActive);
  FHistory.Clear;
  FHistoryIndex := -1;
  FCurrentTopic := nil;
  // the results refer to topics that may be gone: search again
  FSearchIndex.Invalidate;
  RunSearch;
  BuildTree;
  GoHome;
  if FCurrentTopic = nil then
    ShowEmptyPage;
end;

procedure TCWSHelpContainer.ProjectChanged(Sender: TObject);
begin
  if Sender = FActive then
    RefreshProject;
end;

{ ---- contents tree ---- }

function TCWSHelpContainer.AllTreeItems: TArray<TCWSHelpStyledTreeItem>;
begin
  Result := FTreeItems.Values.ToArray + FHeadingItems.ToArray;
end;

procedure TCWSHelpContainer.ApplyTreeItemColors(AItem: TCWSHelpStyledTreeItem);
var
  LHeading: Boolean;
begin
  LHeading := AItem.AnchorId <> '';
  AItem.StyledSettings := AItem.StyledSettings - [TStyledSetting.FontColor];
  AItem.TextSettings.FontColor := IfThen(LHeading, FPalette.TextDim, FPalette.Text);
  ApplyFont(AItem, LHeading);
  if LHeading and (FPainter = nil) then
  begin
    AItem.StyledSettings := AItem.StyledSettings - [TStyledSetting.Size];
    AItem.TextSettings.Font.Size := HeadingFontSize;
  end;
end;

function TCWSHelpContainer.NewTreeItem(const AText: string): TCWSHelpStyledTreeItem;
begin
  Result := TCWSHelpStyledTreeItem.CreateFor(FTree, FTreeOptions);
  Result.Text := AText;
  Result.Margins.Right := OverlayInset;
  if FPainter <> nil then
    Result.Margins.Left := FPainter.Metrics.TreeMargin;
  Result.Painter := FPainter;
  Result.OnStyled := ItemApplyStyle;
end;

procedure TCWSHelpContainer.AddTreeItems(AParent: TFmxObject; ATopic: TCWSHelpTopic);
var
  LItem: TCWSHelpStyledTreeItem;
  LIndex: Integer;
  LTitle: string;
begin
  LTitle := ATopic.Title;
  if LTitle = '' then
    LTitle := ATopic.Id;
  LItem := NewTreeItem(LTitle);
  LItem.TagObject := ATopic;
  ApplyTreeItemColors(LItem);
  LItem.Parent := AParent;
  FTreeItems.AddOrSetValue(ATopic, LItem);
  for LIndex := 0 to ATopic.ChildCount - 1 do
    AddTreeItems(LItem, ATopic[LIndex]);
end;

procedure TCWSHelpContainer.BuildTree;
var
  LIndex: Integer;
begin
  FSyncing := True;
  FTree.BeginUpdate;
  try
    FHeadingItems.Clear;
    FTreeItems.Clear;
    FTree.Clear;
    FTreeTopic := nil;
    if FActive <> nil then
      for LIndex := 0 to FActive.RootCount - 1 do
        AddTreeItems(FTree, FActive.Roots[LIndex]);
    if FTreeOptions.ExpandOnLoad or not FTreeOptions.ShowExpandButtons then
      FTree.ExpandAll;
  finally
    FTree.EndUpdate;
    FSyncing := False;
  end;
end;

/// <summary>For changes of the items: FMX draws its selection from the visible range,
/// which is wrong until EndUpdate. So nothing may be selected meanwhile.</summary>
procedure TCWSHelpContainer.BeginTreeUpdate;
begin
  FTree.Selected := nil;
  FTree.BeginUpdate;
end;

procedure TCWSHelpContainer.RemoveHeadings;
var
  LItems: TArray<TCWSHelpStyledTreeItem>;
  LItem: TCWSHelpStyledTreeItem;
begin
  LItems := FHeadingItems.ToArray;
  FHeadingItems.Clear;
  for LItem in LItems do
    LItem.Free;
end;

/// <summary>The headings of FTreeTopic, above the topics below it.</summary>
procedure TCWSHelpContainer.AddHeadings;
var
  LTopicItem, LItem: TCWSHelpStyledTreeItem;
  LDocument, LParsed: TCWSHelpDocument;
  LHeading: TCWSHelpHeading;
begin
  if (FTreeTopic = nil) or not FTreeOptions.ShowHeadings or
    not FTreeItems.TryGetValue(FTreeTopic, LTopicItem) then
    Exit;
  LParsed := nil;
  try
    if FTreeTopic = FCurrentTopic then
      LDocument := FViewer.Document
    else
    begin
      // no GetDocument: it could free the document of the viewer (CacheSize)
      LParsed := FActive.ParseTopic(FTreeTopic);
      LDocument := LParsed;
    end;
    for LHeading in FTreeOptions.Headings(LDocument) do
    begin
      LItem := NewTreeItem(LHeading.PlainText);
      LItem.AnchorId := LHeading.AnchorId;
      ApplyTreeItemColors(LItem);
      LTopicItem.InsertObject(FHeadingItems.Count, LItem);
      FHeadingItems.Add(LItem);
    end;
    LTopicItem.RefreshButton;
  finally
    LParsed.Free;
  end;
end;

/// <summary>Makes FCurrentTopic the topic of the tree.</summary>
procedure TCWSHelpContainer.SyncTree;
var
  LItem: TCWSHelpStyledTreeItem;
  LExpand: Boolean;
begin
  if FKeepTree then
    Exit;
  // the first topic after loading is always shown
  if not FTreeOptions.SyncSelection and not FTreeChoice and (FTreeTopic <> nil) then
  begin
    FTree.SelectionMoved := True;
    Exit;
  end;
  LItem := nil;
  FSyncing := True;
  try
    LExpand := FTreeOptions.ExpandCurrent or not FTreeOptions.ShowExpandButtons or
      ((FTreeTopic = FCurrentTopic) and (FCurrentTopic <> nil) and
      FTreeItems.TryGetValue(FCurrentTopic, LItem) and LItem.IsExpanded);
    LItem := nil;
    BeginTreeUpdate;
    try
      RemoveHeadings;
      FTreeTopic := FCurrentTopic;
      if (FCurrentTopic <> nil) and FTreeItems.TryGetValue(FCurrentTopic, LItem) then
      begin
        AddHeadings;
        if LExpand or (FCurrentTopic.ChildCount = 0) then
          LItem.IsExpanded := LExpand;
      end;
    finally
      FTree.EndUpdate;
    end;
    if LItem <> nil then
    begin
      FTree.Selected := LItem; // opens the path to it
      FTree.SelectionMoved := False;
    end;
  finally
    FSyncing := False;
  end;
  UpdateSelection;
  FTree.ScrollToItem(LItem);
end;

/// <summary>Other headings below the same topic; the rest of the tree stays as it is.</summary>
procedure TCWSHelpContainer.RefreshHeadings;
var
  LTopicItem, LItem, LSelected: TCWSHelpStyledTreeItem;
  LAnchor: string;
  LExpanded: Boolean;
  LPosition: TPointF;
begin
  if (FTreeTopic = nil) or not FTreeItems.TryGetValue(FTreeTopic, LTopicItem) then
    Exit;
  LPosition := FTree.ViewportPosition;
  FSyncing := True;
  try
    LAnchor := '';
    LSelected := TCWSHelpStyledTreeItem(FTree.Selected);
    if LSelected <> nil then
      LAnchor := LSelected.AnchorId;
    BeginTreeUpdate;
    try
      LExpanded := LTopicItem.IsExpanded or
        ((FHeadingItems.Count = 0) and FTreeOptions.ExpandCurrent);
      RemoveHeadings;
      AddHeadings;
      LTopicItem.IsExpanded := LExpanded or not FTreeOptions.ShowExpandButtons;
    finally
      FTree.EndUpdate;
    end;
    if LAnchor <> '' then
    begin
      LSelected := LTopicItem;
      for LItem in FHeadingItems do
        if LItem.AnchorId = LAnchor then
          LSelected := LItem;
    end;
    FTree.Selected := LSelected; // scrolls to it
    FTree.ViewportPosition := LPosition;
  finally
    FSyncing := False;
  end;
  UpdateSelection;
end;

/// <summary>Opens the tree as after loading; the selection stays.</summary>
procedure TCWSHelpContainer.ExpandTree;
var
  LItem: TTreeViewItem;
begin
  FTree.BeginUpdate;
  try
    if FTreeOptions.ExpandOnLoad or not FTreeOptions.ShowExpandButtons then
      FTree.ExpandAll
    else
    begin
      FTree.CollapseAll;
      if FTreeOptions.ExpandCurrent then
        ExpandTopic;
      if FTree.Selected <> nil then
      begin
        LItem := FTree.Selected.ParentItem;
        while LItem <> nil do
        begin
          LItem.IsExpanded := True;
          LItem := LItem.ParentItem;
        end;
      end;
    end;
  finally
    FTree.EndUpdate;
  end;
  FTree.ScrollToItem(FTree.Selected);
end;

/// <summary>Opens the topic of the tree.</summary>
procedure TCWSHelpContainer.ExpandTopic;
var
  LItem: TCWSHelpStyledTreeItem;
begin
  if (FTreeTopic <> nil) and FTreeItems.TryGetValue(FTreeTopic, LItem) then
    LItem.IsExpanded := True;
end;

procedure TCWSHelpContainer.TreeOptionsChange(Sender: TObject);
var
  LHeadings, LExpand, LCurrent, LSync, LMetrics: Boolean;
begin
  LHeadings := not FTreeOptions.SameHeadings(FAppliedOptions);
  LExpand := (FTreeOptions.ExpandOnLoad <> FAppliedOptions.ExpandOnLoad) or
    (FAppliedOptions.ShowExpandButtons and not FTreeOptions.ShowExpandButtons);
  LCurrent := FTreeOptions.ExpandCurrent and not FAppliedOptions.ExpandCurrent;
  LSync := FTreeOptions.SyncSelection and (FTreeTopic <> FCurrentTopic);
  LMetrics := (FTreeOptions.ShowExpandButtons <> FAppliedOptions.ShowExpandButtons) or
    (FTreeOptions.Indent <> FAppliedOptions.Indent) or
    (FTreeOptions.RowHeight <> FAppliedOptions.RowHeight);
  FAppliedOptions.Assign(FTreeOptions);
  if LMetrics then
  begin
    ApplyTreeMetrics;
    FTree.ScrollToItem(FTree.Selected);
  end;
  if FTreeItems.Count > 0 then
  begin
    if LSync then
      SyncTree
    else if LHeadings then
      RefreshHeadings;
    if LExpand then
      ExpandTree
    else if LCurrent then
      ExpandTopic;
  end;
  FTree.UpdateHint;
  FTree.Repaint;
end;

procedure TCWSHelpContainer.TreeChange(Sender: TObject);
var
  LItem: TCWSHelpStyledTreeItem;
  LTopic: TCWSHelpTopic;
begin
  UpdateSelection;
  if FSyncing or (FTree.Selected = nil) then
    Exit;
  LItem := TCWSHelpStyledTreeItem(FTree.Selected);
  if LItem.AnchorId <> '' then
  begin
    if FTreeTopic = FCurrentTopic then
      FViewer.ScrollToAnchor(LItem.AnchorId)
    else
    begin
      // SyncSelection is off and the viewer shows another topic
      FKeepTree := True; // the tree shows the topic already
      try
        GoTopic(FTreeTopic, LItem.AnchorId);
      finally
        FKeepTree := False;
      end;
      FTree.SelectionMoved := False;
    end;
    Exit;
  end;
  if not (LItem.TagObject is TCWSHelpTopic) then
    Exit;
  LTopic := TCWSHelpTopic(LItem.TagObject);
  if LTopic.HasContent then
  begin
    FTreeChoice := True;
    try
      GoTopic(LTopic);
    finally
      FTreeChoice := False;
    end;
  end
  else if FTreeOptions.ExpandGroupOnClick then
    // an arrow key that passes an open group does not close it
    LItem.IsExpanded := not (FTree.Clicking and LItem.IsExpanded);
end;

{ ---- navigation ---- }

procedure TCWSHelpContainer.UpdateButtons;
begin
  FBackButton.Enabled := CanGoBack;
  FForwardButton.Enabled := CanGoForward;
  FHomeButton.Enabled := FActive <> nil;
  FPrevButton.Enabled := (FActive <> nil) and (FCurrentTopic <> nil) and
    (FActive.PreviousTopic(FCurrentTopic) <> nil);
  FNextButton.Enabled := (FActive <> nil) and (FCurrentTopic <> nil) and
    (FActive.NextTopic(FCurrentTopic) <> nil);
end;

procedure TCWSHelpContainer.UpdateBreadcrumbs;
var
  LTopics: TArray<TCWSHelpTopic>;
  LTopic: TCWSHelpTopic;
  LText, LTitle: string;
begin
  LText := '';
  if (FActive <> nil) and (FCurrentTopic <> nil) then
  begin
    LTopics := FActive.Breadcrumbs(FCurrentTopic);
    for LTopic in LTopics do
    begin
      LTitle := LTopic.Title;
      if LTitle = '' then
        LTitle := LTopic.Id;
      if LText <> '' then
        LText := LText + '  ' + #$203A + '  ';
      LText := LText + LTitle;
    end;
  end;
  FCrumbLabel.Text := LText;
  UpdateButtons;
end;

/// <summary>A page about missing content; AArgument see TCWSHelpTexts.GetPage.</summary>
procedure TCWSHelpContainer.ShowPage(APage: TCWSHelpPage; const AArgument: string);
var
  LTitle, LText: string;
begin
  FPage := APage;
  FPageArgument := AArgument;
  FTexts.GetPage(APage, AArgument, LTitle, LText);
  FShowingPage := True;
  try
    FViewer.ShowMessagePage(LTitle, LText);
  finally
    FShowingPage := False;
  end;
end;

/// <summary>The project has no topic that could be opened.</summary>
procedure TCWSHelpContainer.ShowEmptyPage;
var
  LPage: TCWSHelpPage;
  LPath: string;
begin
  LPage := CWSHelpEmptyPage(FActive, LPath);
  ShowPage(LPage, LPath);
end;

procedure TCWSHelpContainer.DoTopicChange(const ATopic: string);
begin
  if Assigned(FOnTopicChange) then
    FOnTopicChange(Self, ATopic);
end;

function TCWSHelpContainer.Navigate(ATopic: TCWSHelpTopic; const AAnchor: string): Boolean;
var
  LTopic: TCWSHelpTopic;
begin
  Result := False;
  if FActive = nil then
    Exit;
  LTopic := FActive.ContentTopic(ATopic);
  if LTopic <> nil then
    Result := FViewer.ShowTopic(FActive, LTopic, AAnchor);
  if not Result then
  begin
    ShowPage(hpgTopicEmpty, ATopic.Id);
    LTopic := ATopic;
  end;
  FCurrentTopic := LTopic;
  SetFindText('');
  FViewer.ClearFind;
  SyncTree;
  UpdateBreadcrumbs;
  UpdateCount;
  DoTopicChange(FCurrentTopic.Id);
end;

procedure TCWSHelpContainer.SaveScrollPosition;
var
  LEntry: THistoryEntry;
begin
  if (FHistoryIndex >= 0) and (FHistoryIndex < FHistory.Count) then
  begin
    LEntry := FHistory[FHistoryIndex];
    LEntry.ScrollY := FViewer.ScrollY;
    FHistory[FHistoryIndex] := LEntry;
  end;
end;

procedure TCWSHelpContainer.PushHistory(ATopic: TCWSHelpTopic; const AAnchor: string);
var
  LEntry: THistoryEntry;
begin
  while FHistory.Count > FHistoryIndex + 1 do
    FHistory.Delete(FHistory.Count - 1);
  LEntry.Topic := ATopic;
  LEntry.Anchor := AAnchor;
  LEntry.ScrollY := 0;
  FHistory.Add(LEntry);
  FHistoryIndex := FHistory.Count - 1;
end;

function TCWSHelpContainer.GoTopic(ATopic: TCWSHelpTopic; const AAnchor: string): Boolean;
begin
  Result := False;
  if (FActive = nil) or (ATopic = nil) then
    Exit;
  SaveScrollPosition;
  Result := Navigate(ATopic, AAnchor);
  if Result then
    PushHistory(FCurrentTopic, AAnchor);
  UpdateButtons;
end;

function TCWSHelpContainer.GoTopic(const ATopic, AAnchor: string): Boolean;
var
  LTopic: TCWSHelpTopic;
  LAnchor: string;
begin
  Result := False;
  if FActive = nil then
  begin
    ShowPage(hpgNoContent);
    Exit;
  end;
  if FActive.ResolveTopicRef(ATopic, LTopic, LAnchor) then
  begin
    if AAnchor <> '' then
      LAnchor := AAnchor;
    Result := GoTopic(LTopic, LAnchor);
  end
  else
    ShowPage(hpgTopicNotFound, ATopic);
end;

function TCWSHelpContainer.GoHome: Boolean;
var
  LTopic: TCWSHelpTopic;
begin
  Result := False;
  if FActive = nil then
    Exit;
  LTopic := nil;
  if FHomeTopic <> '' then
    LTopic := FActive.FindTopic(FHomeTopic);
  if LTopic = nil then
    LTopic := FActive.Home;
  Result := GoTopic(LTopic);
end;

function TCWSHelpContainer.GoContext(AContext: Integer): Boolean;
begin
  Result := (FActive <> nil) and GoTopic(FActive.FindByContext(AContext));
end;

function TCWSHelpContainer.GoKeyword(const AKeyword: string): Boolean;
var
  LTopics: TArray<TCWSHelpTopic>;
begin
  Result := False;
  if FActive = nil then
    Exit;
  LTopics := FActive.FindByKeyword(AKeyword);
  Result := (Length(LTopics) > 0) and GoTopic(LTopics[0]);
end;

function TCWSHelpContainer.CanGoBack: Boolean;
begin
  Result := FHistoryIndex > 0;
end;

function TCWSHelpContainer.CanGoForward: Boolean;
begin
  Result := (FHistoryIndex >= 0) and (FHistoryIndex < FHistory.Count - 1);
end;

function TCWSHelpContainer.GoBack: Boolean;
var
  LEntry: THistoryEntry;
begin
  Result := CanGoBack;
  if Result then
  begin
    SaveScrollPosition;
    Dec(FHistoryIndex);
    LEntry := FHistory[FHistoryIndex];
    Navigate(LEntry.Topic, '');
    FViewer.ScrollTo(0, LEntry.ScrollY);
    UpdateButtons;
  end;
end;

function TCWSHelpContainer.GoForward: Boolean;
var
  LEntry: THistoryEntry;
begin
  Result := CanGoForward;
  if Result then
  begin
    SaveScrollPosition;
    Inc(FHistoryIndex);
    LEntry := FHistory[FHistoryIndex];
    Navigate(LEntry.Topic, '');
    FViewer.ScrollTo(0, LEntry.ScrollY);
    UpdateButtons;
  end;
end;

function TCWSHelpContainer.GoPreviousTopic: Boolean;
begin
  Result := (FActive <> nil) and (FCurrentTopic <> nil) and
    GoTopic(FActive.PreviousTopic(FCurrentTopic));
end;

function TCWSHelpContainer.GoNextTopic: Boolean;
begin
  Result := (FActive <> nil) and (FCurrentTopic <> nil) and
    GoTopic(FActive.NextTopic(FCurrentTopic));
end;

procedure TCWSHelpContainer.ClearHistory;
begin
  FHistory.Clear;
  FHistoryIndex := -1;
  if FCurrentTopic <> nil then
    PushHistory(FCurrentTopic, '');
  UpdateButtons;
end;

procedure TCWSHelpContainer.BackClick(Sender: TObject);
begin
  GoBack;
end;

procedure TCWSHelpContainer.ForwardClick(Sender: TObject);
begin
  GoForward;
end;

procedure TCWSHelpContainer.HomeClick(Sender: TObject);
begin
  GoHome;
end;

procedure TCWSHelpContainer.PrevClick(Sender: TObject);
begin
  GoPreviousTopic;
end;

procedure TCWSHelpContainer.NextClick(Sender: TObject);
begin
  GoNextTopic;
end;

{ ---- in-topic find ---- }

procedure TCWSHelpContainer.FocusSearch;
begin
  if FShowToolbar and FFindEdit.CanFocus and (Root <> nil) then
  begin
    FFindEdit.SetFocus;
    FFindEdit.SelectAll;
  end;
end;

procedure TCWSHelpContainer.SetFindText(const AText: string);
begin
  FSyncing := True;
  try
    FFindEdit.Text := AText;
  finally
    FSyncing := False;
  end;
end;

procedure TCWSHelpContainer.UpdateCount;
begin
  if FFindEdit.Text = '' then
    FCountLabel.Text := ''
  else if FViewer.MatchCount = 0 then
    FCountLabel.Text := FTexts.NoMatches
  else
    FCountLabel.Text := Format('%d / %d', [FViewer.CurrentMatch + 1, FViewer.MatchCount]);
end;

procedure TCWSHelpContainer.FindChange(Sender: TObject);
begin
  if FSyncing then
    Exit;
  if FFindEdit.Text = '' then
    FViewer.ClearFind
  else
    FViewer.FindText(FFindEdit.Text);
  UpdateCount;
end;

procedure TCWSHelpContainer.FindKeyDown(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
begin
  if (Key = vkReturn) or (Key = vkF3) then
  begin
    if ssShift in Shift then
      FViewer.FindPrevious
    else
      FViewer.FindNext;
    UpdateCount;
    Key := 0;
  end
  else if Key = vkEscape then
  begin
    FFindEdit.Text := '';
    if FViewer.CanFocus then
      FViewer.SetFocus;
    Key := 0;
  end;
end;

{ ---- full-text search ---- }

procedure TCWSHelpContainer.ClearResults;
var
  LRow: TCWSHelpResultItem;
begin
  if FResultRows <> nil then
  begin
    for LRow in FResultRows do
      LRow.Free;
    FResultRows.Clear;
  end;
  FResults := nil;
end;

procedure TCWSHelpContainer.ShowContentsTab;
begin
  FTabSearch.Visible := False;
  FTabContents.Visible := True;
  FTabContentsButton.Active := True;
  FTabSearchButton.Active := False;
end;

procedure TCWSHelpContainer.ShowSearchTab(const AText: string);
begin
  if not FLeftPanel.Visible then
    ShowOutline := True;
  FTabContents.Visible := False;
  FTabSearch.Visible := True;
  FTabContentsButton.Active := False;
  FTabSearchButton.Active := True;
  if AText <> '' then
  begin
    FSearchEdit.Text := AText;
    RunSearch;
  end;
  if FSearchEdit.CanFocus and (Root <> nil) then
  begin
    FSearchEdit.SetFocus;
    FSearchEdit.SelectAll;
  end;
end;

procedure TCWSHelpContainer.TabContentsClick(Sender: TObject);
begin
  ShowContentsTab;
end;

procedure TCWSHelpContainer.TabSearchClick(Sender: TObject);
begin
  ShowSearchTab;
end;

procedure TCWSHelpContainer.SearchChange(Sender: TObject);
begin
  FSearchTimer.Enabled := False;
  FSearchTimer.Enabled := True;
end;

procedure TCWSHelpContainer.SearchTimerTick(Sender: TObject);
begin
  FSearchTimer.Enabled := False;
  RunSearch;
end;

procedure TCWSHelpContainer.SearchKeyDown(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
begin
  if Key = vkReturn then
  begin
    RunSearch;
    OpenResult(0);
    Key := 0;
  end
  else if Key = vkEscape then
  begin
    FSearchEdit.Text := '';
    Key := 0;
  end;
end;

/// <summary>The line above the results of a query.</summary>
procedure TCWSHelpContainer.UpdateResultsInfo;
begin
  if Length(FResults) = 0 then
    FResultsInfo.Text := FTexts.NoResults
  else
    FResultsInfo.Text := FTexts.ResultCountText(Length(FResults));
end;

procedure TCWSHelpContainer.RunSearch;
var
  LIndex: Integer;
  LRow: TCWSHelpResultItem;
  LQuery: string;
begin
  FSearchTimer.Enabled := False;
  ClearResults;
  LQuery := Trim(FSearchEdit.Text);
  if (FSearchIndex = nil) or (LQuery = '') then
  begin
    FResultsInfo.Text := '';
    Exit;
  end;
  FResults := FSearchIndex.Search(LQuery, MaxResults);
  UpdateResultsInfo;
  FResultsBox.BeginUpdate;
  try
    for LIndex := 0 to High(FResults) do
    begin
      LRow := TCWSHelpResultItem.Create(Self);
      LRow.Stored := False;
      LRow.Palette := FPalette;
      LRow.Painter := FPainter;
      LRow.TextInset := OverlayInset;
      LRow.Fill(FResults[LIndex], LIndex);
      LRow.Align := TAlignLayout.Top;
      LRow.Position.Y := LIndex * ResultHeight;
      LRow.Height := ResultHeight;
      LRow.OnClick := ResultClick;
      LRow.Parent := FResultsBox;
      FResultRows.Add(LRow);
    end;
  finally
    FResultsBox.EndUpdate;
  end;
  FResultsBox.ViewportPosition := PointF(0, 0);
end;

procedure TCWSHelpContainer.ResultClick(Sender: TObject);
begin
  if Sender is TCWSHelpResultItem then
    OpenResult(TCWSHelpResultItem(Sender).ResultIndex);
end;

procedure TCWSHelpContainer.OpenSearchResult(AIndex: Integer);
begin
  OpenResult(AIndex);
end;

function TCWSHelpContainer.SearchResultCount: Integer;
begin
  Result := Length(FResults);
end;

procedure TCWSHelpContainer.OpenResult(AIndex: Integer);
var
  LRow: TCWSHelpResultItem;
  LResult: TCWSHelpSearchResult;
  LTerm: string;
  LWords: TArray<string>;
begin
  if (AIndex < 0) or (AIndex > High(FResults)) then
    Exit;
  for LRow in FResultRows do
    LRow.Selected := LRow.ResultIndex = AIndex;
  LResult := FResults[AIndex];
  GoTopic(LResult.Topic, LResult.Anchor);
  LTerm := '';
  if Length(LResult.Matches) > 0 then
    LTerm := Copy(LResult.Snippet, LResult.Matches[0].StartPos + 1, LResult.Matches[0].Length);
  if LTerm = '' then
  begin
    LWords := Trim(FSearchEdit.Text).Split([' '], TStringSplitOptions.ExcludeEmpty);
    if Length(LWords) > 0 then
      LTerm := LWords[High(LWords)];
  end;
  if LTerm <> '' then
  begin
    SetFindText(LTerm);
    FViewer.FindTextFromAnchor(LTerm, LResult.Anchor);
    UpdateCount;
  end;
end;

{ ---- chrome theme ---- }

function TCWSHelpContainer.ResolveDark: Boolean;
begin
  case FChromeTheme of
    cctLight:
      Result := False;
    cctDark:
      Result := True;
    cctCustom:
      Result := not CWSHelpIsDarkColor(FPalette.Text); // the panel may be transparent
  else
    Result := CWSHelpIsDarkColor(FViewer.StyleSheet.Body.BackColor);
  end;
end;

procedure TCWSHelpContainer.EditApplyStyle(Sender: TObject);
begin
  ApplyEditStyle(TEdit(Sender));
end;

procedure TCWSHelpContainer.ApplyEditStyle(AEdit: TEdit);
var
  LObject: TFmxObject;
begin
  AEdit.TextSettings.FontColor := FPalette.Text;
  ApplyFont(AEdit, False);
  if FPainter <> nil then
  begin
    AEdit.Caret.Color := FPalette.Text;
    AEdit.SelectionFill.Kind := TBrushKind.Solid;
    AEdit.SelectionFill.Color := FPainter.Metrics.EditSelection;
  end;
  LObject := AEdit.FindStyleResource('prompt');
  if LObject is TText then
    TText(LObject).Color := FPalette.TextDim
  else if LObject is TLabel then
    TLabel(LObject).TextSettings.FontColor := FPalette.TextDim;
end;

procedure TCWSHelpContainer.TreeApplyStyle(Sender: TObject);
var
  LObject: TFmxObject;
begin
  // the style background is a bitmap object: hide it, the panel colour shows through
  LObject := FTree.FindStyleResource('background');
  if LObject is TControl then
    TControl(LObject).Opacity := 0;
  LObject := FTree.FindStyleResource('selection');
  if LObject is TControl then
    TControl(LObject).Visible := False;
end;

procedure TCWSHelpContainer.ColorPaths(AObject: TFmxObject);
var
  LIndex: Integer;
begin
  if AObject is FMX.Objects.TPath then
  begin
    FMX.Objects.TPath(AObject).Fill.Kind := TBrushKind.Solid;
    FMX.Objects.TPath(AObject).Fill.Color := FPalette.TextDim;
    if FPainter <> nil then
      FMX.Objects.TPath(AObject).Fill.Kind := TBrushKind.None; // drawn by the item
  end;
  for LIndex := 0 to AObject.ChildrenCount - 1 do
    ColorPaths(AObject.Children[LIndex]);
end;

procedure TCWSHelpContainer.UpdateSelection;
var
  LItem: TCWSHelpStyledTreeItem;
begin
  if FPainter <> nil then
    FTree.Repaint; // the items paint their rows
  for LItem in AllTreeItems do
    if LItem.SelRect <> nil then
    begin
      LItem.SelRect.Fill.Color := FPalette.Selected;
      LItem.SelRect.Visible := LItem.IsSelected;
    end;
end;

procedure TCWSHelpContainer.ItemApplyStyle(Sender: TObject);
var
  LItem: TTreeViewItem;
  LObject: TFmxObject;
  LRoot: TControl;
  LRect: TRectangle;
begin
  LItem := TTreeViewItem(Sender);
  LRoot := TStyledAccess(LItem).ResourceControl;
  if (LRoot <> nil) and (FPainter = nil) then
  begin
    LRect := TRectangle.Create(LRoot);
    LRect.HitTest := False;
    LRect.Locked := True;
    LRect.Stroke.Kind := TBrushKind.None;
    LRect.Fill.Kind := TBrushKind.Solid;
    LRect.Fill.Color := FPalette.Selected;
    LRect.Align := TAlignLayout.Contents;
    LRect.Visible := LItem.IsSelected;
    LRect.Parent := LRoot;
    LRect.SendToBack;
    TCWSHelpStyledTreeItem(LItem).SelRect := LRect;
  end;
  LObject := LItem.FindStyleResource('button');
  if LObject <> nil then
    ColorPaths(LObject);
end;

procedure TCWSHelpContainer.ApplyChrome;
var
  LRow: TCWSHelpResultItem;
  LItem: TCWSHelpStyledTreeItem;

  procedure SetBar(ARect: TRectangle; AColor: TAlphaColor; ABorder: Boolean);
  begin
    ARect.Fill.Kind := TBrushKind.Solid;
    ARect.Fill.Color := AColor;
    ARect.Stroke.Kind := TBrushKind.None;
    if ABorder then
    begin
      ARect.Stroke.Kind := TBrushKind.Solid;
      ARect.Stroke.Color := FPalette.Border;
      ARect.Stroke.Thickness := 1;
      ARect.Sides := [TSide.Bottom];
    end;
  end;

  procedure SetHost(ARect: TRectangle);
  begin
    ARect.Fill.Kind := TBrushKind.Solid;
    ARect.Fill.Color := FPalette.InputBack;
    ARect.Stroke.Kind := TBrushKind.Solid;
    ARect.Stroke.Color := FPalette.Border;
    ARect.Stroke.Thickness := 1;
    ARect.Sides := AllSides;
  end;

  procedure SetLabel(ALabel: TLabel; AColor: TAlphaColor);
  begin
    ALabel.StyledSettings := ALabel.StyledSettings - [TStyledSetting.FontColor];
    ALabel.TextSettings.FontColor := AColor;
    ApplyFont(ALabel, True);
  end;

begin
  FDark := ResolveDark;
  if FChromeTheme <> cctCustom then
    if FDark then
      FPalette := DarkPalette
    else
      FPalette := LightPalette;
  SetBar(FToolbar, FPalette.Panel, False);
  SetBar(FCrumbBar, FPalette.Panel, True);
  SetBar(FLeftPanel, FPalette.Panel, False);
  FLeftPanel.Stroke.Kind := TBrushKind.Solid;
  FLeftPanel.Stroke.Color := FPalette.Border;
  FLeftPanel.Sides := [TSide.Right];
  if FPainter <> nil then
    FLeftPanel.Stroke.Kind := TBrushKind.None; // the splitter draws the line
  FSplitter.BackColor := FPalette.Panel;
  FSplitter.Color := FPalette.Border;
  SetHost(FFindHost);
  SetHost(FSearchHost);
  SetLabel(FCountLabel, FPalette.TextDim);
  SetLabel(FCrumbLabel, FPalette.TextDim);
  SetLabel(FResultsInfo, FPalette.TextDim);
  FBackButton.Palette := FPalette;
  FForwardButton.Palette := FPalette;
  FHomeButton.Palette := FPalette;
  FPrevButton.Palette := FPalette;
  FNextButton.Palette := FPalette;
  FTabContentsButton.Palette := FPalette;
  FTabSearchButton.Palette := FPalette;
  ApplyEditStyle(FFindEdit);
  ApplyEditStyle(FSearchEdit);
  FTree.NeedStyleLookup;
  FTree.ApplyStyleLookup;
  TreeApplyStyle(FTree);
  for LItem in AllTreeItems do
  begin
    ApplyTreeItemColors(LItem);
    LItem.NeedStyleLookup;
    LItem.ApplyStyleLookup;
  end;
  for LRow in FResultRows do
    LRow.Palette := FPalette;
  LayoutFind(nil); // the fonts may be others
  Repaint;
end;

procedure TCWSHelpContainer.ViewerStyleSheetChanged(Sender: TObject);
begin
  if FChromeTheme = cctAuto then
    ApplyChrome;
end;

{ ---- viewer event forwarding ---- }

procedure TCWSHelpContainer.ViewerDocumentChange(Sender: TObject);
begin
  if not FShowingPage then
    FPage := hpgNone;
  UpdateCount;
end;

procedure TCWSHelpContainer.ViewerLinkClick(Sender: TObject; const ATarget: TCWSHelpLinkTarget;
  var AHandled: Boolean);
var
  LUrl, LAnchor, LFile: string;
  LHash: Integer;
  LTopic: TCWSHelpTopic;
begin
  if Assigned(FOnLinkClick) then
    FOnLinkClick(Self, ATarget, AHandled);
  if AHandled or (ATarget.Kind <> hlkOther) or (ATarget.Scheme <> '') or (FActive = nil) or
    (FCurrentTopic = nil) then
    Exit;
  // relative link to another topic file ("install.md#setup")
  LUrl := ATarget.Url;
  LHash := LUrl.IndexOf('#');
  LAnchor := '';
  if LHash >= 0 then
  begin
    LAnchor := LUrl.Substring(LHash + 1);
    LUrl := LUrl.Substring(0, LHash);
  end;
  if LUrl = '' then
    Exit;
  LFile := TCWSHelpContentSource.ResolvePath(FCurrentTopic.FileName, LUrl);
  LTopic := FActive.FindByFile(LFile);
  if LTopic <> nil then
  begin
    if not DoTopicLink(LTopic.Id, LAnchor) then
      GoTopic(LTopic, LAnchor);
    AHandled := True;
  end;
end;

function TCWSHelpContainer.DoTopicLink(const ATopic, AAnchor: string): Boolean;
begin
  Result := False;
  if Assigned(FOnTopicLink) then
    FOnTopicLink(Self, ATopic, AAnchor, Result);
end;

procedure TCWSHelpContainer.ViewerTopicLink(Sender: TObject; const ATopic, AAnchor: string);
begin
  if DoTopicLink(ATopic, AAnchor) then
    Exit;
  if ATopic = '' then
    FViewer.ScrollToAnchor(AAnchor)
  else
    GoTopic(ATopic, AAnchor);
end;

procedure TCWSHelpContainer.ViewerAppLink(Sender: TObject; const AAction: string;
  AParams: TStrings);
begin
  if Assigned(FOnAppLink) then
    FOnAppLink(Self, AAction, AParams);
end;

procedure TCWSHelpContainer.ViewerResolveImage(Sender: TObject; const ASource: string;
  var AFileName: string; var AStream: TStream);
begin
  if Assigned(FOnResolveImage) then
    FOnResolveImage(Self, ASource, AFileName, AStream);
end;

procedure TCWSHelpContainer.ViewerKeyDown(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
var
  LHandled: Boolean;
begin
  LHandled := True;
  if ((ssCtrl in Shift) or (ssCommand in Shift)) and ((Key = vkF) or (UpCase(KeyChar) = 'F')) then
    FocusSearch
  else if Key = vkF3 then
  begin
    if ssShift in Shift then
      FViewer.FindPrevious
    else
      FViewer.FindNext;
    UpdateCount;
  end
  else if (Key = vkLeft) and (ssAlt in Shift) then
    GoBack
  else if (Key = vkRight) and (ssAlt in Shift) then
    GoForward
  else
    LHandled := False;
  if LHandled then
  begin
    Key := 0;
    KeyChar := #0;
  end;
end;

end.
