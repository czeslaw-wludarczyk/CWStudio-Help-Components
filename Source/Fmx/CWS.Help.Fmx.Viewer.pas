unit CWS.Help.Fmx.Viewer;

{ FMX help viewer control. A TControl that paints a CWSHelp layout and hosts
  two TScrollBar children. Zoom is implemented with a canvas matrix: the
  layout works in unzoomed logical pixels (width = view width / zoom).
  Scroll positions are kept in zoomed (screen) pixels. }

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes,
  FMX.Types, FMX.Controls, FMX.StdCtrls, FMX.Graphics,
  CWS.Help.Core.Types, CWS.Help.Core.Document, CWS.Help.Core.Style,
  CWS.Help.Core.Canvas, CWS.Help.Core.Layout.Types, CWS.Help.Core.Layout,
  CWS.Help.Core.Project, CWS.Help.Fmx.Canvas;

type
  TCWSHelpLinkClickEvent = procedure(Sender: TObject; const Target: TCWSHelpLinkTarget;
    var Handled: Boolean) of object;
  TCWSHelpTopicLinkEvent = procedure(Sender: TObject; const Topic, Anchor: string) of object;
  TCWSHelpAppLinkEvent = procedure(Sender: TObject; const Action: string;
    Params: TStrings) of object;

  /// <summary>Heading of the current document (for outlines).</summary>
  TCWSHelpHeadingInfo = record
    Level: Integer;
    Text: string;
    AnchorId: string;
  end;

  TCWSHelpViewer = class(TControl)
  private
    FMarkdown: string;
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
    FTimer: TTimer;
    FZoom: Integer;
    FWrapCodeBlocks: Boolean;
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
    FOnResolveImage: TCWSHelpFmxResolveImageEvent;
    FOnDocumentChanged: TNotifyEvent;
    FOnStyleSheetChanged: TNotifyEvent;
    FPendingAnchor: string;
    FPendingFind: string;
    FPendingFindOptions: TCWSHelpFindOptions;
    procedure ApplyPending;
    procedure SetHighlightCode(const AValue: Boolean);
    function GetHighlightCode: Boolean;
    procedure ResetViewState;
    procedure SetMarkdown(const AValue: string);
    procedure SetStyleSheet(const AValue: TCWSHelpStyleSheet);
    procedure SetZoom(const AValue: Integer);
    procedure SetWrapCodeBlocks(const AValue: Boolean);
    function GetBaseDirectory: string;
    procedure SetBaseDirectory(const AValue: string);
    function GetSelectedText: string;
    function GetMatchCount: Integer;
    function GetZoomFactor: Single;
    function GetContentHeightPx: Single;
    function GetContentWidthPx: Single;
    procedure StyleSheetChanged(Sender: TObject);
    procedure ProviderResolve(Sender: TObject; const ASource: string; ABitmap: TBitmap;
      var AHandled: Boolean);
    procedure BarChange(Sender: TObject);
    procedure TimerTick(Sender: TObject);
    procedure RebuildDocument;
    procedure UpdateLayout;
    procedure UpdateBars;
    procedure SetScroll(AX, AY: Single; AImmediate: Boolean);
    function ClampX(AValue: Single): Single;
    function ClampY(AValue: Single): Single;
    function ViewToDoc(const APoint: TPointF): TPointF;
    procedure EnsureRangeVisible(const ARange: TCWSHelpTextRange);
    procedure ActivateLink(const ATarget: TCWSHelpLinkTarget);
    procedure UpdateHover(const APoint: TPointF);
    procedure StartTimer;
    procedure ClearMatches;
    procedure SelectMatch(AIndex: Integer);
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
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure LoadFromFile(const AFileName: string);
    procedure LoadFromStream(AStream: TStream);
    /// <summary>Shows a document that is NOT owned by the viewer (e.g. one
    /// cached by AProject; it must outlive the display - call UnloadDocument
    /// or load something else before freeing it). Images are resolved through
    /// AProject.OpenResource(ATopic, Source) after OnResolveImage.</summary>
    procedure LoadDocument(ADocument: TCWSHelpDocument; AProject: TCWSHelpProject = nil;
      ATopic: TCWSHelpTopic = nil);
    /// <summary>Drops the current document (owned or not) and shows nothing.</summary>
    procedure UnloadDocument;
    /// <summary>Scrolls to the heading with the given id; False when unknown.</summary>
    function ScrollToAnchor(const AAnchor: string): Boolean;
    procedure ScrollToTop;
    procedure ScrollBy(ADX, ADY: Single);
    /// <summary>Sets the scroll position (screen pixels) immediately.</summary>
    procedure ScrollTo(AX, AY: Single);
    /// <summary>Searches the document, highlights all matches, selects the first
    /// one at or after the current view and returns the match count.</summary>
    function FindText(const AText: string; AOptions: TCWSHelpFindOptions = []): Integer;
    function FindNext: Boolean;
    function FindPrevious: Boolean;
    procedure ClearSearch;
    procedure SelectAll;
    procedure ClearSelection;
    procedure CopyToClipboard;
    /// <summary>Headings of the current document in order.</summary>
    function GetHeadings: TArray<TCWSHelpHeadingInfo>;
    /// <summary>Forces a full re-layout (e.g. after changing fonts externally).</summary>
    procedure InvalidateLayout;
    property SelectedText: string read GetSelectedText;
    property MatchCount: Integer read GetMatchCount;
    property CurrentMatch: Integer read FCurrentMatch;
    property Document: TCWSHelpDocument read FDocument;
    /// <summary>Project / topic of LoadDocument (nil in Markdown mode).</summary>
    property Project: TCWSHelpProject read FProject;
    property Topic: TCWSHelpTopic read FTopic;
    property ScrollX: Single read FScrollX;
    property ScrollY: Single read FScrollY;
    property ContentHeightPx: Single read GetContentHeightPx;
    property ContentWidthPx: Single read GetContentWidthPx;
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
    property Markdown: string read FMarkdown write SetMarkdown;
    property StyleSheet: TCWSHelpStyleSheet read FStyleSheet write SetStyleSheet;
    property BaseDirectory: string read GetBaseDirectory write SetBaseDirectory;
    property WrapCodeBlocks: Boolean read FWrapCodeBlocks write SetWrapCodeBlocks default False;
    /// <summary>Syntax colouring of fenced code blocks with a known language.</summary>
    property HighlightCode: Boolean read GetHighlightCode write SetHighlightCode default True;
    /// <summary>Zoom in percent (25..400).</summary>
    property Zoom: Integer read FZoom write SetZoom default 100;
    property OnLinkClick: TCWSHelpLinkClickEvent read FOnLinkClick write FOnLinkClick;
    property OnTopicLink: TCWSHelpTopicLinkEvent read FOnTopicLink write FOnTopicLink;
    property OnAppLink: TCWSHelpAppLinkEvent read FOnAppLink write FOnAppLink;
    property OnResolveImage: TCWSHelpFmxResolveImageEvent read FOnResolveImage write FOnResolveImage;
    property OnDocumentChanged: TNotifyEvent read FOnDocumentChanged write FOnDocumentChanged;
    /// <summary>Fires after the style sheet changed (the container re-themes its chrome).</summary>
    property OnStyleSheetChanged: TNotifyEvent read FOnStyleSheetChanged write FOnStyleSheetChanged;
  end;

implementation

uses
  System.Math, System.Math.Vectors, System.IOUtils, System.NetEncoding, System.Generics.Collections,
  FMX.Platform,
  CWS.Help.Core.Parser, CWS.Help.Fmx.Platform;

const
  BarSize = 14;
  LineStep = 40;
  WheelStep = 48;
  DragThreshold = 4;
  MinZoom = 25;
  MaxZoom = 400;
  ZoomStep = 10;

{ TCWSHelpViewer }

constructor TCWSHelpViewer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FZoom := 100;
  FPressedLink := -1;
  FCurrentMatch := -1;
  FNeedBuild := True;
  FStyleSheet := TCWSHelpStyleSheet.Create;
  FStyleSheet.OnChange := StyleSheetChanged;
  FCanvasAdapter := TCWSHelpFmxCanvas.Create;
  FCanvasIntf := FCanvasAdapter;
  FProvider := TCWSHelpFmxImageProvider.Create(Self);
  FProvider.OnResolve := ProviderResolve;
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
  FVBar.SmallChange := LineStep;
  FVBar.OnChange := BarChange;
  FVBar.Parent := Self;
  FHBar := TScrollBar.Create(Self);
  FHBar.Stored := False;
  FHBar.Locked := True;
  FHBar.Orientation := TOrientation.Horizontal;
  FHBar.Visible := False;
  FHBar.SmallChange := LineStep;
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
  inherited;
end;

procedure TCWSHelpViewer.Loaded;
begin
  inherited;
  FNeedBuild := True;
  if FOwnsDocument then
    RebuildDocument
  else
    InvalidateLayout;
end;

{ ---- properties ---- }

function TCWSHelpViewer.GetBaseDirectory: string;
begin
  Result := FProvider.BaseDirectory;
end;

procedure TCWSHelpViewer.SetBaseDirectory(const AValue: string);
begin
  if AValue <> FProvider.BaseDirectory then
  begin
    FProvider.BaseDirectory := AValue;
    FProvider.ClearCache;
    FLayout.ClearImageCache;
    InvalidateLayout;
  end;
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

procedure TCWSHelpViewer.SetMarkdown(const AValue: string);
begin
  if (AValue = FMarkdown) and FOwnsDocument and (FDocument <> nil) then
    Exit;
  FMarkdown := AValue;
  if not (csLoading in ComponentState) then
    RebuildDocument;
end;

procedure TCWSHelpViewer.SetStyleSheet(const AValue: TCWSHelpStyleSheet);
begin
  FStyleSheet.Assign(AValue);
end;

procedure TCWSHelpViewer.SetZoom(const AValue: Integer);
begin
  if EnsureRange(AValue, MinZoom, MaxZoom) <> FZoom then
  begin
    FZoom := EnsureRange(AValue, MinZoom, MaxZoom);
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

function TCWSHelpViewer.GetContentHeightPx: Single;
begin
  Result := FLayout.ContentHeight * GetZoomFactor;
end;

function TCWSHelpViewer.GetContentWidthPx: Single;
begin
  Result := FLayout.ContentWidth * GetZoomFactor;
end;

function TCWSHelpViewer.GetSelectedText: string;
begin
  Result := FLayout.SelectedText;
end;

procedure TCWSHelpViewer.StyleSheetChanged(Sender: TObject);
begin
  InvalidateLayout;
  if Assigned(FOnStyleSheetChanged) then
    FOnStyleSheetChanged(Self);
end;

procedure TCWSHelpViewer.ProviderResolve(Sender: TObject; const ASource: string;
  ABitmap: TBitmap; var AHandled: Boolean);
var
  LStream: TStream;
begin
  if Assigned(FOnResolveImage) then
    FOnResolveImage(Self, ASource, ABitmap, AHandled);
  if (not AHandled) and (FProject <> nil) and (FTopic <> nil) then
  begin
    LStream := FProject.OpenResource(FTopic, ASource);
    if LStream <> nil then
      try
        try
          ABitmap.LoadFromStream(LStream);
          AHandled := not ABitmap.IsEmpty;
        except
          AHandled := False;
        end;
      finally
        LStream.Free;
      end;
  end;
end;

{ ---- loading ---- }

procedure TCWSHelpViewer.LoadFromFile(const AFileName: string);
begin
  Markdown := TFile.ReadAllText(AFileName, TEncoding.UTF8);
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
  FNeedBuild := True;
  FScrollX := 0;
  FScrollY := 0;
  FTargetX := 0;
  FTargetY := 0;
  FDragging := False;
  FPressedLink := -1;
  FLayout.ClearImageCache;
  FProvider.ClearCache;
  UpdateLayout;
  Repaint;
  if Assigned(FOnDocumentChanged) then
    FOnDocumentChanged(Self);
end;

procedure TCWSHelpViewer.RebuildDocument;
begin
  ClearMatches;
  FLayout.Clear;
  if FOwnsDocument then
    FDocument.Free;
  FDocument := nil;
  FProject := nil;
  FTopic := nil;
  FOwnsDocument := True;
  FDocument := TCWSHelpMarkdownParser.ParseText(FMarkdown);
  ResetViewState;
end;

procedure TCWSHelpViewer.LoadDocument(ADocument: TCWSHelpDocument; AProject: TCWSHelpProject;
  ATopic: TCWSHelpTopic);
begin
  ClearMatches;
  FLayout.Clear;
  if FOwnsDocument then
    FDocument.Free;
  FDocument := ADocument;
  FOwnsDocument := False;
  FProject := AProject;
  FTopic := ATopic;
  FMarkdown := '';
  ResetViewState;
end;

procedure TCWSHelpViewer.UnloadDocument;
begin
  ClearMatches;
  FLayout.Clear;
  if FOwnsDocument then
    FDocument.Free;
  FDocument := nil;
  FOwnsDocument := True;
  FProject := nil;
  FTopic := nil;
  FMarkdown := '';
  FLayout.ClearImageCache;
  FProvider.ClearCache;
  FVBar.Visible := False;
  FHBar.Visible := False;
  FScrollX := 0;
  FScrollY := 0;
  FTargetX := 0;
  FTargetY := 0;
  Repaint;
  if Assigned(FOnDocumentChanged) then
    FOnDocumentChanged(Self);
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
    if FDocument <> nil then
      FDocument.Walk(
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
  LViewW, LViewH: Single;
  LRect: TRectF;
begin
  if FInLayout or (FDocument = nil) or (csLoading in ComponentState) or
     (Width < 1) or (Height < 1) then
    Exit;
  FInLayout := True;
  try
    LZoom := GetZoomFactor;
    LHadAnchor := FLayout.IsBuilt and (FScrollY > 0);
    LAnchorPos := 0;
    if LHadAnchor then
      LAnchorPos := FLayout.TextPosAtPoint(PointF(FScrollX / LZoom, FScrollY / LZoom));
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
    begin
      LRect := FLayout.CaretRect(LAnchorPos);
      FScrollY := LRect.Top * LZoom;
    end;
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

procedure TCWSHelpViewer.ApplyPending;
var
  LAnchor, LFind: string;
begin
  if not FLayout.IsBuilt then
    Exit;
  LAnchor := FPendingAnchor;
  LFind := FPendingFind;
  FPendingAnchor := '';
  FPendingFind := '';
  if LFind <> '' then
    FindText(LFind, FPendingFindOptions);
  if LAnchor <> '' then
    ScrollToAnchor(LAnchor);
end;

procedure TCWSHelpViewer.UpdateBars;
begin
  FSyncingBars := True;
  try
    FVBar.SetBounds(Width - BarSize, 0, BarSize, FViewH);
    FHBar.SetBounds(0, Height - BarSize, FViewW, BarSize);
    FVBar.Min := 0;
    FVBar.Max := Max(GetContentHeightPx, FViewH);
    FVBar.ViewportSize := FViewH;
    FVBar.Value := FScrollY;
    FHBar.Min := 0;
    FHBar.Max := Max(GetContentWidthPx, FViewW);
    FHBar.ViewportSize := FViewW;
    FHBar.Value := FScrollX;
  finally
    FSyncingBars := False;
  end;
end;

procedure TCWSHelpViewer.BarChange(Sender: TObject);
begin
  if FSyncingBars then
    Exit;
  SetScroll(FHBar.Value, FVBar.Value, True);
end;

function TCWSHelpViewer.ClampX(AValue: Single): Single;
begin
  Result := EnsureRange(AValue, 0, Max(0, GetContentWidthPx - FViewW));
end;

function TCWSHelpViewer.ClampY(AValue: Single): Single;
begin
  Result := EnsureRange(AValue, 0, Max(0, GetContentHeightPx - FViewH));
end;

procedure TCWSHelpViewer.SetScroll(AX, AY: Single; AImmediate: Boolean);
begin
  FTargetX := ClampX(AX);
  FTargetY := ClampY(AY);
  if AImmediate then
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
  SetScroll(FTargetX + ADX, FTargetY + ADY, False);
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
  Result := FLayout.IsBuilt and FLayout.GetAnchorY(AAnchor, LY);
  if Result then
    SetScroll(FTargetX, LY * GetZoomFactor, True);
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
  LDX, LDY: Single;
  LPoint: TPointF;
begin
  LBusy := False;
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
      FTargetX := ClampX(FScrollX + LDX / 3);
      FTargetY := ClampY(FScrollY + LDY / 3);
      FScrollX := FTargetX;
      FScrollY := FTargetY;
      LPoint := ViewToDoc(PointF(FMouseX, FMouseY));
      FLayout.ExtendSelection(FLayout.TextPosAtPoint(LPoint));
      UpdateBars;
      Repaint;
      LBusy := True;
    end;
  end;
  if (Abs(FTargetY - FScrollY) > 0.5) or (Abs(FTargetX - FScrollX) > 0.5) then
  begin
    FScrollY := FScrollY + (FTargetY - FScrollY) * 0.35;
    FScrollX := FScrollX + (FTargetX - FScrollX) * 0.35;
    if Abs(FTargetY - FScrollY) <= 0.5 then
      FScrollY := FTargetY;
    if Abs(FTargetX - FScrollX) <= 0.5 then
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
  Result := PointF((APoint.X + Round(FScrollX)) / LZoom, (APoint.Y + Round(FScrollY)) / LZoom);
end;

procedure TCWSHelpViewer.EnsureRangeVisible(const ARange: TCWSHelpTextRange);
var
  LRect: TRectF;
  LZoom, LY, LX: Single;
begin
  LZoom := GetZoomFactor;
  LRect := FLayout.CaretRect(ARange.StartPos);
  LY := FScrollY;
  LX := FScrollX;
  if (LRect.Top * LZoom < FScrollY + 20) or (LRect.Bottom * LZoom > FScrollY + FViewH - 20) then
    LY := LRect.Top * LZoom - FViewH / 3;
  if (LRect.Left * LZoom < FScrollX) or (LRect.Right * LZoom > FScrollX + FViewW) then
    LX := LRect.Left * LZoom - FViewW / 3;
  SetScroll(LX, LY, True);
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
  LSX := Round(FScrollX);
  LSY := Round(FScrollY);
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
  LPart, LPath: string;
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
          for LPart in ATarget.Params.TrimLeft(['?']).Split(['&']) do
            if LPart <> '' then
              LParams.Add(TNetEncoding.URL.Decode(LPart));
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
  if not FLayout.IsBuilt then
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
    Zoom := FZoom + Sign(WheelDelta) * ZoomStep;
    Exit;
  end;
  LDelta := -WheelDelta / 120 * WheelStep;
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
begin
  LHandled := True;
  LCtrl := (ssCtrl in Shift) or (ssCommand in Shift);
  LUp := UpCase(KeyChar);
  if LCtrl and ((Key = vkA) or (LUp = 'A')) then
    SelectAll
  else if LCtrl and ((Key = vkC) or (LUp = 'C')) then
    CopyToClipboard
  else if LCtrl and ((Key = vkAdd) or (KeyChar = '+') or (KeyChar = '=')) then
    Zoom := FZoom + ZoomStep
  else if LCtrl and ((Key = vkSubtract) or (KeyChar = '-')) then
    Zoom := FZoom - ZoomStep
  else if LCtrl and ((Key = vkNumpad0) or (KeyChar = '0')) then
    Zoom := 100
  else
    case Key of
      vkUp: ScrollBy(0, -LineStep);
      vkDown: ScrollBy(0, LineStep);
      vkLeft: ScrollBy(-LineStep, 0);
      vkRight: ScrollBy(LineStep, 0);
      vkPrior: ScrollBy(0, -(FViewH - LineStep));
      vkNext: ScrollBy(0, FViewH - LineStep);
      vkHome: SetScroll(0, 0, False);
      vkEnd: SetScroll(FTargetX, GetContentHeightPx, False);
    else
      LHandled := False;
    end;
  if LHandled then
  begin
    Key := 0;
    KeyChar := #0;
  end
  else
    inherited;
end;

{ ---- selection and clipboard ---- }

procedure TCWSHelpViewer.SelectAll;
begin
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

{ ---- search ---- }

procedure TCWSHelpViewer.ClearMatches;
begin
  FMatches := nil;
  FCurrentMatch := -1;
  FLayout.Highlights := nil;
end;

procedure TCWSHelpViewer.ClearSearch;
begin
  ClearMatches;
  Repaint;
end;

procedure TCWSHelpViewer.SelectMatch(AIndex: Integer);
begin
  FCurrentMatch := AIndex;
  FLayout.SetSelection(FMatches[AIndex].StartPos, FMatches[AIndex].EndPos);
  EnsureRangeVisible(FMatches[AIndex]);
  Repaint;
end;

function TCWSHelpViewer.FindText(const AText: string; AOptions: TCWSHelpFindOptions): Integer;
var
  I: Integer;
  LTop: Single;
begin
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
  begin
    LTop := FScrollY / GetZoomFactor;
    I := 0;
    while (I < Result - 1) and (FLayout.CaretRect(FMatches[I].StartPos).Top < LTop) do
      Inc(I);
    SelectMatch(I);
  end
  else
    Repaint;
end;

function TCWSHelpViewer.FindNext: Boolean;
begin
  Result := Length(FMatches) > 0;
  if Result then
    SelectMatch((FCurrentMatch + 1) mod Length(FMatches));
end;

function TCWSHelpViewer.FindPrevious: Boolean;
begin
  Result := Length(FMatches) > 0;
  if Result then
    SelectMatch((FCurrentMatch - 1 + Length(FMatches)) mod Length(FMatches));
end;

end.
