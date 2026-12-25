unit CWS.Help.Fmx.Viewer;

{ FMX help viewer control. A TControl that paints a CWSHelp layout and hosts
  two TScrollBar children. Zoom is implemented with a canvas matrix: the
  layout works in unzoomed logical pixels (width = view width / zoom).
  Scroll positions, distances and content sizes are logical (unzoomed) pixels
  too, as in the VCL viewer; only the view size (FViewW, FViewH), the mouse
  and the scroll bars use zoomed (screen) pixels.

  With ScrollBarsClass set, own scroll bars lie over the content instead of
  the TScrollBar children and the layout gets the full width. }

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes,
  FMX.Types, FMX.Controls, FMX.StdCtrls, FMX.Graphics,
  CWS.Help.Core.Types, CWS.Help.Core.Document, CWS.Help.Core.Style,
  CWS.Help.Core.Canvas, CWS.Help.Core.Layout.Types, CWS.Help.Core.Layout,
  CWS.Help.Core.Content, CWS.Help.Core.Project, CWS.Help.Core.Viewer, CWS.Help.Fmx.Canvas,
  CWS.Help.Fmx.Skin;

type
  /// <summary>Heading of the current document (for outlines).</summary>
  TCWSHelpHeadingInfo = record
    Level: Integer;
    Text: string;
    AnchorId: string;
  end;

  TCWSHelpViewer = class(TControl, ICWSHelpScrollHost)
  private
    FLines: TStringList;
    FDocument: TCWSHelpDocument;
    FOwnsDocument: Boolean;
    FProject: TCWSHelpProject;
    FTopic: TCWSHelpTopic;
    FLayout: TCWSHelpLayout;
    FCanvasAdapter: TCWSHelpFmxCanvas;
    FCanvasIntf: ICWSHelpCanvas;
    FProviderIntf: ICWSHelpImageProvider;
    FProvider: TCWSHelpFmxImageProvider;
    FStyleSheet: TCWSHelpStyleSheet;
    FVBar: TScrollBar;
    FHBar: TScrollBar;
    FScrollBarsClass: TCWSHelpScrollBarsClass;
    FScrollBars: TCWSHelpScrollBars; // nil = FVBar / FHBar
    FTimer: TTimer;
    FZoom: Integer;
    FFileName: string;
    FMessage: string;
    FDesignHint: string;
    FBaseDirectory: string;
    FLoadedDirectory: string;
    FWrapCodeBlocks: Boolean;
    FSmoothScrolling: Boolean;
    FDocumentDirty: Boolean;
    FNeedBuild: Boolean;
    FInLayout: Boolean;
    FSyncingBars: Boolean;
    FViewW: Single;
    FViewH: Single;
    FScrollX: Single;
    FScrollY: Single;
    FTargetX: Single;
    FTargetY: Single;
    FMouseX: Single;
    FMouseY: Single;
    FDragging: Boolean;
    FDragMoved: Boolean;
    FDragAnchor: Integer;
    FPressedLink: Integer;
    FPressPoint: TPointF;
    FMatches: TArray<TCWSHelpTextRange>;
    FCurrentMatch: Integer;
    FOnLinkClick: TCWSHelpLinkClickEvent;
    FOnTopicLink: TCWSHelpTopicLinkEvent;
    FOnAppLink: TCWSHelpAppLinkEvent;
    FOnResolveImage: TCWSHelpResolveImageEvent;
    FOnDocumentChange: TNotifyEvent;
    FOnStyleSheetChanged: TNotifyEvent;
    FPendingAnchor: string;
    FPendingFind: string;
    FPendingFindAnchor: string;
    FPendingFindOptions: TCWSHelpFindOptions;
    procedure ApplyPending;
    procedure SetHighlightCode(const AValue: Boolean);
    function GetHighlightCode: Boolean;
    procedure ResetViewState;
    function GetLines: TStrings;
    procedure SetLines(const AValue: TStrings);
    procedure LinesChanged(Sender: TObject);
    function IsLinesStored: Boolean;
    procedure SetFileName(const AValue: string);
    procedure LoadNamedFile;
    procedure SetText(const ALines, AMessage: string);
    procedure ContentChanged;
    function ShownText: string;
    function GetMarkdown: string;
    procedure SetMarkdown(const AValue: string);
    function GetDocument: TCWSHelpDocument;
    procedure SetStyleSheet(const AValue: TCWSHelpStyleSheet);
    procedure SetZoom(const AValue: Integer);
    procedure SetWrapCodeBlocks(const AValue: Boolean);
    procedure SetBaseDirectory(const AValue: string);
    procedure UpdateProviderBase;
    function GetSelectedText: string;
    function GetMatchCount: Integer;
    function GetZoomFactor: Single;
    function GetContentHeight: Single;
    function GetContentWidth: Single;
    function GetViewWidth: Single;
    function GetViewHeight: Single;
    procedure StyleSheetChanged(Sender: TObject);
    procedure DoResolveImage(Sender: TObject; const ASource: string; var AFileName: string;
      var AStream: TStream);
    procedure BarChange(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    procedure ParseDocument;
    procedure UpdateLayout;
    procedure EnsureLayout;
    procedure UpdateBars;
    procedure SetScroll(AX, AY: Single; AImmediate: Boolean);
    function ClampX(AValue: Single): Single;
    function ClampY(AValue: Single): Single;
    function SnapToPixel(AValue: Single): Single;
    function ViewToDoc(const APoint: TPointF): TPointF;
    procedure EnsureRectVisible(const ARect: TRectF);
    procedure ActivateLink(const ATarget: TCWSHelpLinkTarget);
    procedure UpdateHover(const APoint: TPointF);
    procedure StartTimer;
    procedure ClearMatches;
    procedure GoToMatch(AIndex: Integer);
    procedure SetScrollBarsClass(AValue: TCWSHelpScrollBarsClass);
    { ICWSHelpScrollHost }
    procedure GetScrollInfo(AVertical: Boolean; out APosition, ARange, AViewport: Single);
    procedure SetScrollPosition(AVertical: Boolean; APosition: Single);
  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure Loaded; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure DoMouseLeave; override;
    procedure MouseWheel(Shift: TShiftState; WheelDelta: Integer; var Handled: Boolean); override;
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
    procedure DoDocumentChange; virtual;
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
    /// <summary>Shows an empty document (Lines, Project and Topic are cleared).</summary>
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
    /// <summary>Scrolls so that the heading with the given id is at the top;
    /// False when unknown.</summary>
    function ScrollToAnchor(const AAnchor: string): Boolean;
    procedure ScrollToTop;
    /// <summary>Scrolls to a position in logical pixels (clamped).</summary>
    procedure ScrollTo(AX, AY: Single);
    /// <summary>Scrolls by a distance in logical pixels (clamped). The movement
    /// is animated when SmoothScrolling is True.</summary>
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
    /// <summary>Headings of the current document in order.</summary>
    function GetHeadings: TArray<TCWSHelpHeadingInfo>;
    /// <summary>Forces a full re-layout (e.g. after changing fonts externally).</summary>
    procedure InvalidateLayout;
    /// <summary>The Markdown source (Lines) as one string.</summary>
    property Markdown: string read GetMarkdown write SetMarkdown;
    property SelectedText: string read GetSelectedText;
    /// <summary>Markdown text an empty viewer shows in the form designer, never at
    /// run time.</summary>
    property DesignHint: string read FDesignHint write FDesignHint;
    property MatchCount: Integer read GetMatchCount;
    property CurrentMatch: Integer read FCurrentMatch;
    /// <summary>The parsed document (owned by the viewer; changes on reload).</summary>
    property Document: TCWSHelpDocument read GetDocument;
    /// <summary>Project / topic of the last ShowTopic / LoadDocument (or nil).</summary>
    property Project: TCWSHelpProject read FProject;
    property Topic: TCWSHelpTopic read FTopic;
    property ScrollX: Single read FScrollX;
    property ScrollY: Single read FScrollY;
    property ContentWidth: Single read GetContentWidth;
    property ContentHeight: Single read GetContentHeight;
    /// <summary>Own scroll bars that lie over the content; nil (default) = FMX
    /// scroll bars beside it.</summary>
    property ScrollBarsClass: TCWSHelpScrollBarsClass read FScrollBarsClass write SetScrollBarsClass;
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
    property OnKeyDown;
    property OnKeyUp;
    property OnEnter;
    property OnExit;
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
    /// <summary>Syntax colouring of fenced code blocks with a known language.</summary>
    property HighlightCode: Boolean read GetHighlightCode write SetHighlightCode default True;
    /// <summary>Zoom in percent (CWSHelpMinZoom..CWSHelpMaxZoom, 25..500).</summary>
    property Zoom: Integer read FZoom write SetZoom default CWSHelpDefaultZoom;
    property SmoothScrolling: Boolean read FSmoothScrolling write FSmoothScrolling default True;
    property OnLinkClick: TCWSHelpLinkClickEvent read FOnLinkClick write FOnLinkClick;
    property OnTopicLink: TCWSHelpTopicLinkEvent read FOnTopicLink write FOnTopicLink;
    property OnAppLink: TCWSHelpAppLinkEvent read FOnAppLink write FOnAppLink;
    /// <summary>Supplies an image as file name or stream (the viewer frees the
    /// stream, see TCWSHelpResolveImageEvent).</summary>
    property OnResolveImage: TCWSHelpResolveImageEvent read FOnResolveImage write FOnResolveImage;
    /// <summary>Fired after a new document was parsed.</summary>
    property OnDocumentChange: TNotifyEvent read FOnDocumentChange write FOnDocumentChange;
    /// <summary>Fires after the style sheet changed (the container re-themes its chrome).</summary>
    property OnStyleSheetChanged: TNotifyEvent read FOnStyleSheetChanged write FOnStyleSheetChanged;
  end;

implementation

uses
  System.Math, System.Math.Vectors, System.IOUtils, System.Generics.Collections,
  FMX.Platform,
  CWS.Help.Core.Parser, CWS.Help.Fmx.Platform;

const
  BarSize = 14;
  LineScrollStep = 16; // logical pixels
  WheelLines = 3;
  DragThreshold = 4;
  EmptyViewerHint = 'Set **FileName** to a Markdown file or enter text in **Lines**.' + sLineBreak +
    sLineBreak + '*This hint is shown in the designer only.*';

{ TCWSHelpViewer }

constructor TCWSHelpViewer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FZoom := CWSHelpDefaultZoom;
  FSmoothScrolling := True;
  FPressedLink := -1;
  FCurrentMatch := -1;
  FDesignHint := EmptyViewerHint;
  FDocumentDirty := True;
  FNeedBuild := True;
  FLines := TStringList.Create;
  FLines.OnChange := LinesChanged;
  FStyleSheet := TCWSHelpStyleSheet.Create;
  FStyleSheet.OnChange := StyleSheetChanged;
  FCanvasAdapter := TCWSHelpFmxCanvas.Create;
  FCanvasIntf := FCanvasAdapter;
  FProvider := TCWSHelpFmxImageProvider.Create(Self);
  FProvider.OnResolve := DoResolveImage;
  FProviderIntf := FProvider;
  FLayout := TCWSHelpLayout.Create;
  FLayout.ImageProvider := FProviderIntf;
  FOwnsDocument := True;

  CanFocus := True;
  AutoCapture := True;
  ClipChildren := True;
  SetAcceptsControls(False);
  Cursor := crDefault;
  ShowHint := True;
  Width := 400;
  Height := 300;

  FVBar := TScrollBar.Create(Self);
  FVBar.Stored := False;
  FVBar.Locked := True;
  FVBar.Orientation := TOrientation.Vertical;
  FVBar.Visible := False;
  FVBar.OnChange := BarChange;
  FVBar.Parent := Self;
  FHBar := TScrollBar.Create(Self);
  FHBar.Stored := False;
  FHBar.Locked := True;
  FHBar.Orientation := TOrientation.Horizontal;
  FHBar.Visible := False;
  FHBar.OnChange := BarChange;
  FHBar.Parent := Self;

  FTimer := TTimer.Create(nil);
  FTimer.Enabled := False;
  FTimer.Interval := 16;
  FTimer.OnTimer := TimerTick;
end;

destructor TCWSHelpViewer.Destroy;
begin
  FTimer.Free;
  FLayout.Clear;
  FLayout.Free;
  if FOwnsDocument then
    FDocument.Free;
  FProviderIntf := nil;
  FCanvasIntf := nil;
  FStyleSheet.Free;
  FLines.Free;
  inherited;
end;

procedure TCWSHelpViewer.Loaded;
begin
  inherited;
  if FFileName <> '' then
    LoadNamedFile
  else
    InvalidateLayout;
end;

{ ---- properties ---- }

procedure TCWSHelpViewer.SetBaseDirectory(const AValue: string);
begin
  if AValue <> FBaseDirectory then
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

function TCWSHelpViewer.GetHighlightCode: Boolean;
begin
  Result := FLayout.HighlightCode;
end;

procedure TCWSHelpViewer.SetHighlightCode(const AValue: Boolean);
begin
  if AValue <> FLayout.HighlightCode then
  begin
    FLayout.HighlightCode := AValue;
    InvalidateLayout;
  end;
end;

function TCWSHelpViewer.GetLines: TStrings;
begin
  Result := FLines;
end;

function TCWSHelpViewer.IsLinesStored: Boolean;
begin
  Result := FFileName = '';
end;

procedure TCWSHelpViewer.SetLines(const AValue: TStrings);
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

function TCWSHelpViewer.GetDocument: TCWSHelpDocument;
begin
  if FDocumentDirty then
    ParseDocument;
  Result := FDocument;
end;

procedure TCWSHelpViewer.SetStyleSheet(const AValue: TCWSHelpStyleSheet);
begin
  FStyleSheet.Assign(AValue);
end;

procedure TCWSHelpViewer.SetZoom(const AValue: Integer);
begin
  if CWSHelpClampZoom(AValue) <> FZoom then
  begin
    FZoom := CWSHelpClampZoom(AValue);
    // decide again whether the bars are needed (they may not be when zooming out)
    FVBar.Visible := False;
    FHBar.Visible := False;
    UpdateLayout;
    Repaint;
  end;
end;

procedure TCWSHelpViewer.SetWrapCodeBlocks(const AValue: Boolean);
begin
  if AValue <> FWrapCodeBlocks then
  begin
    FWrapCodeBlocks := AValue;
    FLayout.WrapCodeBlocks := AValue;
    InvalidateLayout;
  end;
end;

function TCWSHelpViewer.GetMatchCount: Integer;
begin
  Result := Length(FMatches);
end;

function TCWSHelpViewer.GetZoomFactor: Single;
begin
  Result := FZoom / 100;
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

function TCWSHelpViewer.GetViewWidth: Single;
begin
  Result := FViewW / GetZoomFactor;
end;

function TCWSHelpViewer.GetViewHeight: Single;
begin
  Result := FViewH / GetZoomFactor;
end;

function TCWSHelpViewer.GetSelectedText: string;
begin
  EnsureLayout;
  Result := FLayout.SelectedText;
end;

procedure TCWSHelpViewer.StyleSheetChanged(Sender: TObject);
begin
  InvalidateLayout;
  if Assigned(FOnStyleSheetChanged) then
    FOnStyleSheetChanged(Self);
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

procedure TCWSHelpViewer.DoDocumentChange;
begin
  if Assigned(FOnDocumentChange) then
    FOnDocumentChange(Self);
end;

{ ---- loading ---- }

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
    Markdown := LReader.ReadToEnd;
  finally
    LReader.Free;
  end;
end;

procedure TCWSHelpViewer.ResetViewState;
begin
  FPendingAnchor := '';
  FPendingFind := '';
  FPendingFindAnchor := '';
  FNeedBuild := True;
  FScrollX := 0;
  FScrollY := 0;
  FTargetX := 0;
  FTargetY := 0;
  FDragging := False;
  FPressedLink := -1;
  FLayout.ClearImageCache;
  FProvider.ClearCache;
  FVBar.Visible := False;
  FHBar.Visible := False;
  if not (csLoading in ComponentState) then
  begin
    UpdateLayout;
    Repaint;
    DoDocumentChange;
  end;
end;

procedure TCWSHelpViewer.ParseDocument;
begin
  FLayout.Clear;
  if FOwnsDocument then
    FDocument.Free;
  FDocument := nil;
  FOwnsDocument := True;
  FDocument := TCWSHelpMarkdownParser.ParseText(ShownText);
  FDocumentDirty := False;
  FNeedBuild := True;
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
  ClearMatches;
  FLayout.Clear;
  FProject := nil;
  FTopic := nil;
  FDocumentDirty := True;
  ResetViewState;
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
  ClearMatches;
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
  ResetViewState;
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

procedure TCWSHelpViewer.InvalidateLayout;
begin
  FNeedBuild := True;
  if not (csLoading in ComponentState) then
  begin
    UpdateLayout;
    Repaint;
  end;
end;

function TCWSHelpViewer.GetHeadings: TArray<TCWSHelpHeadingInfo>;
var
  LList: TList<TCWSHelpHeadingInfo>;
begin
  LList := TList<TCWSHelpHeadingInfo>.Create;
  try
    if Document <> nil then
      Document.Walk(
        procedure(const ANode: TCWSHelpNode; var AContinue: Boolean)
        var
          LInfo: TCWSHelpHeadingInfo;
        begin
          if ANode is TCWSHelpHeading then
          begin
            LInfo.Level := TCWSHelpHeading(ANode).Level;
            LInfo.AnchorId := TCWSHelpHeading(ANode).AnchorId;
            LInfo.Text := ANode.PlainText;
            LList.Add(LInfo);
          end;
        end);
    Result := LList.ToArray;
  finally
    LList.Free;
  end;
end;

{ ---- layout and scrolling ---- }

procedure TCWSHelpViewer.UpdateLayout;
var
  LZoom: Single;
  LNeedV, LNeedH: Boolean;
  LAnchorPos, LPass: Integer;
  LHadAnchor: Boolean;
  LViewW, LViewH, LAnchorOffset: Single;
begin
  // FTimer is the last part made by the constructor
  if FInLayout or (FTimer = nil) or (csLoading in ComponentState) or
     (csDestroying in ComponentState) or (Width < 1) or (Height < 1) then
    Exit;
  FInLayout := True;
  try
    if FDocumentDirty then
      ParseDocument;
    LZoom := GetZoomFactor;
    // keep the text at the top of the view in place when the line breaks change
    LHadAnchor := FLayout.IsBuilt and (FScrollY > 0);
    LAnchorPos := 0;
    LAnchorOffset := 0;
    if LHadAnchor then
    begin
      LAnchorPos := FLayout.TextPosAtPoint(PointF(0, FScrollY + 1));
      LAnchorOffset := FScrollY - FLayout.CaretRect(LAnchorPos).Top;
    end;
    FLayout.WrapCodeBlocks := FWrapCodeBlocks;
    LNeedV := FVBar.Visible;
    LNeedH := FHBar.Visible;
    for LPass := 1 to 3 do
    begin
      LViewW := Width - IfThen(LNeedV, BarSize, 0);
      LViewH := Height - IfThen(LNeedH, BarSize, 0);
      if FNeedBuild or not FLayout.IsBuilt then
      begin
        FLayout.Build(FDocument, FStyleSheet, FCanvasIntf, Max(1, LViewW / LZoom));
        FNeedBuild := False;
      end
      else
        FLayout.Relayout(Max(1, LViewW / LZoom));
      if FScrollBars <> nil then
        Break; // they take no room
      if (not LNeedV) and (FLayout.ContentHeight * LZoom > LViewH + 0.5) then
        LNeedV := True
      else if (not LNeedH) and (FLayout.ContentWidth * LZoom > LViewW + 0.5) then
        LNeedH := True
      else
        Break;
    end;
    FViewW := LViewW;
    FViewH := LViewH;
    FVBar.Visible := LNeedV;
    FHBar.Visible := LNeedH;
    if LHadAnchor then
      FScrollY := FLayout.CaretRect(LAnchorPos).Top + LAnchorOffset;
    FScrollX := ClampX(FScrollX);
    FScrollY := ClampY(FScrollY);
    FTargetX := FScrollX;
    FTargetY := FScrollY;
    UpdateBars;
  finally
    FInLayout := False;
  end;
  ApplyPending;
end;

procedure TCWSHelpViewer.EnsureLayout;
begin
  if FDocumentDirty or FNeedBuild or not FLayout.IsBuilt then
    UpdateLayout;
end;

procedure TCWSHelpViewer.ApplyPending;
var
  LAnchor, LFind, LFindAnchor: string;
begin
  if not FLayout.IsBuilt then
    Exit;
  LAnchor := FPendingAnchor;
  LFind := FPendingFind;
  LFindAnchor := FPendingFindAnchor;
  FPendingAnchor := '';
  FPendingFind := '';
  FPendingFindAnchor := '';
  if LAnchor <> '' then
    ScrollToAnchor(LAnchor);
  if LFind <> '' then
    FindTextFromAnchor(LFind, LFindAnchor, FPendingFindOptions);
end;

procedure TCWSHelpViewer.UpdateBars;
var
  LZoom: Single;
begin
  if FScrollBars <> nil then
  begin
    FScrollBars.ScrollChanged;
    Exit;
  end;
  FSyncingBars := True;
  try
    LZoom := GetZoomFactor;
    FVBar.SetBounds(Width - BarSize, 0, BarSize, FViewH);
    FHBar.SetBounds(0, Height - BarSize, FViewW, BarSize);
    FVBar.Min := 0;
    FVBar.Max := Max(FLayout.ContentHeight * LZoom, FViewH);
    FVBar.ViewportSize := FViewH;
    FVBar.SmallChange := LineScrollStep * WheelLines * LZoom;
    FVBar.Value := FScrollY * LZoom;
    FHBar.Min := 0;
    FHBar.Max := Max(FLayout.ContentWidth * LZoom, FViewW);
    FHBar.ViewportSize := FViewW;
    FHBar.SmallChange := LineScrollStep * WheelLines * LZoom;
    FHBar.Value := FScrollX * LZoom;
  finally
    FSyncingBars := False;
  end;
end;

procedure TCWSHelpViewer.BarChange(Sender: TObject);
begin
  if FSyncingBars then
    Exit;
  SetScroll(FHBar.Value / GetZoomFactor, FVBar.Value / GetZoomFactor, True);
end;

procedure TCWSHelpViewer.SetScrollBarsClass(AValue: TCWSHelpScrollBarsClass);
begin
  if AValue = FScrollBarsClass then
    Exit;
  FScrollBarsClass := AValue;
  FreeAndNil(FScrollBars);
  FVBar.Visible := False;
  FHBar.Visible := False;
  if AValue <> nil then
    FScrollBars := AValue.CreateFor(Self, Self, Self);
  UpdateLayout;
  Repaint;
end;

procedure TCWSHelpViewer.GetScrollInfo(AVertical: Boolean; out APosition, ARange,
  AViewport: Single);
begin
  // no EnsureLayout: called while painting and inside UpdateLayout
  if AVertical then
  begin
    AViewport := FViewH;
    APosition := FScrollY * GetZoomFactor;
    ARange := Max(0, FLayout.ContentHeight * GetZoomFactor - FViewH);
  end
  else
  begin
    AViewport := FViewW;
    APosition := FScrollX * GetZoomFactor;
    ARange := Max(0, FLayout.ContentWidth * GetZoomFactor - FViewW);
  end;
end;

procedure TCWSHelpViewer.SetScrollPosition(AVertical: Boolean; APosition: Single);
begin
  if AVertical then
    SetScroll(FScrollX, APosition / GetZoomFactor, True)
  else
    SetScroll(APosition / GetZoomFactor, FScrollY, True);
end;

function TCWSHelpViewer.ClampX(AValue: Single): Single;
begin
  Result := EnsureRange(AValue, 0, Max(0, FLayout.ContentWidth - GetViewWidth));
end;

function TCWSHelpViewer.ClampY(AValue: Single): Single;
begin
  Result := EnsureRange(AValue, 0, Max(0, FLayout.ContentHeight - GetViewHeight));
end;

function TCWSHelpViewer.SnapToPixel(AValue: Single): Single;
begin
  Result := Round(AValue * GetZoomFactor) / GetZoomFactor;
end;

procedure TCWSHelpViewer.SetScroll(AX, AY: Single; AImmediate: Boolean);
begin
  EnsureLayout;
  // snap to whole screen pixels so text stays crisp
  FTargetX := SnapToPixel(ClampX(AX));
  FTargetY := SnapToPixel(ClampY(AY));
  if AImmediate or (csDesigning in ComponentState) then
  begin
    FScrollX := FTargetX;
    FScrollY := FTargetY;
    UpdateBars;
    Repaint;
  end
  else
    StartTimer;
end;

procedure TCWSHelpViewer.ScrollBy(ADX, ADY: Single);
begin
  SetScroll(FTargetX + ADX, FTargetY + ADY, not FSmoothScrolling);
end;

procedure TCWSHelpViewer.ScrollTo(AX, AY: Single);
begin
  SetScroll(AX, AY, True);
end;

procedure TCWSHelpViewer.ScrollToTop;
begin
  SetScroll(0, 0, True);
end;

function TCWSHelpViewer.ScrollToAnchor(const AAnchor: string): Boolean;
var
  LY: Single;
begin
  EnsureLayout;
  Result := FLayout.IsBuilt and FLayout.GetAnchorY(AAnchor, LY);
  if Result then
    SetScroll(FScrollX, LY, True);
  if (not Result) and (not FLayout.IsBuilt) then
    FPendingAnchor := AAnchor;
end;

procedure TCWSHelpViewer.StartTimer;
begin
  FTimer.Enabled := True;
end;

procedure TCWSHelpViewer.TimerTick(Sender: TObject);
var
  LBusy: Boolean;
  LDX, LDY, LTolerance: Single;
  LPoint: TPointF;
begin
  LBusy := False;
  LTolerance := 0.5 / GetZoomFactor; // half a screen pixel
  if FDragging and FDragMoved then
  begin
    LDX := 0;
    LDY := 0;
    if FMouseY < 0 then
      LDY := FMouseY
    else if FMouseY > FViewH then
      LDY := FMouseY - FViewH;
    if FMouseX < 0 then
      LDX := FMouseX
    else if FMouseX > FViewW then
      LDX := FMouseX - FViewW;
    if (LDX <> 0) or (LDY <> 0) then
    begin
      FTargetX := ClampX(FScrollX + LDX / GetZoomFactor / 3);
      FTargetY := ClampY(FScrollY + LDY / GetZoomFactor / 3);
      FScrollX := FTargetX;
      FScrollY := FTargetY;
      LPoint := ViewToDoc(PointF(FMouseX, FMouseY));
      FLayout.ExtendSelection(FLayout.TextPosAtPoint(LPoint));
      UpdateBars;
      Repaint;
      LBusy := True;
    end;
  end;
  if (Abs(FTargetY - FScrollY) > LTolerance) or (Abs(FTargetX - FScrollX) > LTolerance) then
  begin
    FScrollY := FScrollY + (FTargetY - FScrollY) * 0.35;
    FScrollX := FScrollX + (FTargetX - FScrollX) * 0.35;
    if Abs(FTargetY - FScrollY) <= LTolerance then
      FScrollY := FTargetY;
    if Abs(FTargetX - FScrollX) <= LTolerance then
      FScrollX := FTargetX;
    UpdateBars;
    Repaint;
    LBusy := True;
  end
  else if (FScrollX <> FTargetX) or (FScrollY <> FTargetY) then
  begin
    FScrollX := FTargetX;
    FScrollY := FTargetY;
    UpdateBars;
    Repaint;
  end;
  if not LBusy then
    FTimer.Enabled := False;
end;

function TCWSHelpViewer.ViewToDoc(const APoint: TPointF): TPointF;
var
  LZoom: Single;
begin
  LZoom := GetZoomFactor;
  Result := PointF((APoint.X + Round(FScrollX * LZoom)) / LZoom,
    (APoint.Y + Round(FScrollY * LZoom)) / LZoom);
end;

procedure TCWSHelpViewer.EnsureRectVisible(const ARect: TRectF);
var
  LViewW, LViewH, LNewX, LNewY: Single;
begin
  LViewW := GetViewWidth;
  LViewH := GetViewHeight;
  LNewX := FScrollX;
  LNewY := FScrollY;
  if (ARect.Top < FScrollY + 16) or (ARect.Bottom > FScrollY + LViewH - 16) then
    LNewY := ARect.Top - LViewH / 3;
  if (ARect.Left < FScrollX) or (ARect.Right > FScrollX + LViewW) then
    LNewX := ARect.Left - LViewW / 3;
  SetScroll(LNewX, LNewY, True);
end;

procedure TCWSHelpViewer.Resize;
begin
  inherited;
  UpdateLayout;
end;

{ ---- painting ---- }

procedure TCWSHelpViewer.Paint;
var
  LState: TCanvasSaveState;
  LZoom, LSX, LSY: Single;
  LBack: TAlphaColor;
begin
  inherited;
  LBack := FStyleSheet.Body.BackColor;
  if not CWSHelpIsNullColor(LBack) then
  begin
    Canvas.Fill.Kind := TBrushKind.Solid;
    Canvas.Fill.Color := LBack;
    Canvas.FillRect(LocalRect, 0, 0, [], 1);
  end;
  if (FDocument = nil) or not FLayout.IsBuilt then
    Exit;
  LZoom := GetZoomFactor;
  LSX := Round(FScrollX * LZoom);
  LSY := Round(FScrollY * LZoom);
  LState := Canvas.SaveState;
  try
    Canvas.IntersectClipRect(RectF(0, 0, FViewW, FViewH));
    Canvas.SetMatrix(TMatrix.CreateScaling(LZoom, LZoom) * Canvas.Matrix);
    FCanvasAdapter.Canvas := Canvas;
    FLayout.Paint(FCanvasIntf,
      RectF(LSX / LZoom, LSY / LZoom, (LSX + FViewW) / LZoom, (LSY + FViewH) / LZoom),
      PointF(-LSX / LZoom, -LSY / LZoom));
  finally
    FCanvasAdapter.Canvas := nil;
    Canvas.RestoreState(LState);
  end;
end;

{ ---- links ---- }

procedure TCWSHelpViewer.ActivateLink(const ATarget: TCWSHelpLinkTarget);
var
  LHandled: Boolean;
  LParams: TStringList;
  LPath: string;
begin
  LHandled := False;
  if Assigned(FOnLinkClick) then
    FOnLinkClick(Self, ATarget, LHandled);
  if LHandled then
    Exit;
  case ATarget.Kind of
    hlkAnchor:
      ScrollToAnchor(ATarget.Anchor);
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
    hlkExternal:
      CWSHelpOpenUrl(ATarget.Url);
    hlkOther:
      begin
        LPath := ATarget.Url.Replace('/', PathDelim);
        if not TPath.IsPathRooted(LPath) then
          LPath := TPath.Combine(FProvider.BaseDirectory, LPath);
        if TFile.Exists(LPath) then
          CWSHelpOpenUrl(LPath)
        else if ATarget.Scheme <> '' then
          CWSHelpOpenUrl(ATarget.Url);
      end;
  end;
end;

procedure TCWSHelpViewer.UpdateHover(const APoint: TPointF);
var
  LHit: TCWSHelpHitInfo;
  LNewIndex: Integer;
  LCursor: TCursor;
begin
  if not FLayout.IsBuilt then
    Exit;
  LHit := FLayout.HitTest(ViewToDoc(APoint));
  if LHit.Kind = hhkLink then
  begin
    LNewIndex := LHit.LinkIndex;
    LCursor := crHandPoint;
    if LHit.LinkTitle <> '' then
      Hint := LHit.LinkTitle
    else
      Hint := LHit.Link.Url;
  end
  else
  begin
    LNewIndex := -1;
    if LHit.Kind = hhkText then
      LCursor := crIBeam
    else
      LCursor := crDefault;
    Hint := '';
  end;
  if Cursor <> LCursor then
    Cursor := LCursor;
  if LNewIndex <> FLayout.HoverLinkIndex then
  begin
    FLayout.HoverLinkIndex := LNewIndex;
    Repaint;
  end;
end;

{ ---- mouse ---- }

procedure TCWSHelpViewer.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  LHit: TCWSHelpHitInfo;
  LPos: Integer;
begin
  inherited;
  if not FLayout.IsBuilt or (csDesigning in ComponentState) then
    Exit;
  SetFocus;
  FMouseX := X;
  FMouseY := Y;
  if Button <> TMouseButton.mbLeft then
    Exit;
  LHit := FLayout.HitTest(ViewToDoc(PointF(X, Y)));
  LPos := LHit.TextPos;
  if ssDouble in Shift then
  begin
    FLayout.SelectWordAt(LPos);
    FDragging := False;
    Repaint;
    Exit;
  end;
  FPressPoint := PointF(X, Y);
  FDragMoved := False;
  FDragging := True;
  FDragAnchor := LPos;
  if LHit.Kind = hhkLink then
    FPressedLink := LHit.LinkIndex
  else
    FPressedLink := -1;
  FLayout.ClearSelection;
  Repaint;
end;

procedure TCWSHelpViewer.MouseMove(Shift: TShiftState; X, Y: Single);
var
  LPoint: TPointF;
begin
  inherited;
  if csDesigning in ComponentState then
    Exit;
  FMouseX := X;
  FMouseY := Y;
  if FDragging then
  begin
    if not FDragMoved and (PointF(X, Y).Distance(FPressPoint) >= DragThreshold) then
      FDragMoved := True;
    if FDragMoved then
    begin
      LPoint := ViewToDoc(PointF(X, Y));
      FLayout.SetSelection(FDragAnchor, FLayout.TextPosAtPoint(LPoint));
      StartTimer;
      Repaint;
    end;
  end
  else
    UpdateHover(PointF(X, Y));
end;

procedure TCWSHelpViewer.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single);
var
  LHit: TCWSHelpHitInfo;
  LTarget: TCWSHelpLinkTarget;
begin
  inherited;
  if not FDragging then
    Exit;
  FDragging := False;
  if (not FDragMoved) and (FPressedLink >= 0) and FLayout.IsBuilt then
  begin
    LHit := FLayout.HitTest(ViewToDoc(PointF(X, Y)));
    if (LHit.Kind = hhkLink) and (LHit.LinkIndex = FPressedLink) then
    begin
      LTarget := LHit.Link;
      FPressedLink := -1;
      ActivateLink(LTarget);
      Exit;
    end;
  end;
  FPressedLink := -1;
  UpdateHover(PointF(X, Y));
end;

procedure TCWSHelpViewer.DoMouseLeave;
begin
  inherited;
  if FLayout.HoverLinkIndex <> -1 then
  begin
    FLayout.HoverLinkIndex := -1;
    Repaint;
  end;
end;

procedure TCWSHelpViewer.MouseWheel(Shift: TShiftState; WheelDelta: Integer;
  var Handled: Boolean);
var
  LDelta: Single;
begin
  inherited;
  if Handled then
    Exit;
  Handled := True;
  if (ssCtrl in Shift) or (ssCommand in Shift) then
  begin
    if WheelDelta > 0 then
      ZoomIn
    else
      ZoomOut;
    Exit;
  end;
  LDelta := -WheelDelta / 120 * WheelLines * LineScrollStep;
  if ssShift in Shift then
    ScrollBy(LDelta, 0)
  else
    ScrollBy(0, LDelta);
end;

{ ---- keyboard ---- }

procedure TCWSHelpViewer.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
var
  LCtrl, LHandled: Boolean;
  LUp: WideChar;
  LPage: Single;
begin
  inherited; // OnKeyDown first: it may consume the key
  if (Key = 0) and (KeyChar = #0) then
    Exit;
  EnsureLayout;
  LPage := GetViewHeight * 0.9;
  LHandled := True;
  LCtrl := (ssCtrl in Shift) or (ssCommand in Shift);
  LUp := UpCase(KeyChar);
  if LCtrl and ((Key = vkA) or (LUp = 'A')) then
    SelectAll
  else if LCtrl and ((Key = vkC) or (Key = vkInsert) or (LUp = 'C')) then
    CopyToClipboard
  else if LCtrl and ((Key = vkAdd) or (Key = vkEqual) or (KeyChar = '+') or (KeyChar = '=')) then
    ZoomIn
  else if LCtrl and ((Key = vkSubtract) or (Key = vkMinus) or (KeyChar = '-')) then
    ZoomOut
  else if LCtrl and ((Key = vkNumpad0) or (Key = vk0) or (KeyChar = '0')) then
    ZoomReset
  else if (KeyChar = ' ') or (Key = vkSpace) then
    ScrollBy(0, LPage)
  else
    case Key of
      vkUp: ScrollBy(0, -LineScrollStep * 2);
      vkDown: ScrollBy(0, LineScrollStep * 2);
      vkLeft: ScrollBy(-LineScrollStep * 2, 0);
      vkRight: ScrollBy(LineScrollStep * 2, 0);
      vkPrior: ScrollBy(0, -LPage);
      vkNext: ScrollBy(0, LPage);
      vkHome: SetScroll(0, 0, not FSmoothScrolling);
      vkEnd: SetScroll(FTargetX, FLayout.ContentHeight, not FSmoothScrolling);
    else
      LHandled := False;
    end;
  if LHandled then
  begin
    Key := 0;
    KeyChar := #0;
  end;
end;

{ ---- selection and clipboard ---- }

procedure TCWSHelpViewer.SelectAll;
begin
  EnsureLayout;
  FLayout.SelectAll;
  Repaint;
end;

procedure TCWSHelpViewer.ClearSelection;
begin
  FLayout.ClearSelection;
  Repaint;
end;

procedure TCWSHelpViewer.CopyToClipboard;
var
  LService: IFMXClipboardService;
begin
  if FLayout.HasSelection and
     TPlatformServices.Current.SupportsPlatformService(IFMXClipboardService, LService) then
    LService.SetClipboard(FLayout.SelectedText);
end;

{ ---- zoom ---- }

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

{ ---- search ---- }

procedure TCWSHelpViewer.ClearMatches;
begin
  FMatches := nil;
  FCurrentMatch := -1;
  FLayout.Highlights := nil;
end;

procedure TCWSHelpViewer.ClearFind;
begin
  FPendingFind := '';
  FPendingFindAnchor := '';
  ClearMatches;
  Repaint;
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
  Repaint;
end;

function TCWSHelpViewer.FindText(const AText: string; AOptions: TCWSHelpFindOptions): Integer;
begin
  EnsureLayout;
  FPendingFind := '';
  FPendingFindAnchor := '';
  ClearMatches;
  if (AText <> '') and not FLayout.IsBuilt then
  begin
    FPendingFind := AText;
    FPendingFindOptions := AOptions;
  end;
  if (AText <> '') and FLayout.IsBuilt then
    FMatches := FLayout.FindText(AText, AOptions);
  FLayout.Highlights := FMatches;
  Result := Length(FMatches);
  if Result > 0 then
    GoToMatch(0)
  else
  begin
    FLayout.ClearSelection;
    Repaint;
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
  if FPendingFind <> '' then
    FPendingFindAnchor := AAnchor;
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

end.
