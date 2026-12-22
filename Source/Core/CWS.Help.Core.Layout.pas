unit CWS.Help.Core.Layout;

{ Layout engine: turns a TCWSHelpDocument + TCWSHelpStyleSheet into a
  display list (see CWS.Help.Core.Layout.Types) for a given width, paints
  it through ICWSHelpCanvas and offers hit-testing, anchors, selection and
  text search. RTL only.

  Usage (adapters):
    Layout.Build(Document, StyleSheet, Canvas, ClientWidth);
    Layout.Paint(Canvas, VisibleDocRect, PointF(-ScrollX, -ScrollY));
    Hit := Layout.HitTest(DocPoint);
  All coordinates are document coordinates in logical pixels unless noted. }

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Generics.Collections,
  CWS.Help.Core.Types, CWS.Help.Core.Document, CWS.Help.Core.Style,
  CWS.Help.Core.Canvas, CWS.Help.Core.Layout.Types;

type
  TCWSHelpHitKind = (hhkNone, hhkText, hhkLink, hhkImage);

  TCWSHelpHitInfo = record
    Kind: TCWSHelpHitKind;
    /// <summary>Nearest text position (always valid, also for hhkNone).</summary>
    TextPos: Integer;
    RunIndex: Integer;
    LinkIndex: Integer;
    Link: TCWSHelpLinkTarget;
    LinkTitle: string;
    ImageSource: string;
  end;

  TCWSHelpFindOption = (hfoMatchCase, hfoWholeWord);
  TCWSHelpFindOptions = set of TCWSHelpFindOption;

  TCWSHelpLayout = class
  private
    FData: TCWSHelpLayoutData;
    FMeasurer: TCWSHelpTextMeasurer;
    FDocument: TCWSHelpDocument;
    FStyleSheet: TCWSHelpStyleSheet;
    FAvailableWidth: Single;
    FContentWidth: Single;
    FContentHeight: Single;
    FPlainText: string;
    FLowerText: string;
    FSelAnchor: Integer;
    FSelCaret: Integer;
    FHighlights: TArray<TCWSHelpTextRange>;
    FHoverLinkIndex: Integer;
    FImageProvider: ICWSHelpImageProvider;
    FImageCache: TDictionary<string, ICWSHelpImage>;
    FWrapCodeBlocks: Boolean;
    FHighlightCode: Boolean;
    FCalloutCaptions: array[TCWSHelpCalloutKind] of string;
    function GetCalloutCaption(AKind: TCWSHelpCalloutKind): string;
    procedure SetCalloutCaption(AKind: TCWSHelpCalloutKind; const AValue: string);
    function GetSelection: TCWSHelpTextRange;
    procedure SetImageProvider(const AValue: ICWSHelpImageProvider);
    function FindFirstBand(AY: Single): Integer;
    function FindRunAtTextPos(APos: Integer): Integer;
    function RunLineRect(const ARun: TCWSHelpRun): TRectF;
    function PrefixWidth(const ARun: TCWSHelpRun; ACount: Integer): Single;
    function CharIndexAtX(const ARun: TCWSHelpRun; AX: Single): Integer;
    function RunRangeRect(const ARun: TCWSHelpRun; AStart, AEnd: Integer): TRectF;
    procedure PaintRangeBackground(const ACanvas: ICWSHelpCanvas; const ARun: TCWSHelpRun;
      const ARange: TCWSHelpTextRange; AColor: TAlphaColor; const AOffset: TPointF);
    function ClampPos(APos: Integer): Integer;
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>Lays out ADocument for AWidth (logical px). The document,
    /// style sheet and canvas are referenced, not owned; they must stay
    /// alive while the layout is used (call Clear before freeing them).</summary>
    procedure Build(ADocument: TCWSHelpDocument; AStyleSheet: TCWSHelpStyleSheet;
      const ACanvas: ICWSHelpCanvas; AWidth: Single);
    /// <summary>Re-runs Build with the last document/style/canvas (e.g. on
    /// resize or style change). Measurements stay cached.</summary>
    procedure Relayout(AWidth: Single);
    procedure Clear;
    function IsBuilt: Boolean;
    /// <summary>Paints the part of the document inside AClipRect (document
    /// coordinates). Canvas coordinates = document coordinates + AOffset.
    /// The page background is not filled (adapters use Body.BackColor).</summary>
    procedure Paint(const ACanvas: ICWSHelpCanvas; const AClipRect: TRectF; const AOffset: TPointF);
    function HitTest(const APoint: TPointF): TCWSHelpHitInfo;
    /// <summary>Nearest text position for a document point.</summary>
    function TextPosAtPoint(const APoint: TPointF): Integer;
    /// <summary>Caret-like rectangle (1px wide) of a text position.</summary>
    function CaretRect(APos: Integer): TRectF;
    /// <summary>Rectangles covering a text range (one per run fragment).</summary>
    function RangeRects(const ARange: TCWSHelpTextRange): TArray<TRectF>;
    /// <summary>Y of the heading with id AAnchor ('#' prefix allowed).</summary>
    function GetAnchorY(const AAnchor: string; out AY: Single): Boolean;
    procedure SetSelection(AAnchorPos, ACaretPos: Integer);
    procedure ExtendSelection(ACaretPos: Integer);
    procedure SelectAll;
    procedure SelectWordAt(APos: Integer);
    procedure ClearSelection;
    function HasSelection: Boolean;
    function SelectedText: string;
    function TextOfRange(const ARange: TCWSHelpTextRange): string;
    /// <summary>All occurrences of AText in PlainText (sorted).</summary>
    function FindText(const AText: string; AOptions: TCWSHelpFindOptions = []): TArray<TCWSHelpTextRange>;
    procedure ClearImageCache;
    function GetImage(const ASource: string): ICWSHelpImage;
    property Document: TCWSHelpDocument read FDocument;
    property StyleSheet: TCWSHelpStyleSheet read FStyleSheet;
    property AvailableWidth: Single read FAvailableWidth;
    /// <summary>Width needed to show everything (>= AvailableWidth).</summary>
    property ContentWidth: Single read FContentWidth;
    property ContentHeight: Single read FContentHeight;
    /// <summary>Text of the document as laid out (selection/search space).</summary>
    property PlainText: string read FPlainText;
    property Selection: TCWSHelpTextRange read GetSelection;
    property SelAnchor: Integer read FSelAnchor;
    property SelCaret: Integer read FSelCaret;
    /// <summary>Ranges painted with the SearchHighlight style (sorted).</summary>
    property Highlights: TArray<TCWSHelpTextRange> read FHighlights write FHighlights;
    /// <summary>Link painted with the LinkHover style; -1 = none.</summary>
    property HoverLinkIndex: Integer read FHoverLinkIndex write FHoverLinkIndex;
    property ImageProvider: ICWSHelpImageProvider read FImageProvider write SetImageProvider;
    property WrapCodeBlocks: Boolean read FWrapCodeBlocks write FWrapCodeBlocks;
    /// <summary>Colours fenced code blocks whose language is registered in
    /// TCWSHelpHighlighters (token styles CodeKeyword ... CodeType of the
    /// style sheet). Default True. Takes effect on the next Build/Relayout.</summary>
    property HighlightCode: Boolean read FHighlightCode write FHighlightCode;
    property CalloutCaption[AKind: TCWSHelpCalloutKind]: string read GetCalloutCaption write SetCalloutCaption;
    /// <summary>Read access to runs, lines, decorations, bands and links.</summary>
    property DisplayList: TCWSHelpLayoutData read FData;
  end;

implementation

uses
  System.Math, System.Character,
  CWS.Help.Core.InlineLayout, CWS.Help.Core.Highlight;

type
  TBlockContext = record
    Font: TCWSHelpFont;
    LineHeight: Single;
    Tight: Boolean;
    ListDepth: Integer;
  end;

  TBox = record
    Style: TCWSHelpElementStyle;
    Left: Single;
    Top: Single;
    Right: Single;
    BackIndex: Integer;
    FrameIndex: Integer;
    SideIndex: array[TCWSHelpBorderSide] of Integer;
    ContentLeft: Single;
    ContentTop: Single;
    ContentWidth: Single;
  end;

  TBlockLayouter = class
  private
    FOwner: TCWSHelpLayout;
    FData: TCWSHelpLayoutData;
    FMeasurer: TCWSHelpTextMeasurer;
    FSheet: TCWSHelpStyleSheet;
    FInline: TCWSHelpInlineLayouter;
    FRegisterLinks: Boolean;
    function BeginBox(AStyle: TCWSHelpElementStyle; AX, AY, AWidth: Single): TBox;
    function EndBox(const ABox: TBox; AContentBottom: Single; ARight: Single = -1): Single;
    function BlockMargins(ANode: TCWSHelpNode; const AContext: TBlockContext): TRectF;
    procedure FlattenInlines(ANode: TCWSHelpNode; const AFont: TCWSHelpFont; ALinkIndex: Integer);
    procedure AddInlineImage(AImage: TCWSHelpImage; const AFont: TCWSHelpFont; ALinkIndex: Integer);
    procedure LayoutBlocks(AParent: TCWSHelpNode; AX, AWidth: Single; var AY: Single;
      const AContext: TBlockContext; ARecordBands: Boolean);
    procedure LayoutBlock(ANode: TCWSHelpNode; AX, AWidth: Single; var AY: Single;
      const AContext: TBlockContext);
    procedure LayoutParagraph(ANode: TCWSHelpNode; AX, AWidth: Single; var AY: Single;
      const AContext: TBlockContext);
    procedure LayoutHeading(ANode: TCWSHelpHeading; AX, AWidth: Single; var AY: Single;
      const AContext: TBlockContext);
    procedure LayoutQuote(ANode: TCWSHelpNode; AStyle: TCWSHelpElementStyle; const ATitle: string;
      AX, AWidth: Single; var AY: Single; const AContext: TBlockContext);
    procedure LayoutList(ANode: TCWSHelpList; AX, AWidth: Single; var AY: Single;
      const AContext: TBlockContext);
    procedure LayoutCodeBlock(ANode: TCWSHelpCodeBlock; AX, AWidth: Single; var AY: Single;
      const AContext: TBlockContext);
    procedure LayoutThematicBreak(AX, AWidth: Single; var AY: Single);
    procedure LayoutTable(ANode: TCWSHelpTable; AX, AWidth: Single; var AY: Single;
      const AContext: TBlockContext);
  public
    constructor Create(AOwner: TCWSHelpLayout; AData: TCWSHelpLayoutData;
      AMeasurer: TCWSHelpTextMeasurer; ASheet: TCWSHelpStyleSheet);
    destructor Destroy; override;
    function LayoutDocument(ADocument: TCWSHelpDocument; AWidth: Single): Single;
  end;

const
  DefaultCalloutCaptions: array[TCWSHelpCalloutKind] of string = (
    'Note', 'Tip', 'Important', 'Warning', 'Caution');
  BulletChars: array[0..2] of string = (#$2022, #$25E6, #$25AA);
  DefaultLineHeight = 1.2;

function ShiftRect(const ARect: TRectF; const AOffset: TPointF): TRectF; inline;
begin
  Result := TRectF.Create(ARect.Left + AOffset.X, ARect.Top + AOffset.Y,
    ARect.Right + AOffset.X, ARect.Bottom + AOffset.Y);
end;

function RectsIntersect(const A, B: TRectF): Boolean; inline;
begin
  Result := (A.Left <= B.Right) and (B.Left <= A.Right) and (A.Top <= B.Bottom) and (B.Top <= A.Bottom);
end;

{ TBlockLayouter }

constructor TBlockLayouter.Create(AOwner: TCWSHelpLayout; AData: TCWSHelpLayoutData;
  AMeasurer: TCWSHelpTextMeasurer; ASheet: TCWSHelpStyleSheet);
begin
  inherited Create;
  FOwner := AOwner;
  FData := AData;
  FMeasurer := AMeasurer;
  FSheet := ASheet;
  FInline := TCWSHelpInlineLayouter.Create(AData, AMeasurer);
  FRegisterLinks := True;
end;

destructor TBlockLayouter.Destroy;
begin
  FInline.Free;
  inherited;
end;

function TBlockLayouter.BeginBox(AStyle: TCWSHelpElementStyle; AX, AY, AWidth: Single): TBox;
var
  LInsets: TRectF;
  LSide: TCWSHelpBorderSide;
begin
  Result.Style := AStyle;
  Result.Left := AX;
  Result.Top := AY;
  Result.Right := AX + AWidth;
  Result.BackIndex := -1;
  Result.FrameIndex := -1;
  for LSide := Low(TCWSHelpBorderSide) to High(TCWSHelpBorderSide) do
    Result.SideIndex[LSide] := -1;
  if not CWSHelpIsNullColor(AStyle.BackColor) then
    Result.BackIndex := FData.AddDecoration(TCWSHelpDecoration.Fill(TRectF.Empty, AStyle.BackColor,
      AStyle.CornerRadius));
  if AStyle.HasBorder then
  begin
    if AStyle.BorderSides = CWSHelpAllBorderSides then
      Result.FrameIndex := FData.AddDecoration(TCWSHelpDecoration.Frame(TRectF.Empty,
        AStyle.BorderColor, AStyle.BorderWidth, AStyle.CornerRadius))
    else
      for LSide := Low(TCWSHelpBorderSide) to High(TCWSHelpBorderSide) do
        if LSide in AStyle.BorderSides then
          Result.SideIndex[LSide] := FData.AddDecoration(TCWSHelpDecoration.Fill(TRectF.Empty,
            AStyle.BorderColor));
  end;
  LInsets := AStyle.BorderInsets;
  Result.ContentLeft := AX + LInsets.Left + AStyle.Padding.Left;
  Result.ContentTop := AY + LInsets.Top + AStyle.Padding.Top;
  Result.ContentWidth := Max(1, AWidth - LInsets.Left - LInsets.Right - AStyle.Padding.Left -
    AStyle.Padding.Right);
end;

function TBlockLayouter.EndBox(const ABox: TBox; AContentBottom, ARight: Single): Single;
var
  LInsets, LOuter: TRectF;
  LWidth: Single;
begin
  LInsets := ABox.Style.BorderInsets;
  Result := AContentBottom + ABox.Style.Padding.Bottom + LInsets.Bottom;
  if ARight < 0 then
    ARight := ABox.Right;
  LOuter := TRectF.Create(ABox.Left, ABox.Top, ARight, Result);
  FData.UpdateMaxRight(ARight);
  if ABox.BackIndex >= 0 then
    FData.SetDecorationRect(ABox.BackIndex, LOuter);
  LWidth := ABox.Style.BorderWidth;
  if ABox.FrameIndex >= 0 then
    FData.SetDecorationRect(ABox.FrameIndex, TRectF.Create(LOuter.Left + LWidth / 2,
      LOuter.Top + LWidth / 2, LOuter.Right - LWidth / 2, LOuter.Bottom - LWidth / 2));
  if ABox.SideIndex[hbsLeft] >= 0 then
    FData.SetDecorationRect(ABox.SideIndex[hbsLeft],
      TRectF.Create(LOuter.Left, LOuter.Top, LOuter.Left + LWidth, LOuter.Bottom));
  if ABox.SideIndex[hbsTop] >= 0 then
    FData.SetDecorationRect(ABox.SideIndex[hbsTop],
      TRectF.Create(LOuter.Left, LOuter.Top, LOuter.Right, LOuter.Top + LWidth));
  if ABox.SideIndex[hbsRight] >= 0 then
    FData.SetDecorationRect(ABox.SideIndex[hbsRight],
      TRectF.Create(LOuter.Right - LWidth, LOuter.Top, LOuter.Right, LOuter.Bottom));
  if ABox.SideIndex[hbsBottom] >= 0 then
    FData.SetDecorationRect(ABox.SideIndex[hbsBottom],
      TRectF.Create(LOuter.Left, LOuter.Bottom - LWidth, LOuter.Right, LOuter.Bottom));
end;

function TBlockLayouter.BlockMargins(ANode: TCWSHelpNode; const AContext: TBlockContext): TRectF;
var
  LStyle: TCWSHelpElementStyle;
begin
  case ANode.Kind of
    hnkParagraph:
      if AContext.Tight then
        Exit(TRectF.Empty)
      else
        LStyle := FSheet.Paragraph;
    hnkList:
      begin
        if AContext.Tight then
          Exit(TRectF.Empty);
        Exit(TRectF.Create(0, FSheet.Paragraph.Margin.Top, 0, FSheet.Paragraph.Margin.Bottom));
      end;
    hnkHeading: LStyle := FSheet.HeadingStyle(TCWSHelpHeading(ANode).Level);
    hnkBlockQuote: LStyle := FSheet.BlockQuote;
    hnkCallout: LStyle := FSheet.CalloutStyle(TCWSHelpCallout(ANode).CalloutKind);
    hnkCodeBlock: LStyle := FSheet.CodeBlock;
    hnkTable: LStyle := FSheet.Table;
    hnkThematicBreak: LStyle := FSheet.ThematicBreak;
  else
    Exit(TRectF.Empty);
  end;
  Result := LStyle.Margin.AsRect;
end;

function TBlockLayouter.LayoutDocument(ADocument: TCWSHelpDocument; AWidth: Single): Single;
var
  LContext: TBlockContext;
  LPadding: TCWSHelpSpacing;
  LY: Single;
begin
  LContext.Font := FSheet.BodyFont;
  LContext.LineHeight := FSheet.Body.ResolveLineHeight(DefaultLineHeight);
  LContext.Tight := False;
  LContext.ListDepth := 0;
  LPadding := FSheet.Body.Padding;
  LY := LPadding.Top;
  LayoutBlocks(ADocument, LPadding.Left, Max(1, AWidth - LPadding.Left - LPadding.Right), LY,
    LContext, True);
  Result := LY + LPadding.Bottom;
end;

procedure TBlockLayouter.LayoutBlocks(AParent: TCWSHelpNode; AX, AWidth: Single; var AY: Single;
  const AContext: TBlockContext; ARecordBands: Boolean);
var
  LIndex: Integer;
  LChild: TCWSHelpNode;
  LMargins: TRectF;
  LPreviousBottom: Single;
  LBand: TCWSHelpBand;
begin
  LPreviousBottom := 0;
  for LIndex := 0 to AParent.ChildCount - 1 do
  begin
    LChild := AParent.Children[LIndex];
    LMargins := BlockMargins(LChild, AContext);
    if LIndex > 0 then
      AY := AY + Max(LPreviousBottom, LMargins.Top);
    if ARecordBands then
    begin
      LBand.Top := AY;
      LBand.FirstRun := FData.RunCount;
      LBand.FirstLine := FData.LineCount;
      LBand.FirstDecoration := FData.DecorationCount;
    end;
    LayoutBlock(LChild, AX + LMargins.Left, Max(1, AWidth - LMargins.Left - LMargins.Right), AY, AContext);
    if ARecordBands then
    begin
      LBand.Bottom := AY;
      LBand.RunCount := FData.RunCount - LBand.FirstRun;
      LBand.LineCount := FData.LineCount - LBand.FirstLine;
      LBand.DecorationCount := FData.DecorationCount - LBand.FirstDecoration;
      FData.AddBand(LBand);
    end;
    LPreviousBottom := LMargins.Bottom;
  end;
end;

procedure TBlockLayouter.LayoutBlock(ANode: TCWSHelpNode; AX, AWidth: Single; var AY: Single;
  const AContext: TBlockContext);
var
  LCallout: TCWSHelpCallout;
  LTitle: string;
begin
  case ANode.Kind of
    hnkParagraph:
      LayoutParagraph(ANode, AX, AWidth, AY, AContext);
    hnkHeading:
      LayoutHeading(TCWSHelpHeading(ANode), AX, AWidth, AY, AContext);
    hnkBlockQuote:
      LayoutQuote(ANode, FSheet.BlockQuote, '', AX, AWidth, AY, AContext);
    hnkCallout:
      begin
        LCallout := TCWSHelpCallout(ANode);
        LTitle := LCallout.Title;
        if LTitle = '' then
          LTitle := FOwner.CalloutCaption[LCallout.CalloutKind];
        LayoutQuote(ANode, FSheet.CalloutStyle(LCallout.CalloutKind), LTitle, AX, AWidth, AY, AContext);
      end;
    hnkList:
      LayoutList(TCWSHelpList(ANode), AX, AWidth, AY, AContext);
    hnkCodeBlock:
      LayoutCodeBlock(TCWSHelpCodeBlock(ANode), AX, AWidth, AY, AContext);
    hnkThematicBreak:
      LayoutThematicBreak(AX, AWidth, AY);
    hnkTable:
      LayoutTable(TCWSHelpTable(ANode), AX, AWidth, AY, AContext);
  else
    LayoutBlocks(ANode, AX, AWidth, AY, AContext, False);
  end;
end;

procedure TBlockLayouter.AddInlineImage(AImage: TCWSHelpImage; const AFont: TCWSHelpFont;
  ALinkIndex: Integer);
var
  LImage: ICWSHelpImage;
  LWidth, LHeight, LIntrinsicWidth, LIntrinsicHeight: Single;
  LCaption: string;
begin
  LImage := FOwner.GetImage(AImage.Source);
  LIntrinsicWidth := 0;
  LIntrinsicHeight := 0;
  if LImage <> nil then
  begin
    LIntrinsicWidth := LImage.Width;
    LIntrinsicHeight := LImage.Height;
  end;
  if (AImage.Width > 0) and (AImage.Height > 0) then
  begin
    LWidth := AImage.Width;
    LHeight := AImage.Height;
  end
  else if AImage.Width > 0 then
  begin
    LWidth := AImage.Width;
    if (LIntrinsicWidth > 0) and (LIntrinsicHeight > 0) then
      LHeight := LIntrinsicHeight * LWidth / LIntrinsicWidth
    else
      LHeight := LWidth * 0.75;
  end
  else if AImage.Height > 0 then
  begin
    LHeight := AImage.Height;
    if (LIntrinsicWidth > 0) and (LIntrinsicHeight > 0) then
      LWidth := LIntrinsicWidth * LHeight / LIntrinsicHeight
    else
      LWidth := LHeight * 4 / 3;
  end
  else if (LIntrinsicWidth > 0) and (LIntrinsicHeight > 0) then
  begin
    LWidth := LIntrinsicWidth;
    LHeight := LIntrinsicHeight;
  end
  else
  begin
    // Placeholder sized to the alt text.
    LCaption := AImage.Alt;
    if LCaption = '' then
      LCaption := AImage.Source;
    LWidth := FMeasurer.TextWidth(AFont.MetricsKey, AFont, LCaption) + 16;
    LHeight := FMeasurer.FontMetrics(AFont).Height + 12;
  end;
  FInline.AddImage(LImage, AImage.Source, AImage.Alt, LWidth, LHeight, AFont, ALinkIndex);
end;

procedure TBlockLayouter.FlattenInlines(ANode: TCWSHelpNode; const AFont: TCWSHelpFont;
  ALinkIndex: Integer);
var
  LIndex, LLinkIndex: Integer;
  LChild: TCWSHelpNode;
  LFont: TCWSHelpFont;
  LCodeStyle: TCWSHelpElementStyle;
  LLink: TCWSHelpLink;
begin
  for LIndex := 0 to ANode.ChildCount - 1 do
  begin
    LChild := ANode.Children[LIndex];
    case LChild.Kind of
      hnkText:
        FInline.AddText(TCWSHelpText(LChild).Text, AFont, ALinkIndex);
      hnkSoftBreak:
        FInline.AddText(' ', AFont, ALinkIndex);
      hnkLineBreak:
        FInline.AddBreak(AFont);
      hnkEmphasis:
        begin
          LFont := AFont;
          Include(LFont.Styles, hfsItalic);
          FlattenInlines(LChild, LFont, ALinkIndex);
        end;
      hnkStrong:
        begin
          LFont := AFont;
          Include(LFont.Styles, hfsBold);
          FlattenInlines(LChild, LFont, ALinkIndex);
        end;
      hnkStrikethrough:
        begin
          LFont := AFont;
          Include(LFont.Styles, hfsStrikeOut);
          FlattenInlines(LChild, LFont, ALinkIndex);
        end;
      hnkInlineCode:
        begin
          LCodeStyle := FSheet.InlineCode;
          FInline.AddText(TCWSHelpInlineCode(LChild).Code, LCodeStyle.ResolveFont(AFont), ALinkIndex,
            True, LCodeStyle.BackColor, LCodeStyle.CornerRadius, LCodeStyle.Padding.Left);
        end;
      hnkLink:
        begin
          LLink := TCWSHelpLink(LChild);
          if FRegisterLinks then
            LLinkIndex := FData.AddLink(LLink.Target, LLink.Title, LLink)
          else
            LLinkIndex := -1;
          FlattenInlines(LChild, FSheet.Link.ResolveFont(AFont), LLinkIndex);
        end;
      hnkImage:
        AddInlineImage(TCWSHelpImage(LChild), AFont, ALinkIndex);
    else
      FlattenInlines(LChild, AFont, ALinkIndex);
    end;
  end;
end;

procedure TBlockLayouter.LayoutParagraph(ANode: TCWSHelpNode; AX, AWidth: Single; var AY: Single;
  const AContext: TBlockContext);
var
  LFont: TCWSHelpFont;
begin
  LFont := FSheet.Paragraph.ResolveFont(AContext.Font);
  FInline.Clear;
  FlattenInlines(ANode, LFont, -1);
  AY := AY + FInline.Layout(AX, AY, AWidth, htaDefault,
    FSheet.Paragraph.ResolveLineHeight(AContext.LineHeight), LFont);
  FData.EnsureBlockBreak;
end;

procedure TBlockLayouter.LayoutHeading(ANode: TCWSHelpHeading; AX, AWidth: Single; var AY: Single;
  const AContext: TBlockContext);
var
  LStyle: TCWSHelpElementStyle;
  LBox: TBox;
  LFont: TCWSHelpFont;
  LHeight: Single;
begin
  LStyle := FSheet.HeadingStyle(ANode.Level);
  FData.AddAnchor(ANode.AnchorId, AY);
  LBox := BeginBox(LStyle, AX, AY, AWidth);
  LFont := LStyle.ResolveFont(AContext.Font);
  FInline.Clear;
  FlattenInlines(ANode, LFont, -1);
  LHeight := FInline.Layout(LBox.ContentLeft, LBox.ContentTop, LBox.ContentWidth, htaDefault,
    LStyle.ResolveLineHeight(AContext.LineHeight), LFont);
  AY := EndBox(LBox, LBox.ContentTop + LHeight);
  FData.EnsureBlockBreak;
end;

procedure TBlockLayouter.LayoutQuote(ANode: TCWSHelpNode; AStyle: TCWSHelpElementStyle;
  const ATitle: string; AX, AWidth: Single; var AY: Single; const AContext: TBlockContext);
var
  LBox: TBox;
  LContext: TBlockContext;
  LTitleFont: TCWSHelpFont;
  LY: Single;
begin
  LBox := BeginBox(AStyle, AX, AY, AWidth);
  LContext := AContext;
  LContext.Font := AStyle.ResolveFont(AContext.Font);
  LContext.LineHeight := AStyle.ResolveLineHeight(AContext.LineHeight);
  LContext.Tight := False;
  LY := LBox.ContentTop;
  if ATitle <> '' then
  begin
    LTitleFont := LContext.Font;
    Include(LTitleFont.Styles, hfsBold);
    if not CWSHelpIsNullColor(AStyle.BorderColor) then
      LTitleFont.Color := AStyle.BorderColor;
    FInline.Clear;
    FInline.AddText(ATitle, LTitleFont, -1);
    LY := LY + FInline.Layout(LBox.ContentLeft, LY, LBox.ContentWidth, htaDefault,
      LContext.LineHeight, LTitleFont);
    FData.EnsureBlockBreak;
    if ANode.ChildCount > 0 then
      LY := LY + FSheet.Paragraph.Margin.Bottom / 2;
  end;
  LayoutBlocks(ANode, LBox.ContentLeft, LBox.ContentWidth, LY, LContext, False);
  AY := EndBox(LBox, LY);
end;

procedure TBlockLayouter.LayoutList(ANode: TCWSHelpList; AX, AWidth: Single; var AY: Single;
  const AContext: TBlockContext);
var
  LIndex, LFirstLine, LMarkerRun: Integer;
  LItem: TCWSHelpListItem;
  LContext: TBlockContext;
  LItemX, LItemWidth, LTop, LBaseline, LGap, LMarkerWidth, LSize, LBoxLeft: Single;
  LMarkerFont: TCWSHelpFont;
  LMetrics: TCWSHelpTextMetrics;
  LMarker: string;
  LRun: TCWSHelpRun;
  LFrameIndex, LFillIndex, LCheck1Index, LCheck2Index: Integer;
  LBox: TRectF;
  LAccent, LCheckColor: TAlphaColor;
begin
  LContext := AContext;
  LContext.Tight := ANode.Tight;
  LContext.ListDepth := AContext.ListDepth + 1;
  LMarkerFont := FSheet.ListMarker.ResolveFont(AContext.Font);
  LMetrics := FMeasurer.FontMetrics(LMarkerFont);
  LGap := FSheet.ListMarker.Padding.Right;
  LItemX := AX + FSheet.ListIndent;
  LItemWidth := Max(1, AWidth - FSheet.ListIndent);
  for LIndex := 0 to ANode.ChildCount - 1 do
  begin
    if not (ANode.Children[LIndex] is TCWSHelpListItem) then
      Continue;
    LItem := TCWSHelpListItem(ANode.Children[LIndex]);
    if LIndex > 0 then
      if ANode.Tight then
        AY := AY + FSheet.ListItemSpacing
      else
        AY := AY + Max(FSheet.ListItemSpacing, FSheet.Paragraph.Margin.Bottom);

    LMarkerRun := -1;
    LFrameIndex := -1;
    LFillIndex := -1;
    LCheck1Index := -1;
    LCheck2Index := -1;
    LMarker := '';
    if LItem.TaskState <> htsNone then
    begin
      LAccent := FSheet.Link.ResolveFont(AContext.Font).Color;
      LCheckColor := FSheet.Body.BackColor;
      if CWSHelpIsNullColor(LCheckColor) then
        LCheckColor := TAlphaColors.White;
      if LItem.TaskState = htsChecked then
      begin
        LFillIndex := FData.AddDecoration(TCWSHelpDecoration.Fill(TRectF.Empty, LAccent, 2));
        LCheck1Index := FData.AddDecoration(TCWSHelpDecoration.Line(TPointF.Zero, TPointF.Zero,
          LCheckColor, 1.5));
        LCheck2Index := FData.AddDecoration(TCWSHelpDecoration.Line(TPointF.Zero, TPointF.Zero,
          LCheckColor, 1.5));
        FData.AppendText('[x] ');
      end
      else
      begin
        LFrameIndex := FData.AddDecoration(TCWSHelpDecoration.Frame(TRectF.Empty,
          LMarkerFont.Color, 1, 2));
        FData.AppendText('[ ] ');
      end;
    end
    else
    begin
      if ANode.Ordered then
        LMarker := IntToStr(ANode.Start + LIndex) + ANode.Marker
      else
        LMarker := BulletChars[Min(LContext.ListDepth - 1, High(BulletChars))];
      LRun := Default(TCWSHelpRun);
      LRun.Kind := hrkText;
      LRun.Text := LMarker;
      LRun.Font := LMarkerFont;
      LRun.LinkIndex := -1;
      LRun.LineIndex := -1;
      LRun.TextStart := FData.TextLength;
      LRun.TextLength := Length(LMarker);
      LMarkerRun := FData.AddRun(LRun);
      FData.AppendText(LMarker + ' ');
    end;

    LTop := AY;
    LFirstLine := FData.LineCount;
    if LItem.ChildCount = 0 then
      AY := AY + LMetrics.Height * AContext.LineHeight
    else
      LayoutBlocks(LItem, LItemX, LItemWidth, AY, LContext, False);
    if FData.LineCount > LFirstLine then
      LBaseline := FData.Lines[LFirstLine].Baseline
    else
      LBaseline := LTop + LMetrics.Ascent;

    if LMarkerRun >= 0 then
    begin
      LRun := FData.Runs[LMarkerRun];
      LMarkerWidth := FMeasurer.TextWidth(LMarkerFont.MetricsKey, LMarkerFont, LMarker);
      LRun.Baseline := LBaseline;
      LRun.Rect := TRectF.Create(LItemX - LGap - LMarkerWidth, LBaseline - LMetrics.Ascent,
        LItemX - LGap, LBaseline + LMetrics.Descent);
      FData.SetRun(LMarkerRun, LRun);
    end
    else
    begin
      LSize := Max(6, LMetrics.Ascent * 0.85);
      LBoxLeft := LItemX - LGap - LSize;
      LBox := TRectF.Create(LBoxLeft, LBaseline - LSize, LBoxLeft + LSize, LBaseline);
      if LFrameIndex >= 0 then
        FData.SetDecorationRect(LFrameIndex, TRectF.Create(LBox.Left + 0.5, LBox.Top + 0.5,
          LBox.Right - 0.5, LBox.Bottom - 0.5));
      if LFillIndex >= 0 then
      begin
        FData.SetDecorationRect(LFillIndex, LBox);
        FData.SetDecorationRect(LCheck1Index, TRectF.Create(LBox.Left + LSize * 0.22,
          LBox.Top + LSize * 0.52, LBox.Left + LSize * 0.42, LBox.Top + LSize * 0.72));
        FData.SetDecorationRect(LCheck2Index, TRectF.Create(LBox.Left + LSize * 0.42,
          LBox.Top + LSize * 0.72, LBox.Left + LSize * 0.80, LBox.Top + LSize * 0.28));
      end;
    end;
    FData.EnsureBlockBreak;
  end;
end;

procedure TBlockLayouter.LayoutCodeBlock(ANode: TCWSHelpCodeBlock; AX, AWidth: Single;
  var AY: Single; const AContext: TBlockContext);
var
  LStyle: TCWSHelpElementStyle;
  LBox: TBox;
  LFont: TCWSHelpFont;
  LHeight, LNeeded, LRight: Single;
  LInsets: TRectF;
  LSpans: TArray<TCWSHelpStyledSpans>;
  LTokenLines: TArray<TCWSHelpCodeTokens>;
  LTokens: TCWSHelpCodeTokens;
  LLine, LIndex, LCount: Integer;
  LTokenFonts: array[TCWSHelpTokenKind] of TCWSHelpFont;
  LTokenKind: TCWSHelpTokenKind;
begin
  LStyle := FSheet.CodeBlock;
  LBox := BeginBox(LStyle, AX, AY, AWidth);
  LFont := LStyle.ResolveFont(AContext.Font);
  LSpans := nil;
  if FOwner.HighlightCode and (ANode.Info <> '') then
  begin
    LTokens := TCWSHelpHighlighters.Tokenize(ANode.Info, ANode.Code);
    if LTokens <> nil then
    begin
      LTokenFonts[htkText] := LFont;
      for LTokenKind := Succ(htkText) to High(TCWSHelpTokenKind) do
        LTokenFonts[LTokenKind] := FSheet.TokenStyle(LTokenKind).ResolveFont(LFont);
      LTokenLines := CWSHelpSplitTokensByLine(ANode.Code, LTokens);
      SetLength(LSpans, Length(LTokenLines));
      for LLine := 0 to High(LTokenLines) do
      begin
        SetLength(LSpans[LLine], Length(LTokenLines[LLine]));
        LCount := 0;
        for LIndex := 0 to High(LTokenLines[LLine]) do
        begin
          // tokens drawn like plain code (e.g. identifiers) merge with the gaps
          if LTokenFonts[LTokenLines[LLine][LIndex].Kind] = LFont then
            Continue;
          LSpans[LLine][LCount].StartPos := LTokenLines[LLine][LIndex].StartPos;
          LSpans[LLine][LCount].Length := LTokenLines[LLine][LIndex].Length;
          LSpans[LLine][LCount].Font := LTokenFonts[LTokenLines[LLine][LIndex].Kind];
          Inc(LCount);
        end;
        SetLength(LSpans[LLine], LCount);
      end;
    end;
  end;
  LHeight := FInline.LayoutPreformatted(ANode.Code.Split([#10]), LFont, LBox.ContentLeft,
    LBox.ContentTop, LBox.ContentWidth, LStyle.ResolveLineHeight(DefaultLineHeight),
    FOwner.WrapCodeBlocks, LNeeded, LSpans);
  LRight := -1;
  if LNeeded > LBox.ContentWidth then
  begin
    LInsets := LStyle.BorderInsets;
    LRight := LBox.ContentLeft + LNeeded + LStyle.Padding.Right + LInsets.Right;
  end;
  AY := EndBox(LBox, LBox.ContentTop + LHeight, LRight);
  FData.EnsureBlockBreak;
end;

procedure TBlockLayouter.LayoutThematicBreak(AX, AWidth: Single; var AY: Single);
var
  LStyle: TCWSHelpElementStyle;
  LThickness: Single;
begin
  LStyle := FSheet.ThematicBreak;
  LThickness := Max(1, LStyle.BorderWidth);
  if not CWSHelpIsNullColor(LStyle.BorderColor) then
    FData.AddDecoration(TCWSHelpDecoration.Fill(TRectF.Create(AX, AY, AX + AWidth, AY + LThickness),
      LStyle.BorderColor));
  AY := AY + LThickness;
end;

procedure TBlockLayouter.LayoutTable(ANode: TCWSHelpTable; AX, AWidth: Single; var AY: Single;
  const AContext: TBlockContext);
var
  LColumns, LRowIndex, LColumn: Integer;
  LRow: TCWSHelpTableRow;
  LCell: TCWSHelpNode;
  LTableStyle, LHeaderStyle, LCellStyle: TCWSHelpElementStyle;
  LBorder, LPadH, LPadV, LAvailable, LSumMin, LSumMax, LMin, LMax, LTableWidth: Single;
  LRowTop, LRowHeight, LCellX, LHeight, LLineHeight, LMinRowHeight: Single;
  LMinWidths, LMaxWidths, LWidths: TArray<Single>;
  LBackIndexes: TArray<Integer>;
  LFont: TCWSHelpFont;
  LBorderColor, LBackColor: TAlphaColor;
  LAlign: TCWSHelpTableAlign;

  function CellFont(AHeader: Boolean): TCWSHelpFont;
  begin
    Result := LCellStyle.ResolveFont(AContext.Font);
    if AHeader then
      Result := LHeaderStyle.ResolveFont(Result);
  end;

begin
  LColumns := ANode.ColumnCount;
  if LColumns = 0 then
    Exit;
  LTableStyle := FSheet.Table;
  LHeaderStyle := FSheet.TableHeader;
  LCellStyle := FSheet.TableCell;
  if LTableStyle.HasBorder then
  begin
    LBorder := LTableStyle.BorderWidth;
    LBorderColor := LTableStyle.BorderColor;
  end
  else
  begin
    LBorder := 0;
    LBorderColor := TAlphaColors.Null;
  end;
  LPadH := LCellStyle.Padding.Left + LCellStyle.Padding.Right;
  LPadV := LCellStyle.Padding.Top + LCellStyle.Padding.Bottom;
  LLineHeight := LCellStyle.ResolveLineHeight(AContext.LineHeight);

  // 1. Column min/max content widths.
  SetLength(LMinWidths, LColumns);
  SetLength(LMaxWidths, LColumns);
  SetLength(LWidths, LColumns);
  for LColumn := 0 to LColumns - 1 do
  begin
    LMinWidths[LColumn] := LPadH + 1;
    LMaxWidths[LColumn] := LPadH + 1;
  end;
  FRegisterLinks := False;
  try
    for LRowIndex := 0 to ANode.ChildCount - 1 do
    begin
      LRow := TCWSHelpTableRow(ANode.Children[LRowIndex]);
      LFont := CellFont(LRow.IsHeader);
      for LColumn := 0 to Min(LColumns, LRow.ChildCount) - 1 do
      begin
        FInline.Clear;
        FlattenInlines(LRow.Children[LColumn], LFont, -1);
        FInline.MeasureContent(LMin, LMax);
        LMinWidths[LColumn] := Max(LMinWidths[LColumn], LMin + LPadH);
        LMaxWidths[LColumn] := Max(LMaxWidths[LColumn], LMax + LPadH);
      end;
    end;
  finally
    FRegisterLinks := True;
  end;

  // 2. Distribute the available width.
  LAvailable := Max(1, AWidth - LBorder * (LColumns + 1));
  LSumMin := 0;
  LSumMax := 0;
  for LColumn := 0 to LColumns - 1 do
  begin
    LSumMin := LSumMin + LMinWidths[LColumn];
    LSumMax := LSumMax + LMaxWidths[LColumn];
  end;
  for LColumn := 0 to LColumns - 1 do
    if LSumMax <= LAvailable then
      LWidths[LColumn] := LMaxWidths[LColumn]
    else if LSumMin <= LAvailable then
    begin
      if LSumMax > LSumMin then
        LWidths[LColumn] := LMinWidths[LColumn] + (LMaxWidths[LColumn] - LMinWidths[LColumn]) *
          (LAvailable - LSumMin) / (LSumMax - LSumMin)
      else
        LWidths[LColumn] := LMinWidths[LColumn];
    end
    else
      LWidths[LColumn] := Max(LPadH + 1, LAvailable * LMinWidths[LColumn] / LSumMin);
  LTableWidth := LBorder * (LColumns + 1);
  for LColumn := 0 to LColumns - 1 do
    LTableWidth := LTableWidth + LWidths[LColumn];

  // 3. Rows.
  SetLength(LBackIndexes, LColumns);
  LRowTop := AY + LBorder;
  for LRowIndex := 0 to ANode.ChildCount - 1 do
  begin
    LRow := TCWSHelpTableRow(ANode.Children[LRowIndex]);
    LFont := CellFont(LRow.IsHeader);
    if LRow.IsHeader then
      LBackColor := LHeaderStyle.BackColor
    else
      LBackColor := LCellStyle.BackColor;
    for LColumn := 0 to LColumns - 1 do
      if CWSHelpIsNullColor(LBackColor) then
        LBackIndexes[LColumn] := -1
      else
        LBackIndexes[LColumn] := FData.AddDecoration(TCWSHelpDecoration.Fill(TRectF.Empty, LBackColor));
    LMinRowHeight := FMeasurer.FontMetrics(LFont).Height * LLineHeight + LPadV;
    LRowHeight := LMinRowHeight;
    LCellX := AX + LBorder;
    for LColumn := 0 to LColumns - 1 do
    begin
      FInline.Clear;
      LAlign := ANode.Alignment[LColumn];
      if LColumn < LRow.ChildCount then
      begin
        LCell := LRow.Children[LColumn];
        if LCell is TCWSHelpTableCell then
          LAlign := TCWSHelpTableCell(LCell).Align;
        FlattenInlines(LCell, LFont, -1);
      end;
      LHeight := FInline.Layout(LCellX + LCellStyle.Padding.Left, LRowTop + LCellStyle.Padding.Top,
        LWidths[LColumn] - LPadH, LAlign, LLineHeight, LFont);
      LRowHeight := Max(LRowHeight, LHeight + LPadV);
      if LColumn < LColumns - 1 then
        FData.AppendText(#9)
      else
        FData.AppendText(#10);
      LCellX := LCellX + LWidths[LColumn] + LBorder;
    end;
    LCellX := AX + LBorder;
    for LColumn := 0 to LColumns - 1 do
    begin
      if LBackIndexes[LColumn] >= 0 then
        FData.SetDecorationRect(LBackIndexes[LColumn],
          TRectF.Create(LCellX, LRowTop, LCellX + LWidths[LColumn], LRowTop + LRowHeight));
      LCellX := LCellX + LWidths[LColumn] + LBorder;
    end;
    if LBorder > 0 then
      FData.AddDecoration(TCWSHelpDecoration.Fill(TRectF.Create(AX, LRowTop + LRowHeight,
        AX + LTableWidth, LRowTop + LRowHeight + LBorder), LBorderColor));
    LRowTop := LRowTop + LRowHeight + LBorder;
  end;

  // 4. Outer top border and vertical grid lines.
  if LBorder > 0 then
  begin
    FData.AddDecoration(TCWSHelpDecoration.Fill(TRectF.Create(AX, AY, AX + LTableWidth, AY + LBorder),
      LBorderColor));
    LCellX := AX;
    for LColumn := 0 to LColumns do
    begin
      FData.AddDecoration(TCWSHelpDecoration.Fill(TRectF.Create(LCellX, AY, LCellX + LBorder,
        LRowTop), LBorderColor));
      if LColumn < LColumns then
        LCellX := LCellX + LBorder + LWidths[LColumn];
    end;
  end;
  AY := LRowTop;
  FData.UpdateMaxRight(AX + LTableWidth);
  FData.EnsureBlockBreak;
end;

{ TCWSHelpLayout }

constructor TCWSHelpLayout.Create;
var
  LKind: TCWSHelpCalloutKind;
begin
  inherited Create;
  FData := TCWSHelpLayoutData.Create;
  FMeasurer := TCWSHelpTextMeasurer.Create;
  FImageCache := TDictionary<string, ICWSHelpImage>.Create;
  FHoverLinkIndex := -1;
  FHighlightCode := True;
  for LKind := Low(TCWSHelpCalloutKind) to High(TCWSHelpCalloutKind) do
    FCalloutCaptions[LKind] := DefaultCalloutCaptions[LKind];
end;

destructor TCWSHelpLayout.Destroy;
begin
  FImageCache.Free;
  FMeasurer.Free;
  FData.Free;
  inherited;
end;

procedure TCWSHelpLayout.Clear;
begin
  FData.Clear;
  FDocument := nil;
  FStyleSheet := nil;
  FMeasurer.SetCanvas(nil);
  FPlainText := '';
  FLowerText := '';
  FContentWidth := 0;
  FContentHeight := 0;
  FSelAnchor := 0;
  FSelCaret := 0;
  FHighlights := nil;
  FHoverLinkIndex := -1;
end;

function TCWSHelpLayout.IsBuilt: Boolean;
begin
  Result := (FDocument <> nil) and (FStyleSheet <> nil);
end;

procedure TCWSHelpLayout.Build(ADocument: TCWSHelpDocument; AStyleSheet: TCWSHelpStyleSheet;
  const ACanvas: ICWSHelpCanvas; AWidth: Single);
var
  LLayouter: TBlockLayouter;
begin
  FDocument := ADocument;
  FStyleSheet := AStyleSheet;
  FMeasurer.SetCanvas(ACanvas);
  FAvailableWidth := AWidth;
  FData.Clear;
  FContentHeight := 0;
  if (ADocument <> nil) and (AStyleSheet <> nil) then
  begin
    LLayouter := TBlockLayouter.Create(Self, FData, FMeasurer, AStyleSheet);
    try
      FContentHeight := LLayouter.LayoutDocument(ADocument, AWidth);
    finally
      LLayouter.Free;
    end;
  end;
  if AStyleSheet <> nil then
    FContentWidth := Max(AWidth, FData.MaxRight + AStyleSheet.Body.Padding.Right)
  else
    FContentWidth := AWidth;
  FPlainText := FData.PlainText;
  FLowerText := '';
  FSelAnchor := ClampPos(FSelAnchor);
  FSelCaret := ClampPos(FSelCaret);
  if FHoverLinkIndex >= FData.LinkCount then
    FHoverLinkIndex := -1;
end;

procedure TCWSHelpLayout.Relayout(AWidth: Single);
begin
  if IsBuilt then
    Build(FDocument, FStyleSheet, FMeasurer.Canvas, AWidth);
end;

function TCWSHelpLayout.GetImage(const ASource: string): ICWSHelpImage;
begin
  if not FImageCache.TryGetValue(ASource, Result) then
  begin
    if FImageProvider <> nil then
      Result := FImageProvider.GetImage(ASource)
    else
      Result := nil;
    FImageCache.Add(ASource, Result);
  end;
end;

procedure TCWSHelpLayout.ClearImageCache;
begin
  FImageCache.Clear;
end;

procedure TCWSHelpLayout.SetImageProvider(const AValue: ICWSHelpImageProvider);
begin
  if FImageProvider <> AValue then
  begin
    FImageProvider := AValue;
    FImageCache.Clear;
  end;
end;

function TCWSHelpLayout.GetCalloutCaption(AKind: TCWSHelpCalloutKind): string;
begin
  Result := FCalloutCaptions[AKind];
end;

procedure TCWSHelpLayout.SetCalloutCaption(AKind: TCWSHelpCalloutKind; const AValue: string);
begin
  FCalloutCaptions[AKind] := AValue;
end;

function TCWSHelpLayout.ClampPos(APos: Integer): Integer;
begin
  Result := EnsureRange(APos, 0, Length(FPlainText));
end;

function TCWSHelpLayout.FindFirstBand(AY: Single): Integer;
var
  LLow, LHigh, LMid: Integer;
begin
  // First band whose Bottom >= AY (BandCount when none).
  LLow := 0;
  LHigh := FData.BandCount;
  while LLow < LHigh do
  begin
    LMid := (LLow + LHigh) div 2;
    if FData.Bands[LMid].Bottom < AY then
      LLow := LMid + 1
    else
      LHigh := LMid;
  end;
  Result := LLow;
end;

function TCWSHelpLayout.FindRunAtTextPos(APos: Integer): Integer;
var
  LLow, LHigh, LMid: Integer;
begin
  // Last run with TextStart <= APos, or -1.
  LLow := 0;
  LHigh := FData.RunCount - 1;
  Result := -1;
  while LLow <= LHigh do
  begin
    LMid := (LLow + LHigh) div 2;
    if FData.Runs[LMid].TextStart <= APos then
    begin
      Result := LMid;
      LLow := LMid + 1;
    end
    else
      LHigh := LMid - 1;
  end;
end;

function TCWSHelpLayout.RunLineRect(const ARun: TCWSHelpRun): TRectF;
var
  LLine: TCWSHelpLine;
begin
  Result := ARun.Rect;
  if ARun.LineIndex >= 0 then
  begin
    LLine := FData.Lines[ARun.LineIndex];
    Result.Top := LLine.Rect.Top;
    Result.Bottom := LLine.Rect.Bottom;
  end;
end;

function TCWSHelpLayout.PrefixWidth(const ARun: TCWSHelpRun; ACount: Integer): Single;
begin
  if ACount <= 0 then
    Result := 0
  else if (ACount >= ARun.TextLength) or (ARun.Kind <> hrkText) then
    Result := ARun.Rect.Width
  else
    Result := FMeasurer.TextWidthUncached(ARun.Font, Copy(ARun.Text, 1, ACount));
end;

function TCWSHelpLayout.CharIndexAtX(const ARun: TCWSHelpRun; AX: Single): Integer;
var
  LLow, LHigh, LMid: Integer;
  LLeft, LRight: Single;
begin
  if (ARun.Kind <> hrkText) or (ARun.TextLength = 0) or (AX <= 0) then
    Exit(0);
  if AX >= ARun.Rect.Width then
    Exit(ARun.TextLength);
  // Largest index whose prefix width <= AX.
  LLow := 0;
  LHigh := ARun.TextLength;
  while LLow < LHigh do
  begin
    LMid := (LLow + LHigh + 1) div 2;
    if PrefixWidth(ARun, LMid) <= AX then
      LLow := LMid
    else
      LHigh := LMid - 1;
  end;
  Result := LLow;
  if Result < ARun.TextLength then
  begin
    LLeft := PrefixWidth(ARun, Result);
    LRight := PrefixWidth(ARun, Result + 1);
    if AX - LLeft > (LRight - LLeft) / 2 then
      Inc(Result);
  end;
  if (Result > 0) and (Result < ARun.TextLength) and ARun.Text[Result].IsHighSurrogate then
    Inc(Result);
end;

function TCWSHelpLayout.TextPosAtPoint(const APoint: TPointF): Integer;
var
  LBandIndex, LStep, LCandidate, LLineIndex, LBest, LRunIndex: Integer;
  LBand: TCWSHelpBand;
  LLine: TCWSHelpLine;
  LRun: TCWSHelpRun;
  LDy, LDx, LBestDy, LBestDx: Single;
begin
  if (FData.LineCount = 0) or (FData.BandCount = 0) then
    Exit(0);
  LBandIndex := Min(FindFirstBand(APoint.Y), FData.BandCount - 1);
  // Find the nearest band that contains lines.
  if FData.Bands[LBandIndex].LineCount = 0 then
  begin
    LCandidate := -1;
    for LStep := 1 to FData.BandCount do
    begin
      if (LBandIndex - LStep >= 0) and (FData.Bands[LBandIndex - LStep].LineCount > 0) then
      begin
        LCandidate := LBandIndex - LStep;
        if (LBandIndex + LStep < FData.BandCount) and (FData.Bands[LBandIndex + LStep].LineCount > 0) and
          (FData.Bands[LBandIndex + LStep].Top - APoint.Y < APoint.Y - FData.Bands[LCandidate].Bottom) then
          LCandidate := LBandIndex + LStep;
        Break;
      end;
      if (LBandIndex + LStep < FData.BandCount) and (FData.Bands[LBandIndex + LStep].LineCount > 0) then
      begin
        LCandidate := LBandIndex + LStep;
        Break;
      end;
    end;
    if LCandidate < 0 then
      Exit(0);
    LBandIndex := LCandidate;
  end;
  LBand := FData.Bands[LBandIndex];

  LBest := -1;
  LBestDy := MaxSingle;
  LBestDx := MaxSingle;
  for LLineIndex := LBand.FirstLine to LBand.FirstLine + LBand.LineCount - 1 do
  begin
    LLine := FData.Lines[LLineIndex];
    if APoint.Y < LLine.Rect.Top then
      LDy := LLine.Rect.Top - APoint.Y
    else if APoint.Y >= LLine.Rect.Bottom then
      LDy := APoint.Y - LLine.Rect.Bottom
    else
      LDy := 0;
    if APoint.X < LLine.Rect.Left then
      LDx := LLine.Rect.Left - APoint.X
    else if APoint.X > LLine.Rect.Right then
      LDx := APoint.X - LLine.Rect.Right
    else
      LDx := 0;
    if (LDy < LBestDy) or ((LDy = LBestDy) and (LDx < LBestDx)) then
    begin
      LBest := LLineIndex;
      LBestDy := LDy;
      LBestDx := LDx;
    end;
  end;
  LLine := FData.Lines[LBest];
  if LLine.RunCount = 0 then
    Exit(LLine.TextStart);
  for LRunIndex := LLine.FirstRun to LLine.FirstRun + LLine.RunCount - 1 do
  begin
    LRun := FData.Runs[LRunIndex];
    if APoint.X < LRun.Rect.Left then
      Exit(LRun.TextStart);
    if APoint.X <= LRun.Rect.Right then
      Exit(LRun.TextStart + CharIndexAtX(LRun, APoint.X - LRun.Rect.Left));
  end;
  Result := LLine.TextEnd;
end;

function TCWSHelpLayout.HitTest(const APoint: TPointF): TCWSHelpHitInfo;
var
  LBandIndex, LRunIndex: Integer;
  LBand: TCWSHelpBand;
  LRun: TCWSHelpRun;
  LLink: TCWSHelpLayoutLink;
begin
  Result := Default(TCWSHelpHitInfo);
  Result.Kind := hhkNone;
  Result.RunIndex := -1;
  Result.LinkIndex := -1;
  Result.TextPos := TextPosAtPoint(APoint);
  LBandIndex := FindFirstBand(APoint.Y);
  if LBandIndex >= FData.BandCount then
    Exit;
  LBand := FData.Bands[LBandIndex];
  if APoint.Y < LBand.Top then
    Exit;
  for LRunIndex := LBand.FirstRun to LBand.FirstRun + LBand.RunCount - 1 do
  begin
    LRun := FData.Runs[LRunIndex];
    if not RunLineRect(LRun).Contains(APoint) then
      Continue;
    Result.RunIndex := LRunIndex;
    if LRun.Kind = hrkImage then
    begin
      Result.Kind := hhkImage;
      Result.ImageSource := LRun.ImageSource;
    end
    else
      Result.Kind := hhkText;
    if LRun.LinkIndex >= 0 then
    begin
      LLink := FData.Links[LRun.LinkIndex];
      Result.Kind := hhkLink;
      Result.LinkIndex := LRun.LinkIndex;
      Result.Link := LLink.Target;
      Result.LinkTitle := LLink.Title;
    end;
    Exit;
  end;
end;

function TCWSHelpLayout.CaretRect(APos: Integer): TRectF;
var
  LRunIndex: Integer;
  LRun: TCWSHelpRun;
  LX: Single;
  LRect: TRectF;
begin
  LRunIndex := FindRunAtTextPos(APos);
  if LRunIndex < 0 then
  begin
    if FData.RunCount = 0 then
      Exit(TRectF.Empty);
    LRunIndex := 0;
  end;
  LRun := FData.Runs[LRunIndex];
  LRect := RunLineRect(LRun);
  LX := LRun.Rect.Left + PrefixWidth(LRun, Min(APos - LRun.TextStart, LRun.TextLength));
  Result := TRectF.Create(LX, LRect.Top, LX + 1, LRect.Bottom);
end;

function TCWSHelpLayout.RunRangeRect(const ARun: TCWSHelpRun; AStart, AEnd: Integer): TRectF;
var
  LFrom, LTo: Integer;
begin
  Result := RunLineRect(ARun);
  LFrom := Max(AStart, ARun.TextStart) - ARun.TextStart;
  LTo := Min(AEnd, ARun.TextEnd) - ARun.TextStart;
  Result.Left := ARun.Rect.Left + PrefixWidth(ARun, LFrom);
  Result.Right := ARun.Rect.Left + PrefixWidth(ARun, LTo);
end;

function TCWSHelpLayout.RangeRects(const ARange: TCWSHelpTextRange): TArray<TRectF>;
var
  LRange: TCWSHelpTextRange;
  LRects: TList<TRectF>;
  LRunIndex: Integer;
  LRun: TCWSHelpRun;
begin
  LRange := ARange.Normalized;
  LRects := TList<TRectF>.Create;
  try
    LRunIndex := Max(0, FindRunAtTextPos(LRange.StartPos));
    while LRunIndex < FData.RunCount do
    begin
      LRun := FData.Runs[LRunIndex];
      if LRun.TextStart >= LRange.EndPos then
        Break;
      if (LRun.TextLength > 0) and (LRun.TextEnd > LRange.StartPos) then
        LRects.Add(RunRangeRect(LRun, LRange.StartPos, LRange.EndPos));
      Inc(LRunIndex);
    end;
    Result := LRects.ToArray;
  finally
    LRects.Free;
  end;
end;

function TCWSHelpLayout.GetAnchorY(const AAnchor: string; out AY: Single): Boolean;
var
  LId: string;
begin
  LId := AAnchor;
  if LId.StartsWith('#') then
    LId := Copy(LId, 2, MaxInt);
  Result := FData.TryGetAnchor(LId, AY);
end;

function TCWSHelpLayout.GetSelection: TCWSHelpTextRange;
begin
  Result := TCWSHelpTextRange.Create(FSelAnchor, FSelCaret).Normalized;
end;

procedure TCWSHelpLayout.SetSelection(AAnchorPos, ACaretPos: Integer);
begin
  FSelAnchor := ClampPos(AAnchorPos);
  FSelCaret := ClampPos(ACaretPos);
end;

procedure TCWSHelpLayout.ExtendSelection(ACaretPos: Integer);
begin
  FSelCaret := ClampPos(ACaretPos);
end;

procedure TCWSHelpLayout.SelectAll;
begin
  SetSelection(0, Length(FPlainText));
end;

procedure TCWSHelpLayout.SelectWordAt(APos: Integer);
var
  LStart, LEnd: Integer;

  function IsWordChar(AIndex: Integer): Boolean;
  begin
    // AIndex is 0-based.
    Result := (AIndex >= 0) and (AIndex < Length(FPlainText)) and
      (FPlainText[AIndex + 1].IsLetterOrDigit or (FPlainText[AIndex + 1] = '_'));
  end;

begin
  LStart := ClampPos(APos);
  LEnd := LStart;
  while IsWordChar(LStart - 1) do
    Dec(LStart);
  while IsWordChar(LEnd) do
    Inc(LEnd);
  SetSelection(LStart, LEnd);
end;

procedure TCWSHelpLayout.ClearSelection;
begin
  FSelAnchor := FSelCaret;
end;

function TCWSHelpLayout.HasSelection: Boolean;
begin
  Result := FSelAnchor <> FSelCaret;
end;

function TCWSHelpLayout.TextOfRange(const ARange: TCWSHelpTextRange): string;
var
  LRange: TCWSHelpTextRange;
begin
  LRange := ARange.Normalized;
  LRange.StartPos := ClampPos(LRange.StartPos);
  LRange.EndPos := ClampPos(LRange.EndPos);
  Result := Copy(FPlainText, LRange.StartPos + 1, LRange.EndPos - LRange.StartPos);
end;

function TCWSHelpLayout.SelectedText: string;
begin
  Result := TextOfRange(Selection);
end;

function TCWSHelpLayout.FindText(const AText: string; AOptions: TCWSHelpFindOptions): TArray<TCWSHelpTextRange>;
var
  LSource, LNeedle: string;
  LPos, LEnd: Integer;
  LResults: TList<TCWSHelpTextRange>;
  LAccept: Boolean;
begin
  Result := nil;
  if (AText = '') or (FPlainText = '') then
    Exit;
  if hfoMatchCase in AOptions then
  begin
    LSource := FPlainText;
    LNeedle := AText;
  end
  else
  begin
    if FLowerText = '' then
      FLowerText := FPlainText.ToLower;
    LSource := FLowerText;
    LNeedle := AText.ToLower;
  end;
  LResults := TList<TCWSHelpTextRange>.Create;
  try
    LPos := Pos(LNeedle, LSource);
    while LPos > 0 do
    begin
      LEnd := LPos + Length(LNeedle);
      LAccept := True;
      if hfoWholeWord in AOptions then
        LAccept := ((LPos = 1) or not (LSource[LPos - 1].IsLetterOrDigit or (LSource[LPos - 1] = '_'))) and
          ((LEnd > Length(LSource)) or not (LSource[LEnd].IsLetterOrDigit or (LSource[LEnd] = '_')));
      if LAccept then
        LResults.Add(TCWSHelpTextRange.Create(LPos - 1, LEnd - 1));
      LPos := Pos(LNeedle, LSource, LPos + 1);
    end;
    Result := LResults.ToArray;
  finally
    LResults.Free;
  end;
end;

procedure TCWSHelpLayout.PaintRangeBackground(const ACanvas: ICWSHelpCanvas; const ARun: TCWSHelpRun;
  const ARange: TCWSHelpTextRange; AColor: TAlphaColor; const AOffset: TPointF);
begin
  if (ARun.TextLength = 0) or ARange.IsEmpty or not ARange.Intersects(ARun.TextStart, ARun.TextEnd) then
    Exit;
  ACanvas.FillRect(ShiftRect(RunRangeRect(ARun, ARange.StartPos, ARange.EndPos), AOffset), AColor);
end;

procedure TCWSHelpLayout.Paint(const ACanvas: ICWSHelpCanvas; const AClipRect: TRectF;
  const AOffset: TPointF);
const
  BandSlack = 4;
var
  LFirstBand, LLastBand, LBandIndex, LIndex, LHighlight: Integer;
  LBand: TCWSHelpBand;
  LDecoration: TCWSHelpDecoration;
  LRun: TCWSHelpRun;
  LClip, LRect: TRectF;
  LSelection: TCWSHelpTextRange;
  LSelectionColor, LHighlightColor, LPlaceholderColor: TAlphaColor;
  LHoverStyle, LImageStyle: TCWSHelpElementStyle;
  LFont: TCWSHelpFont;
begin
  if (ACanvas = nil) or (FStyleSheet = nil) or (FData.BandCount = 0) then
    Exit;
  LClip := AClipRect;
  LClip.Inflate(BandSlack, BandSlack);
  LFirstBand := FindFirstBand(LClip.Top);
  LLastBand := LFirstBand - 1;
  while (LLastBand + 1 < FData.BandCount) and (FData.Bands[LLastBand + 1].Top <= LClip.Bottom) do
    Inc(LLastBand);
  if LLastBand < LFirstBand then
    Exit;

  // 1. Decorations (backgrounds, borders, rules).
  for LBandIndex := LFirstBand to LLastBand do
  begin
    LBand := FData.Bands[LBandIndex];
    for LIndex := LBand.FirstDecoration to LBand.FirstDecoration + LBand.DecorationCount - 1 do
    begin
      LDecoration := FData.Decorations[LIndex];
      if CWSHelpIsNullColor(LDecoration.Color) then
        Continue;
      LRect := LDecoration.Rect;
      if LDecoration.Kind = hdkLine then
        LRect := TRectF.Create(Min(LRect.Left, LRect.Right), Min(LRect.Top, LRect.Bottom),
          Max(LRect.Left, LRect.Right), Max(LRect.Top, LRect.Bottom));
      if not RectsIntersect(LRect, LClip) then
        Continue;
      case LDecoration.Kind of
        hdkFill:
          if LDecoration.Radius > 0 then
            ACanvas.FillRoundRect(ShiftRect(LDecoration.Rect, AOffset), LDecoration.Radius, LDecoration.Color)
          else
            ACanvas.FillRect(ShiftRect(LDecoration.Rect, AOffset), LDecoration.Color);
        hdkFrame:
          if LDecoration.Radius > 0 then
            ACanvas.DrawRoundRect(ShiftRect(LDecoration.Rect, AOffset), LDecoration.Radius,
              LDecoration.Color, LDecoration.Width)
          else
            ACanvas.DrawRect(ShiftRect(LDecoration.Rect, AOffset), LDecoration.Color, LDecoration.Width);
        hdkLine:
          ACanvas.DrawLine(
            PointF(LDecoration.Rect.Left + AOffset.X, LDecoration.Rect.Top + AOffset.Y),
            PointF(LDecoration.Rect.Right + AOffset.X, LDecoration.Rect.Bottom + AOffset.Y),
            LDecoration.Color, LDecoration.Width);
      end;
    end;
  end;

  // 2. Search highlights and selection.
  LSelection := Selection;
  LSelectionColor := FStyleSheet.Selection.BackColor;
  LHighlightColor := FStyleSheet.SearchHighlight.BackColor;
  for LBandIndex := LFirstBand to LLastBand do
  begin
    LBand := FData.Bands[LBandIndex];
    for LIndex := LBand.FirstRun to LBand.FirstRun + LBand.RunCount - 1 do
    begin
      LRun := FData.Runs[LIndex];
      if (LRun.TextLength = 0) or not RectsIntersect(LRun.Rect, LClip) then
        Continue;
      if (Length(FHighlights) > 0) and not CWSHelpIsNullColor(LHighlightColor) then
      begin
        // Highlights are sorted: skip those ending before the run.
        LHighlight := 0;
        while (LHighlight < Length(FHighlights)) and (FHighlights[LHighlight].EndPos <= LRun.TextStart) do
          Inc(LHighlight);
        while (LHighlight < Length(FHighlights)) and (FHighlights[LHighlight].StartPos < LRun.TextEnd) do
        begin
          PaintRangeBackground(ACanvas, LRun, FHighlights[LHighlight], LHighlightColor, AOffset);
          Inc(LHighlight);
        end;
      end;
      if not CWSHelpIsNullColor(LSelectionColor) then
        PaintRangeBackground(ACanvas, LRun, LSelection, LSelectionColor, AOffset);
    end;
  end;

  // 3. Text and images.
  LHoverStyle := FStyleSheet.LinkHover;
  LImageStyle := FStyleSheet.Image;
  LPlaceholderColor := LImageStyle.BorderColor;
  for LBandIndex := LFirstBand to LLastBand do
  begin
    LBand := FData.Bands[LBandIndex];
    for LIndex := LBand.FirstRun to LBand.FirstRun + LBand.RunCount - 1 do
    begin
      LRun := FData.Runs[LIndex];
      if not RectsIntersect(LRun.Rect, LClip) then
        Continue;
      LFont := LRun.Font;
      if (LRun.LinkIndex >= 0) and (LRun.LinkIndex = FHoverLinkIndex) then
        LFont := LHoverStyle.ResolveFont(LFont);
      if LRun.Kind = hrkText then
        ACanvas.DrawText(LFont, LRun.Text, PointF(LRun.Rect.Left + AOffset.X, LRun.Rect.Top + AOffset.Y))
      else if LRun.Image <> nil then
        ACanvas.DrawImage(LRun.Image, ShiftRect(LRun.Rect, AOffset))
      else
      begin
        LRect := ShiftRect(LRun.Rect, AOffset);
        if not CWSHelpIsNullColor(LPlaceholderColor) then
          ACanvas.DrawRect(LRect, LPlaceholderColor, Max(1, LImageStyle.BorderWidth));
        ACanvas.PushClip(LRect);
        try
          if LRun.ImageAlt <> '' then
            ACanvas.DrawText(LFont, LRun.ImageAlt, PointF(LRect.Left + 8, LRect.Top + 6))
          else
            ACanvas.DrawText(LFont, LRun.ImageSource, PointF(LRect.Left + 8, LRect.Top + 6));
        finally
          ACanvas.PopClip;
        end;
      end;
    end;
  end;
end;

end.
