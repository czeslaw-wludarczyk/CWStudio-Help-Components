unit CWS.Help.Vcl.Viewer;

{ TCWSHelpViewer - VCL control that shows Markdown help content.

  The control parses Markdown into a document tree, lays it out with
  TCWSHelpLayout and paints it through Direct2D/DirectWrite (automatic
  fallback to GDI). It supports native scroll bars (or own ones, see
  ScrollBarsClass), smooth mouse wheel, keyboard navigation, selection, copy,
  zoom, search and link handling. }

interface

uses
  System.SysUtils, System.Classes, System.Types, System.UITypes, System.Math,
  Winapi.Windows, Winapi.Messages, Winapi.D2D1,
  Vcl.Controls, Vcl.Graphics, Vcl.Forms, Vcl.Clipbrd,
  CWS.Help.Core.Types, CWS.Help.Core.Document, CWS.Help.Core.Parser,
  CWS.Help.Core.Style, CWS.Help.Core.Canvas, CWS.Help.Core.Layout,
  CWS.Help.Core.Layout.Types, CWS.Help.Core.Content, CWS.Help.Core.Project, CWS.Help.Core.Viewer,
  CWS.Help.Vcl.Canvas, CWS.Help.Vcl.Skin;

type
  TCWSHelpViewer = class(TCustomControl, ICWSHelpScrollHost)
  private
    FScrollBarsClass: TCWSHelpScrollBarsClass;
    FScrollBars: TCWSHelpScrollBars;
    FLines: TStringList;
    FDocument: TCWSHelpDocument;
    FOwnsDocument: Boolean;
    FProject: TCWSHelpProject;
    FTopic: TCWSHelpTopic;
    FHighlightCode: Boolean;
    FLayout: TCWSHelpLayout;
    FStyleSheet: TCWSHelpStyleSheet;
    FProvider: TCWSHelpVclImageProvider;
    FProviderIntf: ICWSHelpImageProvider;
    FCanvas: ICWSHelpCanvas;
    FD2DCanvas: TCWSHelpD2DCanvas;
    FGdiCanvas: TCWSHelpGdiCanvas;
    FCanvasScale: Single;
    FRenderTarget: ID2D1HwndRenderTarget;
    FBuffer: TBitmap;
    FD2DFailed: Boolean;
    FRenderMode: TCWSHelpRenderMode;
    FFileName: string;
    FMessage: string;
    FDesignHint: string;
    FBaseDirectory: string;
    FLoadedDirectory: string;
    FWrapCodeBlocks: Boolean;
    FZoom: Integer;
    FFollowVclStyle: Boolean;
    FBorderStyle: TBorderStyle;
    FSmoothScrolling: Boolean;
    FDocumentDirty: Boolean;
    FLayoutDirty: Boolean;
    FInEnsure: Boolean;
    FInScrollBars: Boolean;
    FScrollX: Single;
    FScrollY: Single;
    FTargetY: Single;
    FSmoothTimer: Boolean;
    FAutoScrollTimer: Boolean;
    FSelecting: Boolean;
    FDragged: Boolean;
    FDownPoint: TPoint;
    FMatches: TArray<TCWSHelpTextRange>;
    FCurrentMatch: Integer;
    FSavedHint: string;
    FHintFromLink: Boolean;
    FOnLinkClick: TCWSHelpLinkClickEvent;
    FOnTopicLink: TCWSHelpTopicLinkEvent;
    FOnAppLink: TCWSHelpAppLinkEvent;
    FOnResolveImage: TCWSHelpResolveImageEvent;
    FOnDocumentChange: TNotifyEvent;
    function GetMarkdown: string;
    procedure SetMarkdown(const AValue: string);
    procedure SetLines(AValue: TStrings);
    function GetLines: TStrings;
    procedure SetStyleSheet(AValue: TCWSHelpStyleSheet);
    procedure SetBaseDirectory(const AValue: string);
    procedure SetWrapCodeBlocks(AValue: Boolean);
    procedure SetHighlightCode(AValue: Boolean);
    procedure SetZoom(AValue: Integer);
    procedure SetRenderMode(AValue: TCWSHelpRenderMode);
    procedure SetFollowVclStyle(AValue: Boolean);
    procedure SetBorderStyle(AValue: TBorderStyle);
    function GetDocument: TCWSHelpDocument;
    function GetSelectedText: string;
    function GetContentHeight: Single;
    function GetContentWidth: Single;
    function GetMatchCount: Integer;
    function GetViewWidth: Single;
    function GetViewHeight: Single;
    function GetMaxScrollX: Single;
    function GetMaxScrollY: Single;
    function CurrentScale: Single;
    function WantGdi: Boolean;
    procedure RecreateCanvas(AScale: Single);
    procedure ParseDocument;
    procedure DoResolveImage(Sender: TObject; const ASource: string; var AFileName: string;
      var AStream: TStream);
    procedure LinesChanged(Sender: TObject);
    function IsLinesStored: Boolean;
    procedure SetFileName(const AValue: string);
    procedure LoadNamedFile;
    procedure SetText(const ALines, AMessage: string);
    procedure ContentChanged;
    function ShownText: string;
    procedure StyleSheetChanged(Sender: TObject);
    procedure ApplyVclStyle;
    procedure UpdateProviderBase;
    procedure UpdateScrollBars;
    procedure SetScrollBarsClass(AValue: TCWSHelpScrollBarsClass);
    { ICWSHelpScrollHost }
    procedure HostScrollInfo(AVertical: Boolean; out APosition, ARange, AViewport: Single);
    procedure ICWSHelpScrollHost.GetScrollInfo = HostScrollInfo;
    procedure SetScrollPosition(AVertical: Boolean; APosition: Single);
    procedure SetScrollInfo(ABar: Integer; AMax, APage, APos: Integer; AEnabled: Boolean);
    procedure StartSmoothTimer;
    procedure StopSmoothTimer;
    procedure StartAutoScroll;
    procedure StopAutoScroll;
    function DocPoint(X, Y: Integer): TPointF;
    procedure UpdateHover(X, Y: Integer);
    procedure SetHoverLink(AIndex: Integer; const AHint: string);
    procedure FollowLink(const ATarget: TCWSHelpLinkTarget);
    procedure DefaultLinkAction(const ATarget: TCWSHelpLinkTarget);
    procedure GoToMatch(AIndex: Integer);
    procedure EnsureRectVisible(const ARect: TRectF);
    function EnsureRenderTarget: Boolean;
    procedure PaintDirect2D;
    procedure PaintGdi;
    function BackColorAlpha: TAlphaColor;
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure WMGetDlgCode(var Message: TWMGetDlgCode); message WM_GETDLGCODE;
    procedure WMVScroll(var Message: TWMVScroll); message WM_VSCROLL;
    procedure WMHScroll(var Message: TWMHScroll); message WM_HSCROLL;
    procedure WMTimer(var Message: TWMTimer); message WM_TIMER;
    procedure WMSetFocus(var Message: TWMSetFocus); message WM_SETFOCUS;
    procedure WMKillFocus(var Message: TWMKillFocus); message WM_KILLFOCUS;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
    procedure CMStyleChanged(var Message: TMessage); message CM_STYLECHANGED;
    procedure CMBiDiModeChanged(var Message: TMessage); message CM_BIDIMODECHANGED;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure CreateWnd; override;
    procedure DestroyWnd; override;
    procedure WndProc(var Message: TMessage); override;
    procedure Paint; override;
    procedure Resize; override;
    procedure Loaded; override;
    procedure ChangeScale(M, D: Integer; isDpiChange: Boolean); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    function DoMouseWheel(Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint): Boolean; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure DoDocumentChange; virtual;
    /// <summary>Rebuilds the layout when needed (document, style, width, scale).</summary>
    procedure EnsureLayout;
    property Layout: TCWSHelpLayout read FLayout;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Loads a file once. Unlike the property FileName it raises an exception
    /// when the file cannot be read.</summary>
    procedure LoadFromFile(const AFileName: string);
    /// <summary>Reads the file FileName again after it was changed on disk, or the
    /// images again when FileName is empty.</summary>
    procedure Reload;
    /// <summary>Shows a message in place of the content until other content is shown.
    /// Lines, Markdown and FileName do not change. Two empty strings remove it.</summary>
    procedure ShowMessagePage(const ATitle, AText: string);
    /// <summary>Loads UTF-8 (with or without BOM) Markdown from a stream.</summary>
    procedure LoadFromStream(AStream: TStream);
    procedure Clear;
    /// <summary>Shows an already parsed document WITHOUT taking ownership
    /// (e.g. one cached by AProject; it must stay valid while shown - call
    /// Clear or load something else before freeing / clearing the project).
    /// AProject / ATopic (both optional) provide the context used to resolve
    /// images through the project's content source.</summary>
    procedure LoadDocument(ADocument: TCWSHelpDocument; AProject: TCWSHelpProject = nil;
      ATopic: TCWSHelpTopic = nil);
    /// <summary>Shows a topic of AProject (cached document, images resolved
    /// through the project's content source) and scrolls to AAnchor.
    /// Returns False for grouping nodes / missing files (viewer is cleared).</summary>
    function ShowTopic(AProject: TCWSHelpProject; ATopic: TCWSHelpTopic;
      const AAnchor: string = ''): Boolean;
    /// <summary>Clears the viewer when it shows a document of AProject.</summary>
    procedure DetachProject(AProject: TCWSHelpProject);
    /// <summary>Project / topic of the last ShowTopic / LoadDocument (or nil).</summary>
    property Project: TCWSHelpProject read FProject;
    property Topic: TCWSHelpTopic read FTopic;
    /// <summary>Scrolls so that the heading with the given id is at the top.</summary>
    function ScrollToAnchor(const AAnchor: string): Boolean;
    procedure ScrollToTop;
    /// <summary>Scrolls to a position in logical pixels (clamped).</summary>
    procedure ScrollTo(AX, AY: Single);
    /// <summary>Scrolls by a distance in logical pixels (clamped). Vertical
    /// scrolling is animated when SmoothScrolling is True. (Hides
    /// TWinControl.ScrollBy, which moves child controls.)</summary>
    procedure ScrollBy(ADX, ADY: Single);
    /// <summary>Searches the document, highlights all matches, selects and
    /// shows the first one. Returns the number of matches.</summary>
    function FindText(const AText: string; AOptions: TCWSHelpFindOptions = []): Integer;
    /// <summary>Like FindText, but selects the first match located at or below
    /// the heading AAnchor (the first match when the anchor is unknown).</summary>
    function FindTextFromAnchor(const AText, AAnchor: string;
      AOptions: TCWSHelpFindOptions = []): Integer;
    function FindNext: Boolean;
    function FindPrevious: Boolean;
    procedure ClearFind;
    procedure SelectAll;
    procedure ClearSelection;
    procedure CopyToClipboard;
    procedure ZoomIn;
    procedure ZoomOut;
    procedure ZoomReset;
    /// <summary>Forces a full re-layout (e.g. after changing fonts).</summary>
    procedure InvalidateLayout;
    property Markdown: string read GetMarkdown write SetMarkdown;
    property SelectedText: string read GetSelectedText;
    /// <summary>Markdown text an empty viewer shows in the form designer, never at
    /// run time.</summary>
    property DesignHint: string read FDesignHint write FDesignHint;
    /// <summary>The parsed document (owned by the viewer; changes on reload).</summary>
    property Document: TCWSHelpDocument read GetDocument;
    property ScrollX: Single read FScrollX;
    property ScrollY: Single read FScrollY;
    property ContentWidth: Single read GetContentWidth;
    property ContentHeight: Single read GetContentHeight;
    property MatchCount: Integer read GetMatchCount;
    property CurrentMatch: Integer read FCurrentMatch;
    /// <summary>True when the control currently paints through GDI.</summary>
    function IsUsingGdi: Boolean;
    /// <summary>Own scroll bars painted over the content; nil (default) = native
    /// scroll bars beside it.</summary>
    property ScrollBarsClass: TCWSHelpScrollBarsClass read FScrollBarsClass write SetScrollBarsClass;
  published
    /// <summary>Markdown file that is shown, also in the form designer. A file that
    /// cannot be read is reported as text in the viewer. Showing anything else (Lines,
    /// Markdown, LoadFromFile, ShowTopic, ...) empties the property.</summary>
    property FileName: string read FFileName write SetFileName;
    /// <summary>Markdown source. Not stored in the form when it comes from FileName.</summary>
    property Lines: TStrings read GetLines write SetLines stored IsLinesStored;
    property StyleSheet: TCWSHelpStyleSheet read FStyleSheet write SetStyleSheet;
    /// <summary>Folder of relative image paths; '' = folder of the loaded file.</summary>
    property BaseDirectory: string read FBaseDirectory write SetBaseDirectory;
    property WrapCodeBlocks: Boolean read FWrapCodeBlocks write SetWrapCodeBlocks default False;
    /// <summary>Syntax highlighting of fenced code blocks that declare a language.</summary>
    property HighlightCode: Boolean read FHighlightCode write SetHighlightCode default True;
    /// <summary>Zoom in percent (CWSHelpMinZoom..CWSHelpMaxZoom, 25..500).</summary>
    property Zoom: Integer read FZoom write SetZoom default CWSHelpDefaultZoom;
    property RenderMode: TCWSHelpRenderMode read FRenderMode write SetRenderMode default hrmAuto;
    /// <summary>Derives body colours (and light/dark preset) from the active VCL style.</summary>
    property FollowVclStyle: Boolean read FFollowVclStyle write SetFollowVclStyle default False;
    property BorderStyle: TBorderStyle read FBorderStyle write SetBorderStyle default bsSingle;
    property SmoothScrolling: Boolean read FSmoothScrolling write FSmoothScrolling default True;
    property OnLinkClick: TCWSHelpLinkClickEvent read FOnLinkClick write FOnLinkClick;
    property OnTopicLink: TCWSHelpTopicLinkEvent read FOnTopicLink write FOnTopicLink;
    property OnAppLink: TCWSHelpAppLinkEvent read FOnAppLink write FOnAppLink;
    /// <summary>Supplies an image as file name or stream (the viewer frees the
    /// stream, see TCWSHelpResolveImageEvent).</summary>
    property OnResolveImage: TCWSHelpResolveImageEvent read FOnResolveImage write FOnResolveImage;
    /// <summary>Fired after a new document was parsed.</summary>
    property OnDocumentChange: TNotifyEvent read FOnDocumentChange write FOnDocumentChange;
    property Align;
    property Anchors;
    property Constraints;
    property Enabled;
    property Hint;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property TabOrder;
    property TabStop default True;
    property Visible;
    property OnClick;
    property OnContextPopup;
    property OnDblClick;
    property OnEnter;
    property OnExit;
    property OnKeyDown;
    property OnKeyUp;
    property OnMouseDown;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnMouseMove;
    property OnMouseUp;
    property OnMouseWheel;
    property OnResize;
  end;

implementation

uses
  System.IOUtils, Winapi.ShellAPI, Vcl.Direct2D, Vcl.Themes;

const
  TimerSmooth = 1;
  TimerAutoScroll = 2;
  LineScrollStep = 16;
  DragThreshold = 4;
  EmptyViewerHint = 'Set **FileName** to a Markdown file or enter text in **Lines**.' + sLineBreak +
    sLineBreak + '*This hint is shown in the designer only.*';
  D2DERR_RECREATE_TARGET = HRESULT($8899000C);


{ TCWSHelpViewer }

constructor TCWSHelpViewer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque, csDoubleClicks, csCaptureMouse];
  TabStop := True;
  Width := 400;
  Height := 300;
  FBorderStyle := bsSingle;
  FZoom := CWSHelpDefaultZoom;
  FHighlightCode := True;
  FOwnsDocument := True;
  FSmoothScrolling := True;
  FCurrentMatch := -1;
  FDesignHint := EmptyViewerHint;
  FDocumentDirty := True;
  FLayoutDirty := True;
  FLines := TStringList.Create;
  FLines.OnChange := LinesChanged;
  FStyleSheet := TCWSHelpStyleSheet.Create;
  FStyleSheet.OnChange := StyleSheetChanged;
  FProvider := TCWSHelpVclImageProvider.Create(Self);
  FProvider.OnResolve := DoResolveImage;
  FProviderIntf := FProvider;
  FLayout := TCWSHelpLayout.Create;
  FLayout.ImageProvider := FProviderIntf;
end;

destructor TCWSHelpViewer.Destroy;
begin
  FreeAndNil(FScrollBars);
  FLayout.Clear;
  FProvider.OnResolve := nil;
  FCanvas := nil;
  FD2DCanvas := nil;
  FGdiCanvas := nil;
  FRenderTarget := nil;
  FLayout.Free;
  FProviderIntf := nil;
  FProvider := nil;
  if FOwnsDocument then
    FDocument.Free;
  FDocument := nil;
  FStyleSheet.Free;
  FLines.Free;
  FBuffer.Free;
  inherited;
end;

procedure TCWSHelpViewer.CreateParams(var Params: TCreateParams);
begin
  inherited CreateParams(Params);
  Params.Style := Params.Style or WS_CLIPCHILDREN;
  if FScrollBarsClass = nil then
    Params.Style := Params.Style or WS_VSCROLL;
  if FBorderStyle = bsSingle then
    Params.ExStyle := Params.ExStyle or WS_EX_CLIENTEDGE;
end;

procedure TCWSHelpViewer.CreateWnd;
begin
  inherited CreateWnd;
  FLayoutDirty := True;
end;

procedure TCWSHelpViewer.DestroyWnd;
begin
  StopSmoothTimer;
  StopAutoScroll;
  FRenderTarget := nil;
  if FD2DCanvas <> nil then
    FD2DCanvas.Detach;
  inherited DestroyWnd;
end;

procedure TCWSHelpViewer.Loaded;
begin
  inherited Loaded;
  ApplyVclStyle;
  if FFileName <> '' then
    LoadNamedFile;
  FLayoutDirty := True;
  Invalidate;
end;

{ Properties }

function TCWSHelpViewer.GetLines: TStrings;
begin
  Result := FLines;
end;

function TCWSHelpViewer.IsLinesStored: Boolean;
begin
  Result := FFileName = '';
end;

procedure TCWSHelpViewer.SetLines(AValue: TStrings);
begin
  if FFileName <> '' then
  begin
    // OK in the editor of the Object Inspector without a change keeps the file
    if FLines.Equals(AValue) then
      Exit;
    // the form file will not know the folder any more: do not show images from it
    if csDesigning in ComponentState then
    begin
      FLoadedDirectory := '';
      UpdateProviderBase;
    end;
  end;
  FLines.Assign(AValue);
end;

function TCWSHelpViewer.GetMarkdown: string;
begin
  Result := FLines.Text;
end;

procedure TCWSHelpViewer.SetMarkdown(const AValue: string);
begin
  FLines.Text := AValue;
end;

procedure TCWSHelpViewer.SetStyleSheet(AValue: TCWSHelpStyleSheet);
begin
  FStyleSheet.Assign(AValue);
end;

procedure TCWSHelpViewer.SetBaseDirectory(const AValue: string);
begin
  if FBaseDirectory <> AValue then
  begin
    FBaseDirectory := AValue;
    UpdateProviderBase;
    FProvider.ClearCache;
    FLayout.ClearImageCache;
    InvalidateLayout;
  end;
end;

procedure TCWSHelpViewer.UpdateProviderBase;
begin
  if FBaseDirectory <> '' then
    FProvider.BaseDirectory := CWSHelpResolvePath(FBaseDirectory, csDesigning in ComponentState)
  else
    FProvider.BaseDirectory := FLoadedDirectory;
end;

procedure TCWSHelpViewer.SetWrapCodeBlocks(AValue: Boolean);
begin
  if FWrapCodeBlocks <> AValue then
  begin
    FWrapCodeBlocks := AValue;
    FLayout.WrapCodeBlocks := AValue;
    InvalidateLayout;
  end;
end;

procedure TCWSHelpViewer.SetHighlightCode(AValue: Boolean);
begin
  if FHighlightCode <> AValue then
  begin
    FHighlightCode := AValue;
    FLayout.HighlightCode := AValue;
    InvalidateLayout;
  end;
end;

procedure TCWSHelpViewer.SetZoom(AValue: Integer);
begin
  AValue := CWSHelpClampZoom(AValue);
  if FZoom <> AValue then
  begin
    FZoom := AValue;
    if csLoading in ComponentState then
      Exit;
    InvalidateLayout;
  end;
end;

procedure TCWSHelpViewer.SetRenderMode(AValue: TCWSHelpRenderMode);
begin
  if FRenderMode <> AValue then
  begin
    FRenderMode := AValue;
    FD2DFailed := False;
    FRenderTarget := nil;
    InvalidateLayout;
  end;
end;

procedure TCWSHelpViewer.SetFollowVclStyle(AValue: Boolean);
begin
  if FFollowVclStyle <> AValue then
  begin
    FFollowVclStyle := AValue;
    if not (csLoading in ComponentState) then
      ApplyVclStyle;
  end;
end;

procedure TCWSHelpViewer.SetBorderStyle(AValue: TBorderStyle);
begin
  if FBorderStyle <> AValue then
  begin
    FBorderStyle := AValue;
    RecreateWnd;
  end;
end;

function TCWSHelpViewer.GetDocument: TCWSHelpDocument;
begin
  if FDocumentDirty then
    ParseDocument;
  Result := FDocument;
end;

function TCWSHelpViewer.GetSelectedText: string;
begin
  EnsureLayout;
  Result := FLayout.SelectedText;
end;

function TCWSHelpViewer.GetContentHeight: Single;
begin
  EnsureLayout;
  Result := FLayout.ContentHeight;
end;

function TCWSHelpViewer.GetContentWidth: Single;
begin
  EnsureLayout;
  Result := FLayout.ContentWidth;
end;

function TCWSHelpViewer.GetMatchCount: Integer;
begin
  Result := Length(FMatches);
end;

function TCWSHelpViewer.IsUsingGdi: Boolean;
begin
  Result := WantGdi;
end;

{ Scale and geometry }

function TCWSHelpViewer.CurrentScale: Single;
var
  LPPI: Integer;
begin
  LPPI := CurrentPPI;
  if LPPI <= 0 then
    LPPI := 96;
  Result := LPPI / 96 * FZoom / 100;
end;

function TCWSHelpViewer.GetViewWidth: Single;
begin
  Result := ClientWidth / Max(0.1, FCanvasScale);
end;

function TCWSHelpViewer.GetViewHeight: Single;
begin
  Result := ClientHeight / Max(0.1, FCanvasScale);
end;

function TCWSHelpViewer.GetMaxScrollX: Single;
begin
  Result := Max(0, FLayout.ContentWidth - GetViewWidth);
end;

function TCWSHelpViewer.GetMaxScrollY: Single;
begin
  Result := Max(0, FLayout.ContentHeight - GetViewHeight);
end;

function TCWSHelpViewer.WantGdi: Boolean;
begin
  case FRenderMode of
    hrmGDI: Result := True;
    hrmDirect2D: Result := FD2DFailed or not TCWSHelpD2DCanvas.IsAvailable;
  else
    Result := FD2DFailed or not TCWSHelpD2DCanvas.IsAvailable;
  end;
end;

procedure TCWSHelpViewer.RecreateCanvas(AScale: Single);
begin
  FCanvas := nil;
  FD2DCanvas := nil;
  FGdiCanvas := nil;
  if WantGdi then
  begin
    FGdiCanvas := TCWSHelpGdiCanvas.Create(AScale);
    FCanvas := FGdiCanvas;
  end
  else
  begin
    FD2DCanvas := TCWSHelpD2DCanvas.Create(AScale);
    FCanvas := FD2DCanvas;
  end;
  FCanvasScale := AScale;
  FLayoutDirty := True;
end;

{ Document and layout }

procedure TCWSHelpViewer.ParseDocument;
var
  LNew: TCWSHelpDocument;
begin
  FLayout.Clear;
  if FOwnsDocument then
    FDocument.Free;
  FDocument := nil;
  FOwnsDocument := True;
  LNew := TCWSHelpMarkdownParser.ParseText(ShownText);
  FDocument := LNew;
  FDocumentDirty := False;
  FLayoutDirty := True;
  FMatches := nil;
  FCurrentMatch := -1;
end;

procedure TCWSHelpViewer.DoDocumentChange;
begin
  if Assigned(FOnDocumentChange) then
    FOnDocumentChange(Self);
end;

procedure TCWSHelpViewer.LinesChanged(Sender: TObject);
begin
  FMessage := '';
  if not (csLoading in ComponentState) then
    FFileName := '';
  ContentChanged;
end;

procedure TCWSHelpViewer.ContentChanged;
begin
  FProject := nil;
  FTopic := nil;
  FDocumentDirty := True;
  FLayoutDirty := True;
  FMatches := nil;
  FCurrentMatch := -1;
  FScrollX := 0;
  FScrollY := 0;
  FTargetY := 0;
  StopSmoothTimer;
  FProvider.ClearCache;
  FLayout.ClearImageCache;
  FLayout.Clear;
  if not (csLoading in ComponentState) then
  begin
    if HandleAllocated then
    begin
      EnsureLayout;
      Invalidate;
    end;
    DoDocumentChange;
  end;
end;

procedure TCWSHelpViewer.StyleSheetChanged(Sender: TObject);
begin
  if csDestroying in ComponentState then
    Exit;
  FLayoutDirty := True;
  if HandleAllocated then
    Invalidate;
end;

procedure TCWSHelpViewer.InvalidateLayout;
begin
  FLayoutDirty := True;
  if HandleAllocated and not (csLoading in ComponentState) then
  begin
    EnsureLayout;
    Invalidate;
  end;
end;

procedure TCWSHelpViewer.DoResolveImage(Sender: TObject; const ASource: string;
  var AFileName: string; var AStream: TStream);
begin
  if Assigned(FOnResolveImage) then
    FOnResolveImage(Self, ASource, AFileName, AStream);
  if (AStream = nil) and (AFileName = '') and (FProject <> nil) and (FTopic <> nil) then
  try
    AStream := FProject.OpenResource(FTopic, ASource);
  except
    on EStreamError do
      AStream := nil; // another program has the file open: shown as a missing image
  end;
end;

procedure TCWSHelpViewer.EnsureLayout;
var
  LScale, LWidth, LAnchorOffset: Single;
  LAnchorPos: Integer;
  LKeepAnchor: Boolean;
  LSelAnchor, LSelCaret: Integer;
  LHighlights: TArray<TCWSHelpTextRange>;
  LHover: Integer;
  LOldText: string;
begin
  if FInEnsure or (csDestroying in ComponentState) then
    Exit;
  FInEnsure := True;
  try
    if FDocumentDirty then
      ParseDocument;
    LScale := CurrentScale;
    if (FCanvas = nil) or not SameValue(LScale, FCanvasScale, 0.0001) or
      (WantGdi <> (FGdiCanvas <> nil)) then
    begin
      RecreateCanvas(LScale);
      FRenderTarget := nil;
    end;
    if HandleAllocated then
      LWidth := Max(40, ClientWidth / FCanvasScale)
    else
      LWidth := Max(40, Width / FCanvasScale);
    LKeepAnchor := FLayout.IsBuilt and (FLayout.ContentHeight > 0);
    LAnchorPos := 0;
    LAnchorOffset := 0;
    if LKeepAnchor and (FScrollY > 0) then
    begin
      LAnchorPos := FLayout.TextPosAtPoint(PointF(0, FScrollY + 1));
      LAnchorOffset := FScrollY - FLayout.CaretRect(LAnchorPos).Top;
    end
    else
      LKeepAnchor := False;
    LOldText := FLayout.PlainText;
    LSelAnchor := FLayout.SelAnchor;
    LSelCaret := FLayout.SelCaret;
    LHighlights := FLayout.Highlights;
    LHover := FLayout.HoverLinkIndex;
    if FLayoutDirty or not FLayout.IsBuilt then
    begin
      FLayout.WrapCodeBlocks := FWrapCodeBlocks;
      FLayout.Build(FDocument, FStyleSheet, FCanvas, LWidth);
      FLayoutDirty := False;
    end
    else if not SameValue(LWidth, FLayout.AvailableWidth, 0.01) then
      FLayout.Relayout(LWidth)
    else
    begin
      // own bars repaint themselves then, and this is called while painting
      if FScrollBars = nil then
        UpdateScrollBars;
      Exit;
    end;
    if LOldText = FLayout.PlainText then
    begin
      FLayout.SetSelection(LSelAnchor, LSelCaret);
      FLayout.Highlights := LHighlights;
      FLayout.HoverLinkIndex := LHover;
    end
    else
    begin
      FMatches := nil;
      FCurrentMatch := -1;
    end;
    if LKeepAnchor then
      FScrollY := FLayout.CaretRect(LAnchorPos).Top + LAnchorOffset;
    FScrollX := EnsureRange(FScrollX, 0, GetMaxScrollX);
    FScrollY := EnsureRange(FScrollY, 0, GetMaxScrollY);
    FTargetY := FScrollY;
    UpdateScrollBars;
  finally
    FInEnsure := False;
  end;
end;

procedure TCWSHelpViewer.Resize;
var
  LSize: TD2D1SizeU;
begin
  inherited Resize;
  if csLoading in ComponentState then
    Exit;
  if (FRenderTarget <> nil) and (ClientWidth > 0) and (ClientHeight > 0) then
  begin
    LSize := D2D1SizeU(ClientWidth, ClientHeight);
    FRenderTarget.Resize(LSize);
  end;
  if HandleAllocated then
  begin
    EnsureLayout;
    Invalidate;
  end;
end;

procedure TCWSHelpViewer.ChangeScale(M, D: Integer; isDpiChange: Boolean);
begin
  inherited ChangeScale(M, D, isDpiChange);
  if isDpiChange and HandleAllocated then
  begin
    EnsureLayout;
    Invalidate;
  end;
end;

procedure TCWSHelpViewer.ApplyVclStyle;
var
  LBack, LFore: TColor;
  LBackAlpha: TAlphaColor;
  LLum: Integer;
begin
  if not FFollowVclStyle or (csDesigning in ComponentState) or not StyleServices(Self).Enabled then
    Exit;
  LBack := StyleServices(Self).GetSystemColor(clWindow);
  LFore := StyleServices(Self).GetSystemColor(clWindowText);
  LBackAlpha := CWSHelpColorToAlpha(LBack);
  LLum := (TAlphaColorRec(LBackAlpha).R * 30 + TAlphaColorRec(LBackAlpha).G * 59 +
    TAlphaColorRec(LBackAlpha).B * 11) div 100;
  FStyleSheet.BeginUpdate;
  try
    if LLum < 128 then
      FStyleSheet.LoadPreset(hspDark)
    else
      FStyleSheet.LoadPreset(hspLight);
    FStyleSheet.Body.BackColor := LBackAlpha;
    FStyleSheet.Body.Color := CWSHelpColorToAlpha(LFore);
  finally
    FStyleSheet.EndUpdate;
  end;
end;

procedure TCWSHelpViewer.CMStyleChanged(var Message: TMessage);
begin
  inherited;
  ApplyVclStyle;
end;

procedure TCWSHelpViewer.CMBiDiModeChanged(var Message: TMessage);
begin
  inherited;
  Invalidate;
end;

{ Loading }

procedure TCWSHelpViewer.SetFileName(const AValue: string);
begin
  if FFileName = AValue then
    Exit;
  FFileName := AValue;
  if csLoading in ComponentState then
    Exit; // see Loaded
  if AValue <> '' then
    LoadNamedFile
  else
  begin
    FLoadedDirectory := '';
    UpdateProviderBase;
    SetText('', '');
  end;
end;

/// <summary>Shows the file FFileName or the reason why it cannot be shown.</summary>
procedure TCWSHelpViewer.LoadNamedFile;
var
  LFileName, LText: string;
  LLoaded: Boolean;
begin
  LFileName := CWSHelpResolvePath(FFileName, csDesigning in ComponentState);
  LLoaded := CWSHelpLoadTextFile(LFileName, LText);
  if LLoaded then
    FLoadedDirectory := ExtractFilePath(ExpandFileName(LFileName))
  else
    FLoadedDirectory := '';
  UpdateProviderBase;
  if LLoaded then
    SetText(LText, '')
  else
    SetText('', LText);
end;

procedure TCWSHelpViewer.Reload;
begin
  if FFileName <> '' then
    LoadNamedFile
  else
  begin
    FProvider.ClearCache;
    FLayout.ClearImageCache;
    InvalidateLayout;
  end;
end;

procedure TCWSHelpViewer.ShowMessagePage(const ATitle, AText: string);
var
  LMessage: string;
begin
  LMessage := '';
  if (ATitle <> '') or (AText <> '') then
    LMessage := CWSHelpMessagePage(ATitle, AText);
  if (LMessage = '') and (FMessage = '') then
    Exit;
  FMessage := LMessage;
  ContentChanged;
end;

/// <summary>Another text or message with a single notification; FileName stays.</summary>
procedure TCWSHelpViewer.SetText(const ALines, AMessage: string);
begin
  FLines.OnChange := nil;
  try
    FLines.Text := ALines;
  finally
    FLines.OnChange := LinesChanged;
  end;
  FMessage := AMessage;
  ContentChanged;
end;

/// <summary>What is parsed when the viewer shows no document of a project.</summary>
function TCWSHelpViewer.ShownText: string;
begin
  if FMessage <> '' then
    Result := FMessage
  else if (csDesigning in ComponentState) and (FLines.Count = 0) and (FFileName = '') then
    Result := FDesignHint
  else
    Result := FLines.Text;
end;

procedure TCWSHelpViewer.LoadFromFile(const AFileName: string);
var
  LStream: TFileStream;
begin
  LStream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyWrite);
  try
    FLoadedDirectory := ExtractFilePath(ExpandFileName(AFileName));
    UpdateProviderBase;
    LoadFromStream(LStream);
  finally
    LStream.Free;
  end;
end;

procedure TCWSHelpViewer.LoadFromStream(AStream: TStream);
var
  LReader: TStreamReader;
begin
  LReader := TStreamReader.Create(AStream, TEncoding.UTF8, True);
  try
    FLines.Text := LReader.ReadToEnd;
  finally
    LReader.Free;
  end;
end;

procedure TCWSHelpViewer.Clear;
begin
  FLines.Clear;
  if (FProject <> nil) or not FOwnsDocument or (FMessage <> '') or (FFileName <> '') then
  begin
    FFileName := '';
    LoadDocument(nil);
  end;
end;

procedure TCWSHelpViewer.LoadDocument(ADocument: TCWSHelpDocument; AProject: TCWSHelpProject;
  ATopic: TCWSHelpTopic);
begin
  FLayout.Clear;
  if FOwnsDocument then
    FDocument.Free;
  FDocument := ADocument;
  FOwnsDocument := ADocument = nil;
  FProject := AProject;
  FTopic := ATopic;
  if ADocument = nil then
  begin
    FProject := nil;
    FTopic := nil;
  end;
  FMessage := '';
  // in the designer they are kept: they are in the form file
  if not (csDesigning in ComponentState) then
  begin
    FFileName := '';
    FLines.OnChange := nil;
    try
      FLines.Clear;
    finally
      FLines.OnChange := LinesChanged;
    end;
  end;
  FDocumentDirty := ADocument = nil;
  FLayoutDirty := True;
  FMatches := nil;
  FCurrentMatch := -1;
  FScrollX := 0;
  FScrollY := 0;
  FTargetY := 0;
  StopSmoothTimer;
  FProvider.ClearCache;
  FLayout.ClearImageCache;
  if not (csLoading in ComponentState) then
  begin
    if HandleAllocated then
    begin
      EnsureLayout;
      Invalidate;
    end;
    DoDocumentChange;
  end;
end;

function TCWSHelpViewer.ShowTopic(AProject: TCWSHelpProject; ATopic: TCWSHelpTopic;
  const AAnchor: string): Boolean;
var
  LDocument: TCWSHelpDocument;
begin
  LDocument := nil;
  if (AProject <> nil) and (ATopic <> nil) then
    LDocument := AProject.GetDocument(ATopic);
  Result := LDocument <> nil;
  LoadDocument(LDocument, AProject, ATopic);
  if Result and (AAnchor <> '') then
    ScrollToAnchor(AAnchor);
end;

procedure TCWSHelpViewer.DetachProject(AProject: TCWSHelpProject);
begin
  if (AProject <> nil) and (FProject = AProject) then
    LoadDocument(nil);
end;

{ Scrolling }

procedure TCWSHelpViewer.SetScrollInfo(ABar: Integer; AMax, APage, APos: Integer;
  AEnabled: Boolean);
var
  LInfo: TScrollInfo;
begin
  LInfo := Default(TScrollInfo);
  LInfo.cbSize := SizeOf(LInfo);
  LInfo.fMask := SIF_RANGE or SIF_PAGE or SIF_POS or SIF_DISABLENOSCROLL;
  LInfo.nMin := 0;
  LInfo.nMax := Max(0, AMax);
  LInfo.nPage := Max(0, APage);
  LInfo.nPos := APos;
  if not AEnabled then
  begin
    LInfo.nMax := 0;
    LInfo.nPage := 0;
  end;
  Winapi.Windows.SetScrollInfo(Handle, ABar, LInfo, True);
end;

procedure TCWSHelpViewer.UpdateScrollBars;
var
  LContentW, LContentH, LPass: Integer;
  LNeedH: Boolean;
begin
  if not HandleAllocated or FInScrollBars then
    Exit;
  if FScrollBars <> nil then
  begin
    FScrollBars.ScrollChanged;
    Exit;
  end;
  FInScrollBars := True;
  try
    for LPass := 1 to 2 do
    begin
      LContentW := Ceil(FLayout.ContentWidth * FCanvasScale - 0.01);
      LContentH := Ceil(FLayout.ContentHeight * FCanvasScale);
      LNeedH := LContentW > ClientWidth;
      if LNeedH <> ((GetWindowLong(Handle, GWL_STYLE) and WS_HSCROLL) <> 0) then
      begin
        ShowScrollBar(Handle, SB_HORZ, LNeedH);
        Continue;
      end;
      Break;
    end;
    SetScrollInfo(SB_VERT, LContentH - 1, ClientHeight, Round(FScrollY * FCanvasScale),
      LContentH > ClientHeight);
    if (GetWindowLong(Handle, GWL_STYLE) and WS_HSCROLL) <> 0 then
      SetScrollInfo(SB_HORZ, LContentW - 1, ClientWidth, Round(FScrollX * FCanvasScale), True);
  finally
    FInScrollBars := False;
  end;
end;

procedure TCWSHelpViewer.SetScrollBarsClass(AValue: TCWSHelpScrollBarsClass);
begin
  if FScrollBarsClass = AValue then
    Exit;
  FreeAndNil(FScrollBars);
  FScrollBarsClass := AValue;
  if AValue <> nil then
    FScrollBars := AValue.CreateFor(Self, Self);
  RecreateWnd; // with or without the native bars
end;

procedure TCWSHelpViewer.HostScrollInfo(AVertical: Boolean; out APosition, ARange,
  AViewport: Single);
begin
  if AVertical then
  begin
    APosition := FScrollY * FCanvasScale;
    ARange := GetMaxScrollY * FCanvasScale;
    AViewport := ClientHeight;
  end
  else
  begin
    APosition := FScrollX * FCanvasScale;
    ARange := GetMaxScrollX * FCanvasScale;
    AViewport := ClientWidth;
  end;
end;

procedure TCWSHelpViewer.SetScrollPosition(AVertical: Boolean; APosition: Single);
begin
  if FCanvasScale <= 0 then
    Exit;
  if AVertical then
    ScrollTo(FScrollX, APosition / FCanvasScale)
  else
    ScrollTo(APosition / FCanvasScale, FScrollY);
end;

procedure TCWSHelpViewer.WndProc(var Message: TMessage);
begin
  if (FScrollBars <> nil) and not (csDestroying in ComponentState) and
    FScrollBars.HandleMessage(Message) then
  begin
    if (Message.Msg = WM_MOUSEMOVE) and (FLayout.HoverLinkIndex >= 0) then
      SetHoverLink(-1, '');
  end
  else
    inherited WndProc(Message);
end;

procedure TCWSHelpViewer.ScrollTo(AX, AY: Single);
var
  LX, LY: Single;
begin
  EnsureLayout;
  LX := EnsureRange(AX, 0, GetMaxScrollX);
  LY := EnsureRange(AY, 0, GetMaxScrollY);
  // snap to whole device pixels so text stays crisp
  LX := Round(LX * FCanvasScale) / FCanvasScale;
  LY := Round(LY * FCanvasScale) / FCanvasScale;
  FTargetY := LY;
  StopSmoothTimer;
  if (LX <> FScrollX) or (LY <> FScrollY) then
  begin
    FScrollX := LX;
    FScrollY := LY;
    UpdateScrollBars;
    Invalidate;
  end;
end;

procedure TCWSHelpViewer.ScrollBy(ADX, ADY: Single);
var
  LTargetY: Single;
begin
  EnsureLayout;
  // relative to the target of a running animation
  LTargetY := EnsureRange(FTargetY + ADY, 0, GetMaxScrollY);
  if ADX <> 0 then
    ScrollTo(FScrollX + ADX, FScrollY);
  if FSmoothScrolling and HandleAllocated and not (csDesigning in ComponentState) and
     (LTargetY <> FScrollY) then
  begin
    FTargetY := LTargetY;
    StartSmoothTimer;
  end
  else
    ScrollTo(FScrollX, LTargetY);
end;

procedure TCWSHelpViewer.ScrollToTop;
begin
  ScrollTo(0, 0);
end;

function TCWSHelpViewer.ScrollToAnchor(const AAnchor: string): Boolean;
var
  LY: Single;
begin
  EnsureLayout;
  Result := FLayout.GetAnchorY(AAnchor, LY);
  if Result then
    ScrollTo(FScrollX, LY);
end;

procedure TCWSHelpViewer.StartSmoothTimer;
begin
  if HandleAllocated and not FSmoothTimer then
  begin
    SetTimer(Handle, TimerSmooth, 15, nil);
    FSmoothTimer := True;
  end;
end;

procedure TCWSHelpViewer.StopSmoothTimer;
begin
  if FSmoothTimer and HandleAllocated then
    KillTimer(Handle, TimerSmooth);
  FSmoothTimer := False;
end;

procedure TCWSHelpViewer.StartAutoScroll;
begin
  if HandleAllocated and not FAutoScrollTimer then
  begin
    SetTimer(Handle, TimerAutoScroll, 40, nil);
    FAutoScrollTimer := True;
  end;
end;

procedure TCWSHelpViewer.StopAutoScroll;
begin
  if FAutoScrollTimer and HandleAllocated then
    KillTimer(Handle, TimerAutoScroll);
  FAutoScrollTimer := False;
end;

procedure TCWSHelpViewer.WMTimer(var Message: TWMTimer);
var
  LPoint: TPoint;
  LDelta, LNewY: Single;
  LDX, LDY: Single;
begin
  case Message.TimerID of
    TimerSmooth:
      begin
        LDelta := FTargetY - FScrollY;
        if Abs(LDelta) * FCanvasScale < 1 then
        begin
          LNewY := FTargetY;
          StopSmoothTimer;
        end
        else
          LNewY := FScrollY + LDelta * 0.3;
        LNewY := Round(LNewY * FCanvasScale) / FCanvasScale;
        if LNewY <> FScrollY then
        begin
          FScrollY := LNewY;
          UpdateScrollBars;
          Invalidate;
        end
        else
          StopSmoothTimer;
      end;
    TimerAutoScroll:
      begin
        if not FSelecting then
        begin
          StopAutoScroll;
          Exit;
        end;
        GetCursorPos(LPoint);
        LPoint := ScreenToClient(LPoint);
        LDX := 0;
        LDY := 0;
        if LPoint.Y < 0 then
          LDY := LPoint.Y / FCanvasScale / 2
        else if LPoint.Y > ClientHeight then
          LDY := (LPoint.Y - ClientHeight) / FCanvasScale / 2;
        if LPoint.X < 0 then
          LDX := LPoint.X / FCanvasScale / 2
        else if LPoint.X > ClientWidth then
          LDX := (LPoint.X - ClientWidth) / FCanvasScale / 2;
        if (LDX <> 0) or (LDY <> 0) then
        begin
          ScrollTo(FScrollX + LDX, FScrollY + LDY);
          FLayout.ExtendSelection(FLayout.TextPosAtPoint(DocPoint(LPoint.X, LPoint.Y)));
          Invalidate;
        end;
      end;
  end;
end;

procedure TCWSHelpViewer.WMVScroll(var Message: TWMVScroll);
var
  LInfo: TScrollInfo;
  LPos: Single;
begin
  EnsureLayout;
  LInfo := Default(TScrollInfo);
  LInfo.cbSize := SizeOf(LInfo);
  LInfo.fMask := SIF_ALL;
  GetScrollInfo(Handle, SB_VERT, LInfo);
  LPos := FScrollY;
  case Message.ScrollCode of
    SB_LINEUP: LPos := LPos - LineScrollStep * 3;
    SB_LINEDOWN: LPos := LPos + LineScrollStep * 3;
    SB_PAGEUP: LPos := LPos - GetViewHeight * 0.9;
    SB_PAGEDOWN: LPos := LPos + GetViewHeight * 0.9;
    SB_TOP: LPos := 0;
    SB_BOTTOM: LPos := FLayout.ContentHeight;
    SB_THUMBTRACK, SB_THUMBPOSITION: LPos := LInfo.nTrackPos / FCanvasScale;
  else
    Exit;
  end;
  ScrollTo(FScrollX, LPos);
end;

procedure TCWSHelpViewer.WMHScroll(var Message: TWMHScroll);
var
  LInfo: TScrollInfo;
  LPos: Single;
begin
  EnsureLayout;
  LInfo := Default(TScrollInfo);
  LInfo.cbSize := SizeOf(LInfo);
  LInfo.fMask := SIF_ALL;
  GetScrollInfo(Handle, SB_HORZ, LInfo);
  LPos := FScrollX;
  case Message.ScrollCode of
    SB_LINELEFT: LPos := LPos - LineScrollStep * 3;
    SB_LINERIGHT: LPos := LPos + LineScrollStep * 3;
    SB_PAGELEFT: LPos := LPos - GetViewWidth * 0.9;
    SB_PAGERIGHT: LPos := LPos + GetViewWidth * 0.9;
    SB_LEFT: LPos := 0;
    SB_RIGHT: LPos := FLayout.ContentWidth;
    SB_THUMBTRACK, SB_THUMBPOSITION: LPos := LInfo.nTrackPos / FCanvasScale;
  else
    Exit;
  end;
  ScrollTo(LPos, FScrollY);
end;

function TCWSHelpViewer.DoMouseWheel(Shift: TShiftState; WheelDelta: Integer;
  MousePos: TPoint): Boolean;
var
  LLines: Integer;
  LStep: Single;
begin
  Result := inherited DoMouseWheel(Shift, WheelDelta, MousePos);
  if Result then
    Exit;
  Result := True;
  if ssCtrl in Shift then
  begin
    if WheelDelta > 0 then
      ZoomIn
    else
      ZoomOut;
    Exit;
  end;
  EnsureLayout;
  if not SystemParametersInfo(SPI_GETWHEELSCROLLLINES, 0, @LLines, 0) or (LLines <= 0) then
    LLines := 3;
  LStep := -WheelDelta / WHEEL_DELTA * LLines * LineScrollStep;
  if ssShift in Shift then
    ScrollBy(LStep, 0)
  else
    ScrollBy(0, LStep);
end;

procedure TCWSHelpViewer.EnsureRectVisible(const ARect: TRectF);
var
  LViewH, LViewW, LNewX, LNewY: Single;
begin
  LViewH := GetViewHeight;
  LViewW := GetViewWidth;
  LNewY := FScrollY;
  LNewX := FScrollX;
  if (ARect.Top < FScrollY + 16) or (ARect.Bottom > FScrollY + LViewH - 16) then
    LNewY := ARect.Top - LViewH / 3;
  if (ARect.Left < FScrollX) or (ARect.Right > FScrollX + LViewW) then
    LNewX := ARect.Left - LViewW / 3;
  ScrollTo(LNewX, LNewY);
end;

{ Mouse }

function TCWSHelpViewer.DocPoint(X, Y: Integer): TPointF;
begin
  Result := PointF(X / FCanvasScale + FScrollX, Y / FCanvasScale + FScrollY);
end;

procedure TCWSHelpViewer.SetHoverLink(AIndex: Integer; const AHint: string);
begin
  if FLayout.HoverLinkIndex <> AIndex then
  begin
    FLayout.HoverLinkIndex := AIndex;
    Invalidate;
  end;
  if AIndex >= 0 then
  begin
    if not FHintFromLink then
      FSavedHint := Hint;
    if Hint <> AHint then
    begin
      Hint := AHint;
      Application.CancelHint;
    end;
    FHintFromLink := True;
  end
  else if FHintFromLink then
  begin
    Hint := FSavedHint;
    FHintFromLink := False;
    Application.CancelHint;
  end;
end;

procedure TCWSHelpViewer.UpdateHover(X, Y: Integer);
var
  LHit: TCWSHelpHitInfo;
  LHint: string;
begin
  if not FLayout.IsBuilt then
    Exit;
  LHit := FLayout.HitTest(DocPoint(X, Y));
  case LHit.Kind of
    hhkLink:
      begin
        Cursor := crHandPoint;
        if LHit.LinkTitle <> '' then
          LHint := LHit.LinkTitle
        else
          LHint := LHit.Link.Url;
        SetHoverLink(LHit.LinkIndex, LHint);
      end;
    hhkText:
      begin
        Cursor := crIBeam;
        SetHoverLink(-1, '');
      end;
  else
    Cursor := crDefault;
    SetHoverLink(-1, '');
  end;
end;

procedure TCWSHelpViewer.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  if not FSelecting and (FLayout <> nil) and (FLayout.HoverLinkIndex >= 0) then
    SetHoverLink(-1, '');
end;

procedure TCWSHelpViewer.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  LPos: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (Button <> mbLeft) or (csDesigning in ComponentState) then
    Exit;
  if CanFocus and not Focused then
    SetFocus;
  EnsureLayout;
  LPos := FLayout.TextPosAtPoint(DocPoint(X, Y));
  FDownPoint := Point(X, Y);
  FDragged := False;
  if ssDouble in Shift then
  begin
    FLayout.SelectWordAt(LPos);
    FSelecting := False;
    FDragged := True;
  end
  else
  begin
    FLayout.SetSelection(LPos, LPos);
    FSelecting := True;
  end;
  Invalidate;
end;

procedure TCWSHelpViewer.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  LOutside: Boolean;
begin
  inherited MouseMove(Shift, X, Y);
  if csDesigning in ComponentState then
    Exit;
  if FSelecting and (ssLeft in Shift) then
  begin
    if not FDragged and ((Abs(X - FDownPoint.X) > DragThreshold) or
      (Abs(Y - FDownPoint.Y) > DragThreshold)) then
      FDragged := True;
    if FDragged then
    begin
      FLayout.ExtendSelection(FLayout.TextPosAtPoint(DocPoint(X, Y)));
      Invalidate;
      LOutside := (X < 0) or (Y < 0) or (X > ClientWidth) or (Y > ClientHeight);
      if LOutside then
        StartAutoScroll
      else
        StopAutoScroll;
    end;
  end
  else
    UpdateHover(X, Y);
end;

procedure TCWSHelpViewer.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  LHit: TCWSHelpHitInfo;
  LWasSelecting: Boolean;
begin
  inherited MouseUp(Button, Shift, X, Y);
  LWasSelecting := FSelecting;
  FSelecting := False;
  StopAutoScroll;
  if (Button <> mbLeft) or not LWasSelecting or FDragged or (csDesigning in ComponentState) then
    Exit;
  LHit := FLayout.HitTest(DocPoint(X, Y));
  if LHit.Kind = hhkLink then
    FollowLink(LHit.Link);
end;

{ Links }

procedure TCWSHelpViewer.FollowLink(const ATarget: TCWSHelpLinkTarget);
var
  LHandled: Boolean;
begin
  LHandled := False;
  if Assigned(FOnLinkClick) then
    FOnLinkClick(Self, ATarget, LHandled);
  if not LHandled then
    DefaultLinkAction(ATarget);
end;

procedure TCWSHelpViewer.DefaultLinkAction(const ATarget: TCWSHelpLinkTarget);
var
  LParams: TStringList;
  LPath: string;
begin
  case ATarget.Kind of
    hlkAnchor:
      ScrollToAnchor(ATarget.Anchor);
    hlkExternal:
      ShellExecute(Handle, 'open', PChar(ATarget.Url), nil, nil, SW_SHOWNORMAL);
    hlkInternalTopic:
      if Assigned(FOnTopicLink) then
        FOnTopicLink(Self, ATarget.Topic, ATarget.Anchor);
    hlkApp:
      if Assigned(FOnAppLink) then
      begin
        LParams := TStringList.Create;
        try
          CWSHelpParseLinkParams(ATarget.Params, LParams);
          FOnAppLink(Self, ATarget.Action, LParams);
        finally
          LParams.Free;
        end;
      end;
    hlkOther:
      begin
        if ATarget.Scheme <> '' then
          ShellExecute(Handle, 'open', PChar(ATarget.Url), nil, nil, SW_SHOWNORMAL)
        else
        begin
          if FProvider.BaseDirectory <> '' then
            LPath := TPath.Combine(FProvider.BaseDirectory, ATarget.Url.Replace('/', PathDelim))
          else
            LPath := ATarget.Url;
          if TFile.Exists(LPath) then
            ShellExecute(Handle, 'open', PChar(LPath), nil, nil, SW_SHOWNORMAL);
        end;
      end;
  end;
end;

{ Keyboard }

procedure TCWSHelpViewer.WMGetDlgCode(var Message: TWMGetDlgCode);
begin
  Message.Result := DLGC_WANTARROWS;
end;

procedure TCWSHelpViewer.WMSetFocus(var Message: TWMSetFocus);
begin
  inherited;
  Invalidate;
end;

procedure TCWSHelpViewer.WMKillFocus(var Message: TWMKillFocus);
begin
  inherited;
  Invalidate;
end;

procedure TCWSHelpViewer.KeyDown(var Key: Word; Shift: TShiftState);
var
  LPage: Single;
  LCtrl: Boolean;
begin
  inherited KeyDown(Key, Shift);
  EnsureLayout;
  LPage := GetViewHeight * 0.9;
  LCtrl := ssCtrl in Shift;
  case Key of
    VK_UP: ScrollTo(FScrollX, FTargetY - LineScrollStep * 2);
    VK_DOWN: ScrollTo(FScrollX, FTargetY + LineScrollStep * 2);
    VK_LEFT: ScrollTo(FScrollX - LineScrollStep * 2, FScrollY);
    VK_RIGHT: ScrollTo(FScrollX + LineScrollStep * 2, FScrollY);
    VK_PRIOR: ScrollTo(FScrollX, FScrollY - LPage);
    VK_NEXT, VK_SPACE: ScrollTo(FScrollX, FScrollY + LPage);
    VK_HOME: ScrollTo(0, 0);
    VK_END: ScrollTo(FScrollX, FLayout.ContentHeight);
    VK_ADD, VK_OEM_PLUS:
      if LCtrl then ZoomIn else Exit;
    VK_SUBTRACT, VK_OEM_MINUS:
      if LCtrl then ZoomOut else Exit;
    Ord('0'), VK_NUMPAD0:
      if LCtrl then ZoomReset else Exit;
    Ord('A'):
      if LCtrl then SelectAll else Exit;
    Ord('C'), VK_INSERT:
      if LCtrl then CopyToClipboard else Exit;
    Ord('F'):
      Exit;
  else
    Exit;
  end;
  Key := 0;
end;

{ Selection, clipboard, zoom }

procedure TCWSHelpViewer.SelectAll;
begin
  EnsureLayout;
  FLayout.SelectAll;
  Invalidate;
end;

procedure TCWSHelpViewer.ClearSelection;
begin
  FLayout.ClearSelection;
  Invalidate;
end;

procedure TCWSHelpViewer.CopyToClipboard;
var
  LText: string;
begin
  LText := GetSelectedText;
  if LText <> '' then
    Clipboard.AsText := LText;
end;

procedure TCWSHelpViewer.ZoomIn;
begin
  Zoom := CWSHelpZoomIn(Zoom);
end;

procedure TCWSHelpViewer.ZoomOut;
begin
  Zoom := CWSHelpZoomOut(Zoom);
end;

procedure TCWSHelpViewer.ZoomReset;
begin
  Zoom := CWSHelpDefaultZoom;
end;

{ Search }

function TCWSHelpViewer.FindText(const AText: string; AOptions: TCWSHelpFindOptions): Integer;
begin
  EnsureLayout;
  FMatches := nil;
  FCurrentMatch := -1;
  if AText <> '' then
    FMatches := FLayout.FindText(AText, AOptions);
  FLayout.Highlights := FMatches;
  Result := Length(FMatches);
  if Result > 0 then
    GoToMatch(0)
  else
  begin
    FLayout.ClearSelection;
    Invalidate;
  end;
end;

function TCWSHelpViewer.FindTextFromAnchor(const AText, AAnchor: string;
  AOptions: TCWSHelpFindOptions): Integer;
var
  LY: Single;
  LRects: TArray<TRectF>;
  LIndex: Integer;
begin
  Result := FindText(AText, AOptions);
  if (Result > 1) and (AAnchor <> '') and FLayout.GetAnchorY(AAnchor, LY) then
    for LIndex := 0 to Result - 1 do
    begin
      LRects := FLayout.RangeRects(FMatches[LIndex]);
      if (Length(LRects) > 0) and (LRects[0].Top >= LY - 1) then
      begin
        GoToMatch(LIndex);
        Break;
      end;
    end;
end;

procedure TCWSHelpViewer.GoToMatch(AIndex: Integer);
var
  LRects: TArray<TRectF>;
begin
  if (AIndex < 0) or (AIndex >= Length(FMatches)) then
    Exit;
  FCurrentMatch := AIndex;
  FLayout.SetSelection(FMatches[AIndex].StartPos, FMatches[AIndex].EndPos);
  LRects := FLayout.RangeRects(FMatches[AIndex]);
  if Length(LRects) > 0 then
    EnsureRectVisible(LRects[0]);
  Invalidate;
end;

function TCWSHelpViewer.FindNext: Boolean;
begin
  Result := Length(FMatches) > 0;
  if Result then
    GoToMatch((FCurrentMatch + 1) mod Length(FMatches));
end;

function TCWSHelpViewer.FindPrevious: Boolean;
begin
  Result := Length(FMatches) > 0;
  if Result then
    GoToMatch((FCurrentMatch - 1 + Length(FMatches)) mod Length(FMatches));
end;

procedure TCWSHelpViewer.ClearFind;
begin
  FMatches := nil;
  FCurrentMatch := -1;
  FLayout.Highlights := nil;
  Invalidate;
end;

{ Painting }

procedure TCWSHelpViewer.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  Message.Result := 1;
end;

function TCWSHelpViewer.BackColorAlpha: TAlphaColor;
begin
  Result := FStyleSheet.Body.BackColor;
  if CWSHelpIsNullColor(Result) then
    Result := CWSHelpColorToAlpha(clWindow);
end;

function TCWSHelpViewer.EnsureRenderTarget: Boolean;
var
  LHr: HRESULT;
begin
  if FRenderTarget <> nil then
    Exit(True);
  if not HandleAllocated or (ClientWidth <= 0) or (ClientHeight <= 0) then
    Exit(False);
  try
    LHr := D2DFactory.CreateHwndRenderTarget(D2D1RenderTargetProperties(),
      D2D1HwndRenderTargetProperties(Handle, D2D1SizeU(ClientWidth, ClientHeight)),
      FRenderTarget);
  except
    LHr := E_FAIL;
  end;
  Result := Succeeded(LHr) and (FRenderTarget <> nil);
  if not Result then
    FRenderTarget := nil;
end;

procedure TCWSHelpViewer.PaintDirect2D;
var
  LColor: TD2D1ColorF;
  LBack: TAlphaColor;
  LHr: HRESULT;
  LSize: TD2D1SizeU;
begin
  if (ClientWidth <= 0) or (ClientHeight <= 0) then
    Exit;
  if not EnsureRenderTarget then
  begin
    // Direct2D is not usable: fall back to GDI for good
    FD2DFailed := True;
    FLayoutDirty := True;
    EnsureLayout;
    PaintGdi;
    Exit;
  end;
  FRenderTarget.GetPixelSize(LSize);
  if (Integer(LSize.width) <> ClientWidth) or (Integer(LSize.height) <> ClientHeight) then
  begin
    LSize := D2D1SizeU(ClientWidth, ClientHeight);
    FRenderTarget.Resize(LSize);
  end;
  FD2DCanvas.Attach(FRenderTarget);
  FRenderTarget.BeginDraw;
  try
    LBack := BackColorAlpha;
    LColor.r := TAlphaColorRec(LBack).R / 255;
    LColor.g := TAlphaColorRec(LBack).G / 255;
    LColor.b := TAlphaColorRec(LBack).B / 255;
    LColor.a := 1;
    FRenderTarget.Clear(LColor);
    FLayout.Paint(FCanvas, RectF(FScrollX, FScrollY, FScrollX + GetViewWidth,
      FScrollY + GetViewHeight), PointF(-FScrollX, -FScrollY));
    if FScrollBars <> nil then
      FScrollBars.Paint(FCanvas);
  finally
    LHr := FRenderTarget.EndDraw;
    FD2DCanvas.Detach;
  end;
  if LHr = D2DERR_RECREATE_TARGET then
  begin
    FRenderTarget := nil;
    Invalidate;
  end;
end;

procedure TCWSHelpViewer.PaintGdi;
begin
  if (ClientWidth <= 0) or (ClientHeight <= 0) then
    Exit;
  if FBuffer = nil then
  begin
    FBuffer := TBitmap.Create;
    FBuffer.PixelFormat := pf32bit;
  end;
  if (FBuffer.Width <> ClientWidth) or (FBuffer.Height <> ClientHeight) then
    FBuffer.SetSize(ClientWidth, ClientHeight);
  FGdiCanvas.Attach(FBuffer.Canvas.Handle);
  try
    FCanvas.FillRect(RectF(0, 0, ClientWidth / FCanvasScale, ClientHeight / FCanvasScale),
      BackColorAlpha or $FF000000);
    FLayout.Paint(FCanvas, RectF(FScrollX, FScrollY, FScrollX + GetViewWidth,
      FScrollY + GetViewHeight), PointF(-FScrollX, -FScrollY));
  finally
    FGdiCanvas.Detach;
  end;
  if FScrollBars <> nil then
    FScrollBars.Paint(FBuffer.Canvas.Handle);
  BitBlt(Canvas.Handle, 0, 0, ClientWidth, ClientHeight, FBuffer.Canvas.Handle, 0, 0, SRCCOPY);
end;

procedure TCWSHelpViewer.Paint;
begin
  EnsureLayout;
  if FCanvas = nil then
    Exit;
  if FGdiCanvas <> nil then
    PaintGdi
  else
    PaintDirect2D;
end;



end.
