unit CWS.Help.Vcl.Container;

{ TCWSHelpContainer - ready-to-use help window content driven by a
  TCWSHelpProject (table of contents, topics, full-text search):

    toolbar   Back / Forward / Home, previous / next topic, breadcrumbs,
              in-topic find (Ctrl+F, F3) with match count
    left side tab "Contents" - tree of the project topics (grouping nodes,
              the current topic is expanded with its H2/H3 headings)
              tab "Search" - full-text search over all topics, results with
              title, heading and snippet (matches in bold)
    viewer    TCWSHelpViewer showing the current topic (images are read
              through the project's content source)

  Content comes from (first one that is set wins):
    Project       an external TCWSHelpProject (not owned - set Project := nil
                  or free the container before freeing the project)
    ResourceName  zip archive linked as RCDATA resource (owned project)
    ContentPath   folder or .zip file (owned project); ContentFolder is an
                  alias kept for compatibility

  In the form designer ContentPath is shown as well (tree and home topic). The
  content is read and closed again, nothing is written or kept open. Errors,
  ResourceName (which exists at run time only) and an empty container show a text.

  The history stores topic, anchor and scroll position.

  The toolbar and the left side are native VCL controls. A ChromePainterClass
  (CWS.Help.Vcl.Skin) replaces how they are painted; without one nothing of that
  is active. }

interface

uses
  System.SysUtils, System.Classes, System.Types, System.UITypes, System.Generics.Collections,
  Winapi.Windows, Winapi.Messages,
  Vcl.Controls, Vcl.Forms, Vcl.Graphics, Vcl.ExtCtrls, Vcl.ComCtrls, Vcl.StdCtrls, Vcl.Buttons,
  Vcl.Menus,
  CWS.Help.Core.Document, CWS.Help.Core.Layout, CWS.Help.Core.Project, CWS.Help.Core.Search,
  CWS.Help.Core.Viewer, CWS.Help.Core.Texts, CWS.Help.Vcl.Skin, CWS.Help.Vcl.Chrome, CWS.Help.Vcl.Viewer;

type
  /// <summary>Colours of the painted chrome (see ChromePalette).</summary>
  TCWSHelpChromePalette = CWS.Help.Vcl.Chrome.TCWSHelpChromePalette;

  TCWSHelpContainer = class(TCustomPanel)
  private type
    THistoryEntry = record
      Topic: TCWSHelpTopic;
      Anchor: string;
      ScrollY: Single;
    end;
    /// <summary>Tree node payload of a heading below the current topic.</summary>
    TAnchorRef = class
      AnchorId: string;
    end;
  private
    FViewer: TCWSHelpViewer;
    FToolbar: TPanel;
    FBackButton: TCWSHelpToolButton;
    FForwardButton: TCWSHelpToolButton;
    FHomeButton: TCWSHelpToolButton;
    FPrevTopicButton: TCWSHelpToolButton;
    FNextTopicButton: TCWSHelpToolButton;
    FCrumbs: TLabel;
    FFindEdit: TCWSHelpEdit;
    FPrevButton: TCWSHelpToolButton;
    FNextButton: TCWSHelpToolButton;
    FCountLabel: TLabel;
    FNavPanel: TPanel;
    FTabs: TCWSHelpPageControl;
    FTreeSheet: TCWSHelpTabSheet;
    FSearchSheet: TCWSHelpTabSheet;
    FTree: TCWSHelpTreeView;
    FSearchTop: TPanel;
    FQueryEdit: TCWSHelpEdit;
    FResultInfo: TLabel;
    FResultList: TCWSHelpListBox;
    FSplitter: TSplitter;
    FScrollBarsClass: TCWSHelpScrollBarsClass;
    FChromePainterClass: TCWSHelpChromePainterClass;
    FChromePalette: TCWSHelpChromePalette;
    // the following exist with a ChromePainterClass only
    FChrome: TCWSHelpChrome;
    FTabBar: TCWSHelpTabBar;
    FFindFrame: TCWSHelpEditFrame;
    FQueryFrame: TCWSHelpEditFrame;
    FToolbarLine: TCWSHelpChromeLine;
    FNodes: TDictionary<TCWSHelpTopic, TTreeNode>;
    FHeadingNodes: TList<TTreeNode>;
    FAnchorRefs: TObjectList<TAnchorRef>;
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
    FHistory: TList<THistoryEntry>;
    FHistoryIndex: Integer;
    FExternalProject: TCWSHelpProject;
    FOwnedProject: TCWSHelpProject;
    FActive: TCWSHelpProject;
    FSearchIndex: TCWSHelpSearchIndex;
    FResults: TArray<TCWSHelpSearchResult>;
    FContentPath: string;
    FResourceName: string;
    FHomeTopic: string;
    FCurrent: TCWSHelpTopic;
    FCurrentTopic: string;
    FShowOutline: Boolean;
    FShowToolbar: Boolean;
    FUpdatingTree: Boolean;
    FTreeChoice: Boolean;
    FNavBuilt: Boolean;
    FDestroying: Boolean;
    FPendingReload: Boolean;
    FOnLinkClick: TCWSHelpLinkClickEvent;
    FOnTopicLink: TCWSHelpContainerTopicLinkEvent;
    FOnAppLink: TCWSHelpAppLinkEvent;
    FOnResolveImage: TCWSHelpResolveImageEvent;
    FOnTopicChange: TCWSHelpTopicChangeEvent;
    FOnTextsChange: TNotifyEvent;
    procedure BuildNavTabs;
    procedure SetProject(AValue: TCWSHelpProject);
    procedure SetContentPath(const AValue: string);
    procedure SetResourceName(const AValue: string);
    procedure SetHomeTopic(const AValue: string);
    procedure SetShowOutline(AValue: Boolean);
    procedure SetShowToolbar(AValue: Boolean);
    procedure SetTreeOptions(AValue: TCWSHelpTreeOptions);
    procedure SetTexts(AValue: TCWSHelpTexts);
    procedure TextsChange(Sender: TObject);
    procedure ApplyTexts;
    function GetOutlineWidth: Integer;
    procedure SetOutlineWidth(AValue: Integer);
    function MakeButton(AKind: TCWSHelpChromeButton; const AGlyph: string;
      AHandler: TNotifyEvent): TCWSHelpToolButton;
    procedure SetScrollBarsClass(AValue: TCWSHelpScrollBarsClass);
    procedure SetChromePainterClass(AValue: TCWSHelpChromePainterClass);
    procedure SetChromePalette(const AValue: TCWSHelpChromePalette);
    function GetChromePainter: TCWSHelpChromePainter;
    procedure SetButtonsChrome(AChrome: TCWSHelpChrome);
    procedure ApplyChrome;
    procedure ApplyNavChrome;
    procedure RemoveChrome;
    procedure RemoveNavChrome;
    procedure LayoutChromeToolbar;
    procedure LayoutSearchTop(Sender: TObject);
    procedure SplitterPaint(Sender: TObject);
    procedure SplitterMoved(Sender: TObject);
    procedure RepaintNow;
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure PaintResult(ACanvas: TCanvas; AIndex: Integer; const ARect: TRect;
      AStates: TCWSHelpChromeStates);
    procedure TreeNodesRestored(Sender: TObject);
    procedure LayoutToolbar(Sender: TObject);
    procedure UpdateItemHeight;
    procedure UpdateButtons;
    procedure UpdateCount;
    procedure UpdateResultInfo;
    procedure UpdateCrumbs;
    procedure ReleaseProject;
    procedure ActivateProject;
    procedure OpenHome;
    procedure ShowPage(APage: TCWSHelpPage; const AArgument: string = '');
    procedure ShowEmptyPage;
    procedure ProjectChanged(Sender: TObject);
    procedure RebuildTree;
    procedure AddTopicNodes(AParent: TTreeNode; ATopic: TCWSHelpTopic);
    procedure RemoveHeadings;
    procedure AddHeadings;
    procedure RefreshHeadings;
    procedure ExpandTree;
    procedure SyncTree;
    procedure TreeOptionsChange(Sender: TObject);
    function Navigate(ATopic: TCWSHelpTopic; const AAnchor: string): Boolean;
    procedure SaveScrollPosition;
    procedure PushHistory(ATopic: TCWSHelpTopic; const AAnchor: string);
    procedure BackClick(Sender: TObject);
    procedure ForwardClick(Sender: TObject);
    procedure HomeClick(Sender: TObject);
    procedure PrevTopicClick(Sender: TObject);
    procedure NextTopicClick(Sender: TObject);
    procedure NextClick(Sender: TObject);
    procedure PrevClick(Sender: TObject);
    procedure FindChange(Sender: TObject);
    procedure FindKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure FindKeyPress(Sender: TObject; var Key: Char);
    function EditMenuPalette(out APalette: TCWSHelpChromePalette): Boolean;
    procedure EditContextPopup(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
    procedure TreeChange(Sender: TObject; Node: TTreeNode);
    procedure QueryChange(Sender: TObject);
    procedure QueryKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure QueryKeyPress(Sender: TObject; var Key: Char);
    procedure ResultsData(Control: TWinControl; Index: Integer; var Data: string);
    procedure ResultsDrawItem(Control: TWinControl; Index: Integer; Rect: TRect;
      State: TOwnerDrawState);
    procedure ResultsClick(Sender: TObject);
    procedure ResultsKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure OpenResult(AIndex: Integer);
    procedure DrawSnippet(ACanvas: TCanvas; const ARect: TRect;
      const AResult: TCWSHelpSearchResult; AMaxLines: Integer; AMatchColor: TColor = clNone);
    procedure ViewerLinkClick(Sender: TObject; const ATarget: TCWSHelpLinkTarget;
      var AHandled: Boolean);
    procedure ViewerTopicLink(Sender: TObject; const ATopic, AAnchor: string);
    procedure ViewerAppLink(Sender: TObject; const AAction: string; AParams: TStrings);
    procedure ViewerResolveImage(Sender: TObject; const ASource: string;
      var AFileName: string; var AStream: TStream);
    function DoTopicLink(const ATopic, AAnchor: string): Boolean;
    procedure ViewerDocumentChange(Sender: TObject);
    procedure ViewerKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure HookViewer;
    function GetProject: TCWSHelpProject;
    function GetOwnsProject: Boolean;
  protected
    procedure SetParent(AParent: TWinControl); override;
    procedure Loaded; override;
    procedure ChangeScale(M, D: Integer; isDpiChange: Boolean); override;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure CreateWnd; override;
    procedure Resize; override;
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
    /// <summary>Project in use (external, owned or nil).</summary>
    property Project: TCWSHelpProject read GetProject write SetProject;
    /// <summary>True when the project was created by the container (ContentPath
    /// or ResourceName) and is freed by it.</summary>
    property OwnsProject: Boolean read GetOwnsProject;
    /// <summary>Id of the current topic ('' when none is shown).</summary>
    property CurrentTopic: string read FCurrentTopic;
    property Topic: TCWSHelpTopic read FCurrent;
    /// <summary>Colours used with a ChromePainterClass (the native look has those of
    /// Windows or of the VCL style). Assigning them repaints the chrome.</summary>
    property ChromePalette: TCWSHelpChromePalette read FChromePalette write SetChromePalette;
    /// <summary>Own scroll bars over the viewer and, with a ChromePainterClass, over
    /// the contents tree and the search results; nil (default) = native scroll bars.</summary>
    property ScrollBarsClass: TCWSHelpScrollBarsClass read FScrollBarsClass write SetScrollBarsClass;
    /// <summary>Another look of the toolbar, the tabs, the edits and the rows; nil
    /// (default) = the native one.</summary>
    property ChromePainterClass: TCWSHelpChromePainterClass read FChromePainterClass
      write SetChromePainterClass;
    /// <summary>The painter in use (nil without ChromePainterClass). Assign
    /// ChromePalette after changing its colours: that repaints the chrome.</summary>
    property ChromePainter: TCWSHelpChromePainter read GetChromePainter;
    /// <summary>Fires after a change of Texts was applied (used by the help window).</summary>
    property OnTextsChange: TNotifyEvent read FOnTextsChange write FOnTextsChange;
  published
    /// <summary>The inner viewer (configure style, zoom, render mode here).</summary>
    property Viewer: TCWSHelpViewer read FViewer;
    /// <summary>Folder or .zip file with help.json and Markdown topics; the form
    /// designer shows it too.</summary>
    property ContentPath: string read FContentPath write SetContentPath;
    /// <summary>Alias of ContentPath (compatibility).</summary>
    property ContentFolder: string read FContentPath write SetContentPath stored False;
    /// <summary>Name of an RCDATA resource holding a zip with the content.</summary>
    property ResourceName: string read FResourceName write SetResourceName;
    /// <summary>Topic id opened by GoHome; '' = home topic of the project.</summary>
    property HomeTopic: string read FHomeTopic write SetHomeTopic;
    /// <summary>Shows the left panel (Contents / Search tabs).</summary>
    property ShowOutline: Boolean read FShowOutline write SetShowOutline default True;
    property ShowToolbar: Boolean read FShowToolbar write SetShowToolbar default True;
    property OutlineWidth: Integer read GetOutlineWidth write SetOutlineWidth;
    /// <summary>What the contents tree shows and does.</summary>
    property TreeOptions: TCWSHelpTreeOptions read FTreeOptions write SetTreeOptions;
    /// <summary>Language of the captions, prompts and messages, and own texts.</summary>
    property Texts: TCWSHelpTexts read FTexts write SetTexts;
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
    property Align;
    property Anchors;
    property Constraints;
    property Enabled;
    property Font;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property TabOrder;
    property TabStop;
    property Visible;
    property OnEnter;
    property OnExit;
    property OnResize;
  end;

implementation

uses
  System.IOUtils, System.Math, Vcl.Themes,
  CWS.Help.Core.Types, CWS.Help.Core.Content, CWS.Help.Vcl.Canvas, CWS.Help.Vcl.EditMenu;

const
  GlyphBack = #$E72B;
  GlyphForward = #$E72A;
  GlyphHome = #$E80F;
  GlyphUp = #$E70E;
  GlyphDown = #$E70D;
  GlyphPrevTopic = #$E892;
  GlyphNextTopic = #$E893;
  IconFont = 'Segoe MDL2 Assets';
  CrumbSeparator = '  ' + #$203A + '  ';
  Ellipsis = #$2026;
  // logical pixels at the right end of the toolbar, longer texts get more
  FindWidth = 190;
  CountWidth = 64;
  EmptyContainerHint = 'Set **ContentPath** to a folder or a `.zip` file with the help.' + sLineBreak +
    sLineBreak + '*This hint is shown in the designer only.*';

function DpiPx(AControl: TControl; AValue: Integer): Integer;
begin
  Result := MulDiv(AValue, AControl.CurrentPPI, 96);
end;

function TextWidth(AFont: TFont; const AText: string): Integer;
var
  LCanvas: TCanvas;
  LDC: HDC;
begin
  LCanvas := TCanvas.Create;
  LDC := GetDC(0);
  try
    LCanvas.Handle := LDC;
    LCanvas.Font := AFont;
    Result := LCanvas.TextWidth(AText);
    LCanvas.Handle := 0;
  finally
    LCanvas.Free;
    ReleaseDC(0, LDC);
  end;
end;

{ TCWSHelpContainer }

constructor TCWSHelpContainer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle - [csAcceptsControls] + [csOpaque];
  BevelOuter := bvNone;
  ShowCaption := False;
  Width := 720;
  Height := 460;
  FShowOutline := True;
  FShowToolbar := True;
  FHistoryIndex := -1;
  FChromePalette := TCWSHelpChromePalette.System;
  FHistory := TList<THistoryEntry>.Create;
  FNodes := TDictionary<TCWSHelpTopic, TTreeNode>.Create;
  FHeadingNodes := TList<TTreeNode>.Create;
  FAnchorRefs := TObjectList<TAnchorRef>.Create(True);
  FTexts := TCWSHelpTexts.Create(Self);
  FTexts.OnChange := TextsChange;
  FTreeOptions := TCWSHelpTreeOptions.Create(Self);
  FTreeOptions.OnChange := TreeOptionsChange;
  FAppliedOptions := TCWSHelpTreeOptions.Create;

  FToolbar := TPanel.Create(Self);
  FToolbar.Name := 'Toolbar';
  FToolbar.Parent := Self;
  FToolbar.Align := alTop;
  FToolbar.BevelOuter := bvNone;
  FToolbar.ShowCaption := False;
  FToolbar.ParentBackground := False;
  FToolbar.DoubleBuffered := True; // no flicker while the window is resized
  FToolbar.Height := DpiPx(Self, 36);
  FToolbar.OnResize := LayoutToolbar;

  FBackButton := MakeButton(hcbBack, GlyphBack, BackClick);
  FForwardButton := MakeButton(hcbForward, GlyphForward, ForwardClick);
  FHomeButton := MakeButton(hcbHome, GlyphHome, HomeClick);
  FPrevTopicButton := MakeButton(hcbPrevious, GlyphPrevTopic, PrevTopicClick);
  FNextTopicButton := MakeButton(hcbNext, GlyphNextTopic, NextTopicClick);
  FNextButton := MakeButton(hcbFindNext, GlyphDown, NextClick);
  FPrevButton := MakeButton(hcbFindPrevious, GlyphUp, PrevClick);

  FCrumbs := TLabel.Create(Self);
  FCrumbs.Name := 'Breadcrumbs';
  FCrumbs.Caption := ''; // the designer makes the name the text
  FCrumbs.Parent := FToolbar;
  FCrumbs.AutoSize := False;
  FCrumbs.Layout := tlCenter;
  FCrumbs.EllipsisPosition := epEndEllipsis;

  FFindEdit := TCWSHelpEdit.Create(Self);
  FFindEdit.Name := 'FindEdit';
  FFindEdit.Text := '';
  FFindEdit.Parent := FToolbar;
  FFindEdit.OnChange := FindChange;
  FFindEdit.OnKeyDown := FindKeyDown;
  FFindEdit.OnKeyPress := FindKeyPress;
  FFindEdit.OnContextPopup := EditContextPopup;

  FCountLabel := TLabel.Create(Self);
  FCountLabel.Name := 'CountLabel';
  FCountLabel.Caption := '';
  FCountLabel.Parent := FToolbar;
  FCountLabel.AutoSize := False;
  FCountLabel.Layout := tlCenter;

  FNavPanel := TPanel.Create(Self);
  FNavPanel.Name := 'NavPanel';
  FNavPanel.Parent := Self;
  FNavPanel.Align := alLeft;
  FNavPanel.BevelOuter := bvNone;
  FNavPanel.ShowCaption := False;
  FNavPanel.Width := DpiPx(Self, 260);

  FTabs := TCWSHelpPageControl.Create(Self);
  FTabs.Name := 'Tabs';
  FTabs.Parent := FNavPanel;
  FTabs.Align := alClient;

  FSplitter := TSplitter.Create(Self);
  FSplitter.Name := 'Splitter';
  FSplitter.Parent := Self;
  FSplitter.Align := alLeft;
  FSplitter.Width := DpiPx(Self, 5);
  FSplitter.ResizeStyle := rsUpdate;
  FSplitter.Left := FNavPanel.Width;
  FSplitter.OnMoved := SplitterMoved;

  FViewer := TCWSHelpViewer.Create(Self);
  FViewer.Name := 'Viewer';
  FViewer.DesignHint := EmptyContainerHint;
  FViewer.SetSubComponent(True);
  FViewer.Parent := Self;
  FViewer.Align := alClient;
  HookViewer;

  UpdateItemHeight;
  ApplyTexts;
  UpdateButtons;
end;

procedure TCWSHelpContainer.BuildNavTabs;
begin
  FNavBuilt := True;
  FTreeSheet := TCWSHelpTabSheet.Create(Self);
  FTreeSheet.Name := 'ContentsSheet';
  FTreeSheet.PageControl := FTabs;

  FSearchSheet := TCWSHelpTabSheet.Create(Self);
  FSearchSheet.Name := 'SearchSheet';
  FSearchSheet.PageControl := FTabs;

  FTree := TCWSHelpTreeView.CreateFor(Self, FTreeOptions);
  FTree.Name := 'Tree';
  FTree.Parent := FTreeSheet;
  FTree.Align := alClient;
  FTree.ReadOnly := True;
  FTree.HideSelection := False;
  FTree.ShowLines := False;
  FTree.RowSelect := True;
  FTree.BorderStyle := bsNone;
  FTree.OnChange := TreeChange;
  FTree.DetailClass := TAnchorRef;
  FTree.OnNodesRestored := TreeNodesRestored;

  FSearchTop := TPanel.Create(Self);
  FSearchTop.Name := 'SearchTop';
  FSearchTop.Parent := FSearchSheet;
  FSearchTop.Align := alTop;
  FSearchTop.BevelOuter := bvNone;
  FSearchTop.ShowCaption := False;
  FSearchTop.ParentBackground := False;
  FSearchTop.Height := DpiPx(Self, 30);

  FQueryEdit := TCWSHelpEdit.Create(Self);
  FQueryEdit.Name := 'QueryEdit';
  FQueryEdit.Text := '';
  FQueryEdit.Parent := FSearchTop;
  FQueryEdit.Align := alClient;
  FQueryEdit.AlignWithMargins := True;
  FQueryEdit.Margins.SetBounds(2, 2, 2, 2);
  FQueryEdit.OnChange := QueryChange;
  FQueryEdit.OnKeyDown := QueryKeyDown;
  FQueryEdit.OnKeyPress := QueryKeyPress;
  FQueryEdit.OnContextPopup := EditContextPopup;

  FResultInfo := TLabel.Create(Self);
  FResultInfo.Name := 'ResultInfo';
  FResultInfo.Parent := FSearchSheet;
  FResultInfo.Align := alTop;
  FResultInfo.AlignWithMargins := True;
  FResultInfo.Margins.SetBounds(6, 2, 2, 2);
  FResultInfo.Caption := '';

  FResultList := TCWSHelpListBox.Create(Self);
  FResultList.Name := 'Results';
  FResultList.Parent := FSearchSheet;
  FResultList.Align := alClient;
  FResultList.BorderStyle := bsNone;
  FResultList.Style := lbVirtualOwnerDraw;
  FResultList.OnData := ResultsData;
  FResultList.OnDrawItem := ResultsDrawItem;
  FResultList.OnClick := ResultsClick;
  FResultList.OnKeyDown := ResultsKeyDown;
  FResultList.OnPaintRow := PaintResult;
  ApplyTexts;
  UpdateItemHeight;
  ApplyNavChrome;
end;

procedure TCWSHelpContainer.SetParent(AParent: TWinControl);
begin
  inherited SetParent(AParent);
  if (AParent <> nil) and not FNavBuilt then
  begin
    BuildNavTabs;
    if FPendingReload and not (csLoading in ComponentState) then
    begin
      FPendingReload := False;
      Reload;
    end;
  end;
end;

destructor TCWSHelpContainer.Destroy;
begin
  FDestroying := True;
  if FViewer <> nil then
  begin
    FViewer.OnLinkClick := nil;
    FViewer.OnTopicLink := nil;
    FViewer.OnAppLink := nil;
    FViewer.OnResolveImage := nil;
    FViewer.OnDocumentChange := nil;
    FViewer.OnKeyDown := nil;
  end;
  if FTree <> nil then
  begin
    FTree.OnChange := nil;
    FTree.OnNodesRestored := nil;
  end;
  ReleaseProject;
  FHistory.Free;
  FNodes.Free;
  FHeadingNodes.Free;
  FAnchorRefs.Free;
  FTreeOptions.OnChange := nil;
  FTexts.OnChange := nil;
  FEditMenu.Free;
  inherited; // destroys the controls that use FChrome and FTreeOptions
  FChrome.Free;
  FAppliedOptions.Free;
  FTreeOptions.Free;
  FTexts.Free;
end;

procedure TCWSHelpContainer.HookViewer;
begin
  FViewer.OnLinkClick := ViewerLinkClick;
  FViewer.OnTopicLink := ViewerTopicLink;
  FViewer.OnAppLink := ViewerAppLink;
  FViewer.OnResolveImage := ViewerResolveImage;
  FViewer.OnDocumentChange := ViewerDocumentChange;
  FViewer.OnKeyDown := ViewerKeyDown;
end;

function TCWSHelpContainer.MakeButton(AKind: TCWSHelpChromeButton; const AGlyph: string;
  AHandler: TNotifyEvent): TCWSHelpToolButton;
begin
  Result := TCWSHelpToolButton.Create(Self);
  Result.Parent := FToolbar;
  Result.Kind := AKind;
  Result.Flat := True;
  Result.Caption := AGlyph;
  Result.Font.Name := IconFont;
  Result.Font.Size := 11;
  Result.ShowHint := True;
  Result.OnClick := AHandler;
end;

procedure TCWSHelpContainer.Loaded;
begin
  inherited Loaded;
  HookViewer;
  ApplyTexts;
  UpdateItemHeight;
  Reload;
end;

procedure TCWSHelpContainer.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  // the VCL sets it with csAcceptsControls only; without it the background of the
  // container is painted over the tree and the toolbar
  Params.Style := Params.Style or WS_CLIPCHILDREN;
end;

procedure TCWSHelpContainer.CreateWnd;
begin
  inherited CreateWnd;
  UpdateItemHeight;
end;

procedure TCWSHelpContainer.Resize;
begin
  inherited Resize;
  RepaintNow;
end;

/// <summary>Paints the controls at their new size at once: WM_PAINT waits until no
/// other message is left, which is too late while the user drags an edge.</summary>
procedure TCWSHelpContainer.RepaintNow;
begin
  if HandleAllocated and not FDestroying and ([csLoading, csDestroying] * ComponentState = []) then
    RedrawWindow(Handle, nil, 0, RDW_UPDATENOW or RDW_ALLCHILDREN);
end;

procedure TCWSHelpContainer.SplitterMoved(Sender: TObject);
begin
  RepaintNow;
end;

procedure TCWSHelpContainer.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  // the controls cover the container, the painted splitter included
  if FChrome <> nil then
    Message.Result := 1
  else
    inherited;
end;

procedure TCWSHelpContainer.ChangeScale(M, D: Integer; isDpiChange: Boolean);
begin
  inherited ChangeScale(M, D, isDpiChange);
  LayoutToolbar(nil);
  UpdateItemHeight;
  ApplyChrome;
end;

{ Layout }

/// <summary>The match count and the find edit are as wide as their texts need, the edit
/// only as far as there is room.</summary>
procedure TCWSHelpContainer.LayoutToolbar(Sender: TObject);
var
  LGap, LButton, LHeight, LLeft, LRight, LCount, LEditHeight, LEditWidth, LCrumbRight: Integer;
begin
  if (FToolbar = nil) or (FCountLabel = nil) then
    Exit;
  if FChrome <> nil then
  begin
    LayoutChromeToolbar;
    Exit;
  end;
  LGap := DpiPx(Self, 4);
  LHeight := FToolbar.Height;
  LButton := Max(DpiPx(Self, 28), LHeight - 2 * LGap);
  LLeft := LGap;
  FBackButton.SetBounds(LLeft, (LHeight - LButton) div 2, LButton, LButton);
  Inc(LLeft, LButton);
  FForwardButton.SetBounds(LLeft, (LHeight - LButton) div 2, LButton, LButton);
  Inc(LLeft, LButton);
  FHomeButton.SetBounds(LLeft, (LHeight - LButton) div 2, LButton, LButton);
  Inc(LLeft, LButton + LGap);
  FPrevTopicButton.SetBounds(LLeft, (LHeight - LButton) div 2, LButton, LButton);
  Inc(LLeft, LButton);
  FNextTopicButton.SetBounds(LLeft, (LHeight - LButton) div 2, LButton, LButton);
  Inc(LLeft, LButton + LGap);

  LRight := FToolbar.Width - LGap;
  LCount := Max(DpiPx(Self, CountWidth), TextWidth(FCountLabel.Font, FTexts.NoMatches));
  FCountLabel.SetBounds(LRight - LCount, 0, LCount, LHeight);
  FCountLabel.Alignment := taRightJustify;
  LRight := FCountLabel.Left - LGap;
  FNextButton.SetBounds(LRight - LButton, (LHeight - LButton) div 2, LButton, LButton);
  FPrevButton.SetBounds(FNextButton.Left - LButton, (LHeight - LButton) div 2, LButton, LButton);
  LRight := FPrevButton.Left - LGap;
  LEditHeight := FFindEdit.Height;
  LEditWidth := Max(DpiPx(Self, FindWidth), TextWidth(FFindEdit.Font, FFindEdit.Prompt) +
    DpiPx(Self, 16));
  LEditWidth := Min(LEditWidth, Max(DpiPx(Self, 80), (LRight - LLeft) div 2));
  FFindEdit.SetBounds(LRight - LEditWidth, (LHeight - LEditHeight) div 2, LEditWidth, LEditHeight);
  LCrumbRight := FFindEdit.Left - LGap;
  FCrumbs.SetBounds(LLeft, 0, Max(0, LCrumbRight - LLeft), LHeight);
end;

procedure TCWSHelpContainer.LayoutChromeToolbar;
var
  LPad, LButton, LHeight, LTop, LLeft, LRight, LWidth, LCount: Integer;

  procedure PlaceButton(AButton: TCWSHelpToolButton; AGap: Integer);
  begin
    AButton.SetBounds(LLeft, LTop, LButton, LHeight);
    Inc(LLeft, LButton + AGap);
  end;

begin
  LPad := FChrome.Px(FChrome.Metrics.ToolbarPadding);
  LButton := FChrome.Px(FChrome.Metrics.ButtonWidth);
  LHeight := FChrome.Px(FChrome.Metrics.ControlHeight);
  LTop := LPad;
  LLeft := LPad;
  PlaceButton(FBackButton, 0);
  PlaceButton(FForwardButton, 0);
  PlaceButton(FHomeButton, LPad);
  PlaceButton(FPrevTopicButton, 0);
  PlaceButton(FNextTopicButton, LPad);

  LRight := FToolbar.Width - LPad;
  FNextButton.SetBounds(LRight - LButton, LTop, LButton, LHeight);
  FPrevButton.SetBounds(FNextButton.Left - LButton, LTop, LButton, LHeight);
  LRight := FPrevButton.Left - LPad div 2;
  LCount := Max(FChrome.Px(CountWidth), TextWidth(FCountLabel.Font, FTexts.NoMatches));
  LWidth := Max(FChrome.Px(FindWidth), TextWidth(FFindEdit.Font, FFindEdit.Prompt) +
    FChrome.Px(FChrome.Metrics.EditPaddingLeft + FChrome.Metrics.EditPaddingRight + 6));
  LWidth := Min(LWidth, Max(FChrome.Px(100), (LRight - LLeft - LCount) div 2));
  if FFindFrame <> nil then
    FFindFrame.SetBounds(LRight - LWidth, LTop, LWidth, LHeight);
  FCountLabel.Alignment := taRightJustify;
  FCountLabel.SetBounds(LRight - LWidth - LPad - LCount, LTop, LCount, LHeight);
  FCrumbs.SetBounds(LLeft, LTop, Max(0, FCountLabel.Left - LPad - LLeft), LHeight);
end;

{ Painted chrome }

function TCWSHelpContainer.GetChromePainter: TCWSHelpChromePainter;
begin
  Result := nil;
  if FChrome <> nil then
    Result := FChrome.Painter;
end;

procedure TCWSHelpContainer.SetScrollBarsClass(AValue: TCWSHelpScrollBarsClass);
begin
  if FScrollBarsClass = AValue then
    Exit;
  FScrollBarsClass := AValue;
  FViewer.ScrollBarsClass := AValue;
  ApplyChrome;
end;

procedure TCWSHelpContainer.SetChromePainterClass(AValue: TCWSHelpChromePainterClass);
begin
  if FChromePainterClass = AValue then
    Exit;
  RemoveChrome;
  FChromePainterClass := AValue;
  if AValue <> nil then
  begin
    FChrome := TCWSHelpChrome.Create(AValue, FChromePalette);
    ApplyChrome;
  end;
end;

procedure TCWSHelpContainer.SetChromePalette(const AValue: TCWSHelpChromePalette);
begin
  FChromePalette := AValue;
  if FChrome <> nil then
  begin
    FChrome.Palette := AValue;
    ApplyChrome;
  end;
end;

procedure TCWSHelpContainer.SetButtonsChrome(AChrome: TCWSHelpChrome);
begin
  FBackButton.Chrome := AChrome;
  FForwardButton.Chrome := AChrome;
  FHomeButton.Chrome := AChrome;
  FPrevTopicButton.Chrome := AChrome;
  FNextTopicButton.Chrome := AChrome;
  FPrevButton.Chrome := AChrome;
  FNextButton.Chrome := AChrome;
end;

/// <summary>Sizes, fonts and colours of the painted chrome (idempotent; does nothing
/// without a painter).</summary>
procedure TCWSHelpContainer.ApplyChrome;
begin
  if (FChrome = nil) or FDestroying then
    Exit;
  FChrome.Update(CurrentPPI);
  FToolbar.StyleElements := [];
  FToolbar.Color := FChrome.Palette.Panel;
  SetButtonsChrome(FChrome);
  FCrumbs.StyleElements := [];
  FChrome.SetFont(FCrumbs.Font, True, FChrome.Palette.TextDim);
  FCountLabel.StyleElements := [];
  FChrome.SetFont(FCountLabel.Font, True, FChrome.Palette.TextDim);
  if FFindFrame = nil then
    FFindFrame := TCWSHelpEditFrame.CreateFor(FFindEdit, hceFind, FChrome);
  if FToolbarLine = nil then
  begin
    FToolbarLine := TCWSHelpChromeLine.Create(Self);
    FToolbarLine.Parent := FToolbar;
    FToolbarLine.Align := alBottom;
  end;
  FToolbarLine.Height := Max(1, FChrome.Px(1));
  FToolbarLine.Color := FChrome.Palette.Border;
  FToolbar.Height := FChrome.Px(FChrome.Metrics.ControlHeight) +
    2 * FChrome.Px(FChrome.Metrics.ToolbarPadding) + FToolbarLine.Height;
  FFindFrame.ApplyChrome; // its font first
  LayoutToolbar(nil);

  FNavPanel.StyleElements := [];
  FNavPanel.ParentBackground := False;
  FNavPanel.Color := FChrome.Palette.Panel;
  FSplitter.OnPaint := SplitterPaint;
  FSplitter.Invalidate;
  FToolbar.Invalidate;
  ApplyNavChrome;
end;

/// <summary>The part of ApplyChrome for the controls of BuildNavTabs.</summary>
procedure TCWSHelpContainer.ApplyNavChrome;
begin
  if (FChrome = nil) or not FNavBuilt then
    Exit;
  if FTabBar = nil then
  begin
    FTabBar := TCWSHelpTabBar.CreateFor(FTabs, FChrome);
    FTabBar.Parent := FNavPanel;
    FTabBar.Align := alTop;
    FTabBar.TabOrder := 0;
  end;
  FTabBar.Height := FChrome.Px(FChrome.Metrics.TabBarHeight);
  FTabBar.Invalidate;
  FTabs.Chrome := FChrome;
  FTree.SetChrome(FChrome, FScrollBarsClass);

  FSearchTop.StyleElements := [];
  FSearchTop.DoubleBuffered := True;
  FSearchTop.Color := FChrome.Palette.Panel;
  if FQueryFrame = nil then
  begin
    FQueryEdit.Align := alNone;
    FQueryFrame := TCWSHelpEditFrame.CreateFor(FQueryEdit, hceSearch, FChrome);
  end;
  FSearchTop.OnResize := LayoutSearchTop;
  FSearchTop.Height := FChrome.Px(FChrome.Metrics.ControlHeight) + FChrome.Px(8) + FChrome.Px(4);
  LayoutSearchTop(nil);
  FQueryFrame.ApplyChrome;
  FResultInfo.StyleElements := [];
  FChrome.SetFont(FResultInfo.Font, True, FChrome.Palette.TextDim);
  FResultInfo.Margins.SetBounds(FChrome.Px(10), FChrome.Px(4), FChrome.Px(4), FChrome.Px(4));
  FResultInfo.Top := FSearchTop.Height; // below the edit
  FResultList.SetChrome(FChrome, FScrollBarsClass);
  UpdateItemHeight;
  FSearchSheet.Invalidate;
end;

/// <summary>Back to the native controls as the constructor made them.</summary>
procedure TCWSHelpContainer.RemoveChrome;
const
  AllElements = [seFont, seClient, seBorder];
begin
  if FChrome = nil then
    Exit;
  RemoveNavChrome;
  SetButtonsChrome(nil);
  FreeAndNil(FFindFrame);
  FreeAndNil(FToolbarLine);
  FToolbar.StyleElements := AllElements;
  FToolbar.Color := clBtnFace;
  FCrumbs.StyleElements := AllElements;
  FCrumbs.ParentFont := True;
  FCountLabel.StyleElements := AllElements;
  FCountLabel.ParentFont := True;
  FNavPanel.StyleElements := AllElements;
  FNavPanel.Color := clBtnFace;
  FNavPanel.ParentBackground := True;
  FSplitter.OnPaint := nil;
  FreeAndNil(FChrome);
  FToolbar.Height := DpiPx(Self, 36);
  LayoutToolbar(nil);
  UpdateItemHeight;
  Invalidate;
end;

procedure TCWSHelpContainer.RemoveNavChrome;
const
  AllElements = [seFont, seClient, seBorder];
begin
  if not FNavBuilt then
    Exit;
  FreeAndNil(FTabBar);
  FTabs.Chrome := nil;
  FTree.SetChrome(nil, nil);
  FreeAndNil(FQueryFrame);
  FSearchTop.OnResize := nil;
  FSearchTop.StyleElements := AllElements;
  FSearchTop.ParentDoubleBuffered := True;
  FSearchTop.Color := clBtnFace;
  FSearchTop.Height := DpiPx(Self, 30);
  FQueryEdit.Align := alClient;
  FResultInfo.StyleElements := AllElements;
  FResultInfo.ParentFont := True;
  FResultInfo.Margins.SetBounds(DpiPx(Self, 6), DpiPx(Self, 2), DpiPx(Self, 2), DpiPx(Self, 2));
  FResultInfo.Top := -1; // above the edit
  FResultList.SetChrome(nil, nil);
end;

procedure TCWSHelpContainer.LayoutSearchTop(Sender: TObject);
var
  LPad: Integer;
begin
  if FQueryFrame = nil then
    Exit;
  LPad := FChrome.Px(8);
  FQueryFrame.SetBounds(LPad, LPad, Max(0, FSearchTop.Width - LPad - FChrome.Px(4)),
    FChrome.Px(FChrome.Metrics.ControlHeight));
end;

procedure TCWSHelpContainer.SplitterPaint(Sender: TObject);
var
  LRect: TRect;
begin
  LRect := FSplitter.ClientRect;
  FSplitter.Canvas.Brush.Style := bsSolid;
  FSplitter.Canvas.Brush.Color := FChrome.Palette.Panel;
  FSplitter.Canvas.FillRect(LRect);
  LRect.Left := LRect.Right - Max(1, FChrome.Px(1));
  FSplitter.Canvas.Brush.Color := FChrome.Palette.Border;
  FSplitter.Canvas.FillRect(LRect);
end;

procedure TCWSHelpContainer.PaintResult(ACanvas: TCanvas; AIndex: Integer; const ARect: TRect;
  AStates: TCWSHelpChromeStates);
var
  LResult: TCWSHelpSearchResult;
  LRect: TRect;
begin
  FChrome.Painter.PaintRow(ACanvas, ARect, AStates);
  if (AIndex < 0) or (AIndex >= Length(FResults)) then
    Exit;
  LResult := FResults[AIndex];
  LRect := ARect;
  Inc(LRect.Left, FChrome.Px(16));
  Dec(LRect.Right, FChrome.Px(16));
  Inc(LRect.Top, FChrome.Px(8));
  ACanvas.Brush.Style := bsClear;

  LRect.Height := FChrome.Px(20);
  FChrome.SetFont(ACanvas.Font, False, FChrome.Palette.Text);
  ACanvas.Font.Style := [fsBold];
  DrawText(ACanvas.Handle, PChar(LResult.Topic.Title), -1, LRect,
    DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX or DT_END_ELLIPSIS);
  LRect.Top := LRect.Bottom;

  if LResult.Heading <> '' then
  begin
    LRect.Height := FChrome.Px(17);
    FChrome.SetFont(ACanvas.Font, True, FChrome.Palette.Accent);
    DrawText(ACanvas.Handle, PChar(LResult.Heading), -1, LRect,
      DT_SINGLELINE or DT_VCENTER or DT_NOPREFIX or DT_END_ELLIPSIS);
    LRect.Top := LRect.Bottom;
  end;

  LRect.Bottom := ARect.Bottom - FChrome.Px(4);
  FChrome.SetFont(ACanvas.Font, True, FChrome.Palette.TextDim);
  DrawSnippet(ACanvas, LRect, LResult, 2, FChrome.Palette.Accent);
end;

{ Layout of the native controls }

procedure TCWSHelpContainer.UpdateItemHeight;
var
  LCanvas: TCanvas;
  LHeight: Integer;
begin
  if FResultList = nil then
    Exit;
  if FChrome <> nil then
  begin
    LHeight := FChrome.Px(FChrome.Metrics.ResultHeight);
    if FResultList.ItemHeight <> LHeight then
      FResultList.ItemHeight := LHeight;
    Exit;
  end;
  LCanvas := FResultList.Canvas;
  LCanvas.Font.Assign(FResultList.Font);
  LHeight := LCanvas.TextHeight('Ag');
  FResultList.ItemHeight := 3 * LHeight + DpiPx(Self, 12);
end;

procedure TCWSHelpContainer.UpdateButtons;
begin
  FBackButton.Enabled := CanGoBack;
  FForwardButton.Enabled := CanGoForward;
  FHomeButton.Enabled := FActive <> nil;
  FPrevTopicButton.Enabled := (FActive <> nil) and (FCurrent <> nil) and
    (FActive.PreviousTopic(FCurrent) <> nil);
  FNextTopicButton.Enabled := (FActive <> nil) and (FCurrent <> nil) and
    (FActive.NextTopic(FCurrent) <> nil);
end;

procedure TCWSHelpContainer.UpdateCount;
begin
  if FFindEdit.Text = '' then
    FCountLabel.Caption := ''
  else if FViewer.MatchCount = 0 then
    FCountLabel.Caption := FTexts.NoMatches
  else
    FCountLabel.Caption := Format('%d / %d', [FViewer.CurrentMatch + 1, FViewer.MatchCount]);
  FPrevButton.Enabled := FViewer.MatchCount > 0;
  FNextButton.Enabled := FViewer.MatchCount > 0;
end;

procedure TCWSHelpContainer.UpdateCrumbs;
var
  LPath: TArray<TCWSHelpTopic>;
  LTopic: TCWSHelpTopic;
  LText: string;
begin
  LText := '';
  if (FActive <> nil) and (FCurrent <> nil) then
  begin
    LPath := FActive.Breadcrumbs(FCurrent);
    for LTopic in LPath do
    begin
      if LText <> '' then
        LText := LText + CrumbSeparator;
      LText := LText + LTopic.Title;
    end;
  end;
  FCrumbs.Caption := LText;
  FCrumbs.Hint := LText;
  FCrumbs.ShowHint := True;
end;

procedure TCWSHelpContainer.SetShowOutline(AValue: Boolean);
begin
  if FShowOutline <> AValue then
  begin
    FShowOutline := AValue;
    FNavPanel.Visible := AValue;
    FSplitter.Visible := AValue;
    if AValue then
      FSplitter.Left := FNavPanel.Width;
  end;
end;

procedure TCWSHelpContainer.SetTreeOptions(AValue: TCWSHelpTreeOptions);
begin
  FTreeOptions.Assign(AValue);
end;

procedure TCWSHelpContainer.SetTexts(AValue: TCWSHelpTexts);
begin
  FTexts.Assign(AValue);
end;

procedure TCWSHelpContainer.TextsChange(Sender: TObject);
begin
  if FDestroying or (csLoading in ComponentState) then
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
  FBackButton.Hint := FTexts.BackHint;
  FForwardButton.Hint := FTexts.ForwardHint;
  FHomeButton.Hint := FTexts.Home;
  FPrevTopicButton.Hint := FTexts.PreviousTopic;
  FNextTopicButton.Hint := FTexts.NextTopic;
  FNextButton.Hint := FTexts.FindNext + ' (F3)';
  FPrevButton.Hint := FTexts.FindPrevious + ' (Shift+F3)';
  FFindEdit.Prompt := FTexts.FindInTopic + ' (Ctrl+F)';
  if FNavBuilt then
  begin
    FTreeSheet.Caption := FTexts.Contents;
    FSearchSheet.Caption := FTexts.Search;
    if FTabBar <> nil then
      FTabBar.Invalidate;
    FQueryEdit.Prompt := FTexts.SearchAllTopics;
    if FResultInfo.Caption <> '' then
      UpdateResultInfo;
  end;
  UpdateCount;
  LayoutToolbar(nil);
end;

procedure TCWSHelpContainer.SetShowToolbar(AValue: Boolean);
begin
  if FShowToolbar <> AValue then
  begin
    FShowToolbar := AValue;
    FToolbar.Visible := AValue;
  end;
end;

function TCWSHelpContainer.GetOutlineWidth: Integer;
begin
  Result := FNavPanel.Width;
end;

procedure TCWSHelpContainer.SetOutlineWidth(AValue: Integer);
begin
  FNavPanel.Width := Max(80, AValue);
end;

procedure TCWSHelpContainer.SetHomeTopic(const AValue: string);
begin
  FHomeTopic := AValue;
  if (csDesigning in ComponentState) and not (csLoading in ComponentState) then
    Reload;
end;

{ Project handling }

function TCWSHelpContainer.GetProject: TCWSHelpProject;
begin
  Result := FActive;
end;

function TCWSHelpContainer.GetOwnsProject: Boolean;
begin
  Result := (FActive <> nil) and (FActive = FOwnedProject);
end;

procedure TCWSHelpContainer.SetProject(AValue: TCWSHelpProject);
begin
  if FExternalProject <> AValue then
  begin
    FExternalProject := AValue;
    if not (csLoading in ComponentState) and not (csDesigning in ComponentState) then
      Reload;
  end;
end;

procedure TCWSHelpContainer.SetContentPath(const AValue: string);
begin
  if FContentPath <> AValue then
  begin
    FContentPath := AValue;
    if not (csLoading in ComponentState) then
      Reload;
  end;
end;

procedure TCWSHelpContainer.SetResourceName(const AValue: string);
begin
  if FResourceName <> AValue then
  begin
    FResourceName := AValue;
    if not (csLoading in ComponentState) then
      Reload;
  end;
end;

procedure TCWSHelpContainer.ReleaseProject;
begin
  if FDestroying then
  begin
    // the child controls are destroyed right after; only drop what we own
    if FOwnedProject <> nil then
      FOwnedProject.OnChange := nil;
    FreeAndNil(FSearchIndex);
    FActive := nil;
    FreeAndNil(FOwnedProject);
    Exit;
  end;
  if FViewer <> nil then
    FViewer.DetachProject(FActive);
  if FOwnedProject <> nil then
    FOwnedProject.OnChange := nil;
  FreeAndNil(FSearchIndex);
  FResults := nil;
  if FResultList <> nil then
  begin
    FResultList.Count := 0;
    FResultInfo.Caption := '';
  end;
  FNodes.Clear;
  FHeadingNodes.Clear;
  FAnchorRefs.Clear;
  FTreeTopic := nil;
  if (FTree <> nil) and not (csDestroying in ComponentState) then
  begin
    FUpdatingTree := True;
    try
      FTree.Items.Clear;
    finally
      FUpdatingTree := False;
    end;
  end;
  FHistory.Clear;
  FHistoryIndex := -1;
  FCurrent := nil;
  FCurrentTopic := '';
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

procedure TCWSHelpContainer.Reload;
var
  LSource: TCWSHelpContentSource;
  LPath: string;
  LDesigning: Boolean;
begin
  if not FNavBuilt then
  begin
    FPendingReload := True;
    Exit;
  end;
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
      LSource := TCWSHelpResourceSource.Create(FResourceName);
      FOwnedProject := TCWSHelpProject.Create(LSource, True);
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
  RebuildTree;
  UpdateButtons;
  UpdateCrumbs;
  OpenHome;
end;

/// <summary>The end of Reload: a home topic that cannot be read is a message.</summary>
procedure TCWSHelpContainer.OpenHome;
begin
  if FActive = nil then
    Exit;
  try
    GoHome;
    if FCurrent = nil then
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
  FCurrent := nil;
  FCurrentTopic := '';
  // the results refer to topics that may be gone: search again
  FSearchIndex.Invalidate;
  QueryChange(nil);
  RebuildTree;
  GoHome;
  if FCurrent = nil then
    ShowEmptyPage;
end;

procedure TCWSHelpContainer.ProjectChanged(Sender: TObject);
begin
  if Sender = FActive then
    RefreshProject;
end;

{ Tree }

procedure TCWSHelpContainer.AddTopicNodes(AParent: TTreeNode; ATopic: TCWSHelpTopic);
var
  LNode: TTreeNode;
  LIndex: Integer;
begin
  LNode := FTree.Items.AddChildObject(AParent, ATopic.Title, ATopic);
  FNodes.AddOrSetValue(ATopic, LNode);
  for LIndex := 0 to ATopic.ChildCount - 1 do
    AddTopicNodes(LNode, ATopic[LIndex]);
end;

procedure TCWSHelpContainer.RebuildTree;
var
  LIndex: Integer;
begin
  FUpdatingTree := True;
  FTree.Items.BeginUpdate;
  try
    FTree.Items.Clear;
    FNodes.Clear;
    FHeadingNodes.Clear;
    FAnchorRefs.Clear;
    FTreeTopic := nil;
    if FActive <> nil then
    begin
      for LIndex := 0 to FActive.RootCount - 1 do
        AddTopicNodes(nil, FActive.Roots[LIndex]);
      if FTreeOptions.ExpandOnLoad or not FTreeOptions.ShowExpandButtons then
        FTree.FullExpand;
      if FTree.Items.Count > 0 then
        FTree.TopItem := FTree.Items[0];
    end;
  finally
    FTree.Items.EndUpdate;
    FUpdatingTree := False;
  end;
end;

procedure TCWSHelpContainer.RemoveHeadings;
var
  LNode: TTreeNode;
begin
  for LNode in FHeadingNodes do
    LNode.Delete;
  FHeadingNodes.Clear;
  FAnchorRefs.Clear;
end;

/// <summary>The headings of FTreeTopic, above the topics below it.</summary>
procedure TCWSHelpContainer.AddHeadings;
var
  LNode, LChild: TTreeNode;
  LDocument, LParsed: TCWSHelpDocument;
  LHeadings: TArray<TCWSHelpHeading>;
  LIndex: Integer;
  LRef: TAnchorRef;
begin
  if (FTreeTopic = nil) or not FTreeOptions.ShowHeadings or
    not FNodes.TryGetValue(FTreeTopic, LNode) then
    Exit;
  LParsed := nil;
  try
    if FTreeTopic = FCurrent then
      LDocument := FViewer.Document
    else
    begin
      // no GetDocument: it could free the document of the viewer (CacheSize)
      LParsed := FActive.ParseTopic(FTreeTopic);
      LDocument := LParsed;
    end;
    LHeadings := FTreeOptions.Headings(LDocument);
    for LIndex := High(LHeadings) downto 0 do
    begin
      LRef := TAnchorRef.Create;
      LRef.AnchorId := LHeadings[LIndex].AnchorId;
      FAnchorRefs.Add(LRef);
      LChild := FTree.Items.AddChildObjectFirst(LNode, LHeadings[LIndex].PlainText, LRef);
      FHeadingNodes.Insert(0, LChild);
    end;
  finally
    LParsed.Free;
  end;
end;

/// <summary>Makes FCurrent the topic of the tree.</summary>
procedure TCWSHelpContainer.SyncTree;
var
  LNode: TTreeNode;
  LExpand: Boolean;
begin
  if FUpdatingTree then
    Exit;
  // the first topic after loading is always shown
  if not FTreeOptions.SyncSelection and not FTreeChoice and (FTreeTopic <> nil) then
  begin
    FTree.SelectionMoved := True;
    Exit;
  end;
  if FNodes.Count > 0 then
    FTree.HandleNeeded; // a window that is created again replaces the nodes
  FUpdatingTree := True;
  FTree.Items.BeginUpdate;
  try
    LExpand := FTreeOptions.ExpandCurrent or not FTreeOptions.ShowExpandButtons or
      ((FTreeTopic = FCurrent) and (FCurrent <> nil) and
      FNodes.TryGetValue(FCurrent, LNode) and LNode.Expanded);
    RemoveHeadings;
    FTreeTopic := FCurrent;
    if (FCurrent = nil) or not FNodes.TryGetValue(FCurrent, LNode) then
      Exit;
    AddHeadings;
    if LExpand or (FCurrent.ChildCount = 0) then
      LNode.Expanded := LExpand;
    FTree.Selected := LNode;
    LNode.MakeVisible;
    FTree.SelectionMoved := False;
  finally
    FTree.Items.EndUpdate;
    FUpdatingTree := False;
  end;
end;

/// <summary>Other headings below the same topic; the rest of the tree stays as it is.</summary>
procedure TCWSHelpContainer.RefreshHeadings;
var
  LNode, LHeading, LTop: TTreeNode;
  LSelected: string;
  LExpanded: Boolean;
begin
  if (FTreeTopic = nil) or not FNodes.TryGetValue(FTreeTopic, LNode) then
    Exit;
  FUpdatingTree := True;
  FTree.Items.BeginUpdate;
  try
    LSelected := '';
    LHeading := FTree.Selected;
    if (LHeading <> nil) and (TObject(LHeading.Data) is TAnchorRef) then
      LSelected := TAnchorRef(LHeading.Data).AnchorId;
    LTop := FTree.TopItem;
    if (LTop <> nil) and (TObject(LTop.Data) is TAnchorRef) then
      LTop := LNode;
    LExpanded := LNode.Expanded or ((FHeadingNodes.Count = 0) and FTreeOptions.ExpandCurrent);
    RemoveHeadings;
    AddHeadings;
    LNode.Expanded := LExpanded or not FTreeOptions.ShowExpandButtons;
    if LSelected <> '' then
    begin
      FTree.Selected := LNode;
      for LHeading in FHeadingNodes do
        if TAnchorRef(LHeading.Data).AnchorId = LSelected then
          FTree.Selected := LHeading;
    end;
    if LTop <> nil then
      FTree.TopItem := LTop;
  finally
    FTree.Items.EndUpdate;
    FUpdatingTree := False;
  end;
end;

/// <summary>Opens the tree as after loading; the selection stays.</summary>
procedure TCWSHelpContainer.ExpandTree;
var
  LNode, LSelected: TTreeNode;
begin
  FUpdatingTree := True;
  FTree.Items.BeginUpdate;
  try
    LSelected := FTree.Selected;
    if FTreeOptions.ExpandOnLoad or not FTreeOptions.ShowExpandButtons then
      FTree.FullExpand
    else
    begin
      FTree.FullCollapse;
      if FTreeOptions.ExpandCurrent and (FTreeTopic <> nil) and
        FNodes.TryGetValue(FTreeTopic, LNode) then
        LNode.Expanded := True;
    end;
    FTree.Selected := LSelected; // opens the path to it
    if LSelected <> nil then
      LSelected.MakeVisible;
  finally
    FTree.Items.EndUpdate;
    FUpdatingTree := False;
  end;
end;

procedure TCWSHelpContainer.TreeOptionsChange(Sender: TObject);
var
  LHeadings, LExpand, LCurrent, LSync: Boolean;
  LNode: TTreeNode;
begin
  LHeadings := not FTreeOptions.SameHeadings(FAppliedOptions);
  LExpand := (FTreeOptions.ExpandOnLoad <> FAppliedOptions.ExpandOnLoad) or
    (FAppliedOptions.ShowExpandButtons and not FTreeOptions.ShowExpandButtons);
  LCurrent := FTreeOptions.ExpandCurrent and not FAppliedOptions.ExpandCurrent;
  LSync := FTreeOptions.SyncSelection and (FTreeTopic <> FCurrent);
  FAppliedOptions.Assign(FTreeOptions);
  if not FNavBuilt or FDestroying then
    Exit;
  FTree.ApplyOptions;
  if FUpdatingTree or (FTree.Items.Count = 0) then
    Exit;
  if LSync or LHeadings or LExpand or LCurrent then
    FTree.HandleNeeded;
  if LSync then
    SyncTree
  else if LHeadings then
    RefreshHeadings;
  if LExpand then
    ExpandTree
  else if LCurrent and (FTreeTopic <> nil) and
    FNodes.TryGetValue(FTreeTopic, LNode) then
    LNode.Expanded := True;
end;

procedure TCWSHelpContainer.TreeChange(Sender: TObject; Node: TTreeNode);
var
  LObject: TObject;
begin
  if FUpdatingTree or (Node = nil) or (Node.Data = nil) then
    Exit;
  LObject := TObject(Node.Data);
  if LObject is TAnchorRef then
  begin
    if FTreeTopic = FCurrent then
      FViewer.ScrollToAnchor(TAnchorRef(LObject).AnchorId)
    else
    begin
      // SyncSelection is off and the viewer shows another topic
      FUpdatingTree := True; // the tree shows the topic already
      try
        GoTopic(FTreeTopic, TAnchorRef(LObject).AnchorId);
      finally
        FUpdatingTree := False;
      end;
    end;
  end
  else if LObject is TCWSHelpTopic then
  begin
    if TCWSHelpTopic(LObject).HasContent then
    begin
      FTreeChoice := True;
      try
        GoTopic(TCWSHelpTopic(LObject));
      finally
        FTreeChoice := False;
      end;
    end
    else if FTreeOptions.ExpandGroupOnClick then
      Node.Expanded := not Node.Expanded;
  end;
end;

/// <summary>The window of the tree was created again: its node objects are new.</summary>
procedure TCWSHelpContainer.TreeNodesRestored(Sender: TObject);
var
  LNode: TTreeNode;
  LObject: TObject;
begin
  FNodes.Clear;
  FHeadingNodes.Clear;
  LNode := FTree.Items.GetFirstNode;
  while LNode <> nil do
  begin
    LObject := TObject(LNode.Data);
    if LObject is TCWSHelpTopic then
      FNodes.AddOrSetValue(TCWSHelpTopic(LObject), LNode)
    else if LObject is TAnchorRef then
      FHeadingNodes.Add(LNode);
    LNode := LNode.GetNext;
  end;
end;

{ Navigation }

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
  FCurrent := LTopic;
  FCurrentTopic := LTopic.Id;
  FFindEdit.Text := '';
  FViewer.ClearFind;
  SyncTree;
  UpdateCrumbs;
  UpdateButtons;
  UpdateCount;
  DoTopicChange(FCurrentTopic);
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
    PushHistory(FCurrent, AAnchor);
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
  Result := (FActive <> nil) and (FCurrent <> nil) and
    GoTopic(FActive.PreviousTopic(FCurrent));
end;

function TCWSHelpContainer.GoNextTopic: Boolean;
begin
  Result := (FActive <> nil) and (FCurrent <> nil) and GoTopic(FActive.NextTopic(FCurrent));
end;

procedure TCWSHelpContainer.ClearHistory;
begin
  FHistory.Clear;
  FHistoryIndex := -1;
  if FCurrent <> nil then
    PushHistory(FCurrent, '');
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

procedure TCWSHelpContainer.PrevTopicClick(Sender: TObject);
begin
  GoPreviousTopic;
end;

procedure TCWSHelpContainer.NextTopicClick(Sender: TObject);
begin
  GoNextTopic;
end;

{ Viewer events }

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
    (FCurrent = nil) then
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
  LFile := TCWSHelpContentSource.ResolvePath(FCurrent.FileName, LUrl);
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

procedure TCWSHelpContainer.ViewerDocumentChange(Sender: TObject);
begin
  if not FShowingPage then
    FPage := hpgNone;
  UpdateCount;
end;

procedure TCWSHelpContainer.ViewerKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = Ord('F')) and (ssCtrl in Shift) then
  begin
    FocusSearch;
    Key := 0;
  end
  else if Key = VK_F3 then
  begin
    if ssShift in Shift then
      FViewer.FindPrevious
    else
      FViewer.FindNext;
    UpdateCount;
    Key := 0;
  end
  else if (Key = VK_LEFT) and (ssAlt in Shift) then
  begin
    GoBack;
    Key := 0;
  end
  else if (Key = VK_RIGHT) and (ssAlt in Shift) then
  begin
    GoForward;
    Key := 0;
  end;
end;

{ In-topic find }

procedure TCWSHelpContainer.FocusSearch;
begin
  if FFindEdit.CanFocus then
  begin
    FFindEdit.SetFocus;
    FFindEdit.SelectAll;
  end;
end;

procedure TCWSHelpContainer.FindChange(Sender: TObject);
begin
  if FFindEdit.Text = '' then
    FViewer.ClearFind
  else
    FViewer.FindText(FFindEdit.Text);
  UpdateCount;
end;

procedure TCWSHelpContainer.FindKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  case Key of
    VK_RETURN, VK_F3:
      begin
        if ssShift in Shift then
          FViewer.FindPrevious
        else
          FViewer.FindNext;
        UpdateCount;
        Key := 0;
      end;
    VK_ESCAPE:
      begin
        FFindEdit.Text := '';
        if FViewer.CanFocus then
          FViewer.SetFocus;
        Key := 0;
      end;
  end;
end;

procedure TCWSHelpContainer.FindKeyPress(Sender: TObject; var Key: Char);
begin
  if (Key = #13) or (Key = #27) then
    Key := #0;
end;

/// <summary>Colours for the context menu of the edits. False = it is painted by Windows
/// or by the VCL style.</summary>
function TCWSHelpContainer.EditMenuPalette(out APalette: TCWSHelpChromePalette): Boolean;
var
  LStyle: TCustomStyleServices;
  LSheetBack: TAlphaColor;
  LBack, LText: TColor;
begin
  APalette := FChromePalette;
  if FChrome <> nil then
    Exit(True);
  LStyle := StyleServices(Self);
  if LStyle.Enabled and not LStyle.IsSystemStyle then
  begin
    if shMenus in TStyleManager.SystemHooks then
      Exit(False);
    LBack := LStyle.GetSystemColor(clWindow);
    LText := LStyle.GetSystemColor(clWindowText);
  end
  else
  begin
    // the native chrome has no dark colours, only the viewer has
    LSheetBack := FViewer.StyleSheet.Body.BackColor;
    LBack := CWSHelpAlphaToColor(LSheetBack);
    if CWSHelpIsNullColor(LSheetBack) or not CWSHelpIsDarkColor(LBack) then
      Exit(False);
    LText := CWSHelpAlphaToColor(FViewer.StyleSheet.Body.Color);
  end;
  APalette.InputBack := LBack;
  APalette.Text := LText;
  APalette.TextDim := CWSHelpBlend(LText, LBack, 0.65);
  APalette.Border := CWSHelpBlend(LText, LBack, 0.2);
  APalette.Hover := CWSHelpBlend(LText, LBack, 0.13);
  Result := True;
end;

/// <summary>Context menu of the two edits, in place of the light one of Windows. A
/// PopupMenu or an OnContextPopup of the application wins.</summary>
procedure TCWSHelpContainer.EditContextPopup(Sender: TObject; MousePos: TPoint;
  var Handled: Boolean);
var
  LEdit: TCWSHelpEdit;
  LMenu: TCWSHelpChromeEditMenu;
  LPalette: TCWSHelpChromePalette;
begin
  LEdit := Sender as TCWSHelpEdit;
  if LEdit.PopupMenu <> nil then
    Exit;
  Handled := True;
  if LEdit.CanFocus and not LEdit.Focused then
    LEdit.SetFocus;
  // the click on an item comes after Popup, so the menu stays until the next one
  FreeAndNil(FEditMenu);
  if FChrome <> nil then
    FEditMenu := FChrome.Painter.CreateEditMenu(LEdit, FTexts);
  if FEditMenu = nil then
  begin
    LMenu := TCWSHelpChromeEditMenu.CreateFor(LEdit, FTexts);
    FEditMenu := LMenu;
    if EditMenuPalette(LPalette) then
      LMenu.SetPalette(LPalette, CurrentPPI);
  end;
  if (MousePos.X = -1) and (MousePos.Y = -1) then // opened with the keyboard
  begin
    GetCaretPos(MousePos);
    MousePos.Y := LEdit.ClientHeight;
  end;
  MousePos := LEdit.ClientToScreen(MousePos);
  FEditMenu.Popup(MousePos.X, MousePos.Y);
end;

procedure TCWSHelpContainer.NextClick(Sender: TObject);
begin
  FViewer.FindNext;
  UpdateCount;
end;

procedure TCWSHelpContainer.PrevClick(Sender: TObject);
begin
  FViewer.FindPrevious;
  UpdateCount;
end;

{ Full-text search }

procedure TCWSHelpContainer.ShowContentsTab;
begin
  if not FNavBuilt then
    Exit;
  FTabs.ActivePage := FTreeSheet;
  if FTabBar <> nil then
    FTabBar.Invalidate;
end;

procedure TCWSHelpContainer.ShowSearchTab(const AText: string);
begin
  if not FNavBuilt then
    Exit;
  if not FShowOutline then
    ShowOutline := True;
  FTabs.ActivePage := FSearchSheet;
  if FTabBar <> nil then
    FTabBar.Invalidate;
  if AText <> '' then
    FQueryEdit.Text := AText;
  if FQueryEdit.CanFocus then
  begin
    FQueryEdit.SetFocus;
    FQueryEdit.SelectAll;
  end;
end;

procedure TCWSHelpContainer.OpenSearchResult(AIndex: Integer);
begin
  OpenResult(AIndex);
end;

function TCWSHelpContainer.SearchResultCount: Integer;
begin
  Result := Length(FResults);
end;

/// <summary>The line above the results of a query.</summary>
procedure TCWSHelpContainer.UpdateResultInfo;
begin
  if Length(FResults) = 0 then
    FResultInfo.Caption := FTexts.NoResults
  else
    FResultInfo.Caption := FTexts.ResultCountText(Length(FResults));
end;

procedure TCWSHelpContainer.QueryChange(Sender: TObject);
var
  LQuery: string;
begin
  LQuery := FQueryEdit.Text;
  FResults := nil;
  if (Trim(LQuery) <> '') and (FSearchIndex <> nil) then
    FResults := FSearchIndex.Search(LQuery, 100);
  UpdateItemHeight;
  FResultList.Count := Length(FResults);
  FResultList.ItemIndex := -1;
  FResultList.Invalidate;
  if Trim(LQuery) = '' then
    FResultInfo.Caption := ''
  else
    UpdateResultInfo;
end;

procedure TCWSHelpContainer.QueryKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  case Key of
    VK_RETURN:
      begin
        if Length(FResults) > 0 then
          OpenResult(Max(0, FResultList.ItemIndex));
        Key := 0;
      end;
    VK_DOWN:
      if Length(FResults) > 0 then
      begin
        if FResultList.ItemIndex < 0 then
          FResultList.ItemIndex := 0;
        if FResultList.CanFocus then
          FResultList.SetFocus;
        Key := 0;
      end;
  end;
end;

procedure TCWSHelpContainer.QueryKeyPress(Sender: TObject; var Key: Char);
begin
  if (Key = #13) or (Key = #27) then
    Key := #0;
end;

procedure TCWSHelpContainer.ResultsData(Control: TWinControl; Index: Integer; var Data: string);
begin
  if (Index >= 0) and (Index < Length(FResults)) then
    Data := FResults[Index].Topic.Title
  else
    Data := '';
end;

procedure TCWSHelpContainer.ResultsClick(Sender: TObject);
begin
  if FResultList.ItemIndex >= 0 then
    OpenResult(FResultList.ItemIndex);
end;

procedure TCWSHelpContainer.ResultsKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if (Key = VK_RETURN) and (FResultList.ItemIndex >= 0) then
  begin
    OpenResult(FResultList.ItemIndex);
    Key := 0;
  end;
end;

procedure TCWSHelpContainer.OpenResult(AIndex: Integer);
var
  LResult: TCWSHelpSearchResult;
  LTerm: string;
  LWords: TArray<string>;
begin
  if (AIndex < 0) or (AIndex >= Length(FResults)) then
    Exit;
  LResult := FResults[AIndex];
  GoTopic(LResult.Topic, LResult.Anchor);
  LTerm := '';
  if Length(LResult.Matches) > 0 then
    LTerm := Copy(LResult.Snippet, LResult.Matches[0].StartPos + 1, LResult.Matches[0].Length);
  if LTerm = '' then
  begin
    LWords := Trim(FQueryEdit.Text).Split([' '], TStringSplitOptions.ExcludeEmpty);
    if Length(LWords) > 0 then
      LTerm := LWords[High(LWords)];
  end;
  if LTerm <> '' then
  begin
    FFindEdit.Text := LTerm;
    FViewer.FindTextFromAnchor(LTerm, LResult.Anchor);
    UpdateCount;
  end;
end;

procedure TCWSHelpContainer.DrawSnippet(ACanvas: TCanvas; const ARect: TRect;
  const AResult: TCWSHelpSearchResult; AMaxLines: Integer; AMatchColor: TColor);
var
  LText: string;
  LColor: TColor;
  LPos, LAtomEnd, LRunEnd, LX, LY, LLine, LLineHeight, LSpace, LWidth, LIndex, LRight: Integer;
  LBold: Boolean;

  function IsSpace(AIndex: Integer): Boolean;
  begin
    Result := LText[AIndex] <= ' ';
  end;

  function IsBold(AIndex: Integer): Boolean;
  var
    LMatch: TCWSHelpSearchMatch;
  begin
    // AIndex is 1-based, matches are 0-based
    for LMatch in AResult.Matches do
      if (AIndex - 1 >= LMatch.StartPos) and (AIndex - 1 < LMatch.StartPos + LMatch.Length) then
        Exit(True);
    Result := False;
  end;

  function RunWidth(AFrom, ATo: Integer; ABold: Boolean): Integer;
  begin
    if ABold then
      ACanvas.Font.Style := [fsBold]
    else
      ACanvas.Font.Style := [];
    Result := ACanvas.TextWidth(Copy(LText, AFrom, ATo - AFrom));
  end;

  function AtomWidth(AFrom, ATo: Integer): Integer;
  var
    LStart, LEnd: Integer;
  begin
    Result := 0;
    LStart := AFrom;
    while LStart < ATo do
    begin
      LBold := IsBold(LStart);
      LEnd := LStart + 1;
      while (LEnd < ATo) and (IsBold(LEnd) = LBold) do
        Inc(LEnd);
      Inc(Result, RunWidth(LStart, LEnd, LBold));
      LStart := LEnd;
    end;
  end;

begin
  LText := AResult.Snippet;
  LText := LText.Replace(#13, ' ').Replace(#10, ' ').Replace(#9, ' ');
  LColor := ACanvas.Font.Color;
  ACanvas.Font.Style := [];
  LLineHeight := ACanvas.TextHeight('Ag');
  LSpace := ACanvas.TextWidth(' ');
  LX := ARect.Left;
  LY := ARect.Top;
  LLine := 1;
  LPos := 1;
  ACanvas.Brush.Style := bsClear;
  IntersectClipRect(ACanvas.Handle, ARect.Left, ARect.Top, ARect.Right, ARect.Bottom);
  try
    while LPos <= Length(LText) do
    begin
      if IsSpace(LPos) then
      begin
        if LX > ARect.Left then
          Inc(LX, LSpace);
        Inc(LPos);
        Continue;
      end;
      LAtomEnd := LPos;
      while (LAtomEnd <= Length(LText)) and not IsSpace(LAtomEnd) do
        Inc(LAtomEnd);
      LWidth := AtomWidth(LPos, LAtomEnd);
      LRight := ARect.Right;
      if (AMatchColor <> clNone) and (LLine >= AMaxLines) and (LAtomEnd <= Length(LText)) then
        Dec(LRight, ACanvas.TextWidth(Ellipsis)); // the native look paints it over the text
      if (LX + LWidth > LRight) and (LX > ARect.Left) then
      begin
        if LLine >= AMaxLines then
        begin
          ACanvas.Font.Style := [];
          ACanvas.Font.Color := LColor;
          ACanvas.TextOut(Min(LX, ARect.Right - ACanvas.TextWidth(Ellipsis)), LY, Ellipsis);
          Exit;
        end;
        Inc(LLine);
        LX := ARect.Left;
        Inc(LY, LLineHeight);
      end;
      LIndex := LPos;
      while LIndex < LAtomEnd do
      begin
        LBold := IsBold(LIndex);
        LRunEnd := LIndex + 1;
        while (LRunEnd < LAtomEnd) and (IsBold(LRunEnd) = LBold) do
          Inc(LRunEnd);
        LWidth := RunWidth(LIndex, LRunEnd, LBold);
        if AMatchColor <> clNone then
          ACanvas.Font.Color := IfThen(LBold, AMatchColor, LColor);
        ACanvas.TextOut(LX, LY, Copy(LText, LIndex, LRunEnd - LIndex));
        Inc(LX, LWidth);
        LIndex := LRunEnd;
      end;
      LPos := LAtomEnd;
    end;
  finally
    SelectClipRgn(ACanvas.Handle, 0);
  end;
end;

procedure TCWSHelpContainer.ResultsDrawItem(Control: TWinControl; Index: Integer; Rect: TRect;
  State: TOwnerDrawState);
var
  LCanvas: TCanvas;
  LBack, LFore, LMuted: TColor;
  LPad, LLineHeight, LWidth: Integer;
  LTextRect: TRect;
  LResult: TCWSHelpSearchResult;
begin
  LCanvas := FResultList.Canvas;
  if odSelected in State then
  begin
    LBack := StyleServices(Self).GetSystemColor(clHighlight);
    LFore := StyleServices(Self).GetSystemColor(clHighlightText);
    LMuted := LFore;
  end
  else
  begin
    LBack := StyleServices(Self).GetSystemColor(clWindow);
    LFore := StyleServices(Self).GetSystemColor(clWindowText);
    LMuted := StyleServices(Self).GetSystemColor(clGrayText);
  end;
  LCanvas.Brush.Style := bsSolid;
  LCanvas.Brush.Color := LBack;
  LCanvas.FillRect(Rect);
  if (Index < 0) or (Index >= Length(FResults)) then
    Exit;
  LResult := FResults[Index];
  LPad := DpiPx(Self, 6);
  LCanvas.Font.Assign(FResultList.Font);
  LCanvas.Brush.Style := bsClear;
  LLineHeight := LCanvas.TextHeight('Ag');
  LTextRect := Rect;
  Inc(LTextRect.Left, LPad);
  Dec(LTextRect.Right, LPad);
  Inc(LTextRect.Top, LPad div 2 + 1);

  // title (bold) and heading (muted)
  IntersectClipRect(LCanvas.Handle, LTextRect.Left, Rect.Top, LTextRect.Right, Rect.Bottom);
  try
    LCanvas.Font.Style := [fsBold];
    LCanvas.Font.Color := LFore;
    LCanvas.TextOut(LTextRect.Left, LTextRect.Top, LResult.Topic.Title);
    if LResult.Heading <> '' then
    begin
      LWidth := LCanvas.TextWidth(LResult.Topic.Title + '  ');
      LCanvas.Font.Style := [];
      LCanvas.Font.Color := LMuted;
      LCanvas.TextOut(LTextRect.Left + LWidth, LTextRect.Top, #$203A + ' ' + LResult.Heading);
    end;
  finally
    SelectClipRgn(LCanvas.Handle, 0);
  end;

  // snippet (two lines, matches bold)
  LCanvas.Font.Style := [];
  LCanvas.Font.Color := LFore;
  Inc(LTextRect.Top, LLineHeight + 1);
  LTextRect.Bottom := Rect.Bottom - 1;
  DrawSnippet(LCanvas, LTextRect, LResult, 2);

  // separator
  LCanvas.Pen.Color := StyleServices(Self).GetSystemColor(clBtnFace);
  LCanvas.MoveTo(Rect.Left, Rect.Bottom - 1);
  LCanvas.LineTo(Rect.Right, Rect.Bottom - 1);
end;

end.
