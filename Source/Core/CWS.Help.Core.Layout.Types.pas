unit CWS.Help.Core.Layout.Types;

{ Display-list data produced by the layout engine (runs, lines, decorations,
  bands, links, anchors, plain text) and the caching text measurer.
  RTL only. }

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Generics.Collections,
  System.Generics.Defaults,
  CWS.Help.Core.Types, CWS.Help.Core.Document, CWS.Help.Core.Canvas;

type
  TCWSHelpRunKind = (hrkText, hrkImage);

  /// <summary>A positioned piece of text (or an inline image) with a single
  /// style. Rect is in document coordinates; Rect.Top = Baseline - Ascent.</summary>
  TCWSHelpRun = record
    Kind: TCWSHelpRunKind;
    Text: string;
    Font: TCWSHelpFont;
    Rect: TRectF;
    Baseline: Single;
    /// <summary>0-based offset of the run's text in TCWSHelpLayout.PlainText.</summary>
    TextStart: Integer;
    TextLength: Integer;
    /// <summary>Index into the link table or -1.</summary>
    LinkIndex: Integer;
    /// <summary>Index of the owning line or -1 (list markers).</summary>
    LineIndex: Integer;
    Image: ICWSHelpImage;
    ImageSource: string;
    ImageAlt: string;
    function TextEnd: Integer; inline;
  end;

  TCWSHelpDecorationKind = (hdkFill, hdkFrame, hdkLine);

  /// <summary>Non-text drawing primitive (backgrounds, borders, rules).
  /// For hdkLine the line goes from Rect.TopLeft to Rect.BottomRight.
  /// A Null colour means "nothing to draw".</summary>
  TCWSHelpDecoration = record
    Kind: TCWSHelpDecorationKind;
    Rect: TRectF;
    Color: TAlphaColor;
    Width: Single;
    Radius: Single;
    class function Fill(const ARect: TRectF; AColor: TAlphaColor;
      ARadius: Single = 0): TCWSHelpDecoration; static;
    class function Frame(const ARect: TRectF; AColor: TAlphaColor; AWidth: Single;
      ARadius: Single = 0): TCWSHelpDecoration; static;
    class function Line(const AFrom, ATo: TPointF; AColor: TAlphaColor;
      AWidth: Single): TCWSHelpDecoration; static;
  end;

  /// <summary>One visual line of inline content.</summary>
  TCWSHelpLine = record
    Rect: TRectF;
    Baseline: Single;
    FirstRun: Integer;
    RunCount: Integer;
    TextStart: Integer;
    TextEnd: Integer;
  end;

  /// <summary>Vertical slice belonging to one top-level block; used to find
  /// visible items quickly (bands are sorted by Top).</summary>
  TCWSHelpBand = record
    Top: Single;
    Bottom: Single;
    FirstRun: Integer;
    RunCount: Integer;
    FirstLine: Integer;
    LineCount: Integer;
    FirstDecoration: Integer;
    DecorationCount: Integer;
  end;

  TCWSHelpLayoutLink = record
    Target: TCWSHelpLinkTarget;
    Title: string;
    Node: TCWSHelpLink;
  end;

  /// <summary>Half-open range [StartPos, EndPos) of PlainText offsets.</summary>
  TCWSHelpTextRange = record
    StartPos: Integer;
    EndPos: Integer;
    class function Create(AStart, AEnd: Integer): TCWSHelpTextRange; static;
    function Normalized: TCWSHelpTextRange;
    function IsEmpty: Boolean;
    function Length: Integer;
    function Intersects(AStart, AEnd: Integer): Boolean;
  end;

  /// <summary>Caching wrapper around ICWSHelpCanvas measurement.</summary>
  TCWSHelpTextMeasurer = class
  private
    FCanvas: ICWSHelpCanvas;
    FWidths: TDictionary<string, Single>;
    FMetrics: TDictionary<string, TCWSHelpTextMetrics>;
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>Assigns the canvas; caches are cleared when it changes.</summary>
    procedure SetCanvas(const ACanvas: ICWSHelpCanvas);
    procedure ClearCache;
    function TextWidth(const AFontKey: string; const AFont: TCWSHelpFont;
      const AText: string): Single;
    function TextWidthUncached(const AFont: TCWSHelpFont; const AText: string): Single;
    function FontMetrics(const AFont: TCWSHelpFont): TCWSHelpTextMetrics;
    /// <summary>Largest number of leading chars of AText that fit into
    /// AWidth (never splits a surrogate pair; may return 0).</summary>
    function FitChars(const AFont: TCWSHelpFont; const AText: string; AWidth: Single): Integer;
    property Canvas: ICWSHelpCanvas read FCanvas;
  end;

  /// <summary>The display list: everything needed to paint and hit-test.</summary>
  TCWSHelpLayoutData = class
  private
    FRuns: TList<TCWSHelpRun>;
    FLines: TList<TCWSHelpLine>;
    FDecorations: TList<TCWSHelpDecoration>;
    FBands: TList<TCWSHelpBand>;
    FLinks: TList<TCWSHelpLayoutLink>;
    FAnchors: TDictionary<string, Single>;
    FText: TStringBuilder;
    FMaxRight: Single;
    function GetRun(AIndex: Integer): TCWSHelpRun;
    function GetLine(AIndex: Integer): TCWSHelpLine;
    function GetDecoration(AIndex: Integer): TCWSHelpDecoration;
    function GetBand(AIndex: Integer): TCWSHelpBand;
    function GetLink(AIndex: Integer): TCWSHelpLayoutLink;
    function GetRunCount: Integer;
    function GetLineCount: Integer;
    function GetDecorationCount: Integer;
    function GetBandCount: Integer;
    function GetLinkCount: Integer;
    function GetTextLength: Integer;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    function AddRun(const ARun: TCWSHelpRun): Integer;
    procedure SetRun(AIndex: Integer; const ARun: TCWSHelpRun);
    function AddLine(const ALine: TCWSHelpLine): Integer;
    function AddDecoration(const ADecoration: TCWSHelpDecoration): Integer;
    procedure SetDecorationRect(AIndex: Integer; const ARect: TRectF);
    function AddBand(const ABand: TCWSHelpBand): Integer;
    function AddLink(const ATarget: TCWSHelpLinkTarget; const ATitle: string; ANode: TCWSHelpLink): Integer;
    /// <summary>Registers an anchor; the first registration of an id wins.</summary>
    procedure AddAnchor(const AId: string; AY: Single);
    function TryGetAnchor(const AId: string; out AY: Single): Boolean;
    procedure AppendText(const AText: string);
    /// <summary>Ends the current text block with a line feed (if needed).</summary>
    procedure EnsureBlockBreak;
    function PlainText: string;
    procedure UpdateMaxRight(ARight: Single);
    property Runs[AIndex: Integer]: TCWSHelpRun read GetRun;
    property RunCount: Integer read GetRunCount;
    property Lines[AIndex: Integer]: TCWSHelpLine read GetLine;
    property LineCount: Integer read GetLineCount;
    property Decorations[AIndex: Integer]: TCWSHelpDecoration read GetDecoration;
    property DecorationCount: Integer read GetDecorationCount;
    property Bands[AIndex: Integer]: TCWSHelpBand read GetBand;
    property BandCount: Integer read GetBandCount;
    property Links[AIndex: Integer]: TCWSHelpLayoutLink read GetLink;
    property LinkCount: Integer read GetLinkCount;
    property TextLength: Integer read GetTextLength;
    property MaxRight: Single read FMaxRight;
  end;

implementation

uses
  System.Math, System.Character;

{ TCWSHelpRun }

function TCWSHelpRun.TextEnd: Integer;
begin
  Result := TextStart + TextLength;
end;

{ TCWSHelpDecoration }

class function TCWSHelpDecoration.Fill(const ARect: TRectF; AColor: TAlphaColor;
  ARadius: Single): TCWSHelpDecoration;
begin
  Result.Kind := hdkFill;
  Result.Rect := ARect;
  Result.Color := AColor;
  Result.Width := 0;
  Result.Radius := ARadius;
end;

class function TCWSHelpDecoration.Frame(const ARect: TRectF; AColor: TAlphaColor;
  AWidth, ARadius: Single): TCWSHelpDecoration;
begin
  Result.Kind := hdkFrame;
  Result.Rect := ARect;
  Result.Color := AColor;
  Result.Width := AWidth;
  Result.Radius := ARadius;
end;

class function TCWSHelpDecoration.Line(const AFrom, ATo: TPointF; AColor: TAlphaColor;
  AWidth: Single): TCWSHelpDecoration;
begin
  Result.Kind := hdkLine;
  Result.Rect := TRectF.Create(AFrom, ATo);
  Result.Color := AColor;
  Result.Width := AWidth;
  Result.Radius := 0;
end;

{ TCWSHelpTextRange }

class function TCWSHelpTextRange.Create(AStart, AEnd: Integer): TCWSHelpTextRange;
begin
  Result.StartPos := AStart;
  Result.EndPos := AEnd;
end;

function TCWSHelpTextRange.Normalized: TCWSHelpTextRange;
begin
  Result.StartPos := Min(StartPos, EndPos);
  Result.EndPos := Max(StartPos, EndPos);
end;

function TCWSHelpTextRange.IsEmpty: Boolean;
begin
  Result := StartPos = EndPos;
end;

function TCWSHelpTextRange.Length: Integer;
begin
  Result := Abs(EndPos - StartPos);
end;

function TCWSHelpTextRange.Intersects(AStart, AEnd: Integer): Boolean;
var
  LRange: TCWSHelpTextRange;
begin
  LRange := Normalized;
  Result := (LRange.StartPos < AEnd) and (AStart < LRange.EndPos);
end;

{ TCWSHelpTextMeasurer }

constructor TCWSHelpTextMeasurer.Create;
begin
  inherited Create;
  FWidths := TDictionary<string, Single>.Create;
  FMetrics := TDictionary<string, TCWSHelpTextMetrics>.Create;
end;

destructor TCWSHelpTextMeasurer.Destroy;
begin
  FMetrics.Free;
  FWidths.Free;
  inherited;
end;

procedure TCWSHelpTextMeasurer.SetCanvas(const ACanvas: ICWSHelpCanvas);
begin
  if FCanvas <> ACanvas then
  begin
    FCanvas := ACanvas;
    ClearCache;
  end;
end;

procedure TCWSHelpTextMeasurer.ClearCache;
begin
  FWidths.Clear;
  FMetrics.Clear;
end;

function TCWSHelpTextMeasurer.TextWidth(const AFontKey: string; const AFont: TCWSHelpFont;
  const AText: string): Single;
var
  LKey: string;
begin
  if AText = '' then
    Exit(0);
  LKey := AFontKey + #0 + AText;
  if not FWidths.TryGetValue(LKey, Result) then
  begin
    Result := TextWidthUncached(AFont, AText);
    FWidths.Add(LKey, Result);
  end;
end;

function TCWSHelpTextMeasurer.TextWidthUncached(const AFont: TCWSHelpFont; const AText: string): Single;
begin
  if (AText = '') or (FCanvas = nil) then
    Result := 0
  else
    Result := FCanvas.MeasureText(AFont, AText).Width;
end;

function TCWSHelpTextMeasurer.FontMetrics(const AFont: TCWSHelpFont): TCWSHelpTextMetrics;
var
  LKey: string;
begin
  LKey := AFont.MetricsKey;
  if not FMetrics.TryGetValue(LKey, Result) then
  begin
    if FCanvas = nil then
      Result := TCWSHelpTextMetrics.Create(0, AFont.Size * 0.8, AFont.Size * 0.2)
    else
      Result := FCanvas.GetFontMetrics(AFont);
    FMetrics.Add(LKey, Result);
  end;
end;

function TCWSHelpTextMeasurer.FitChars(const AFont: TCWSHelpFont; const AText: string;
  AWidth: Single): Integer;
var
  LLow, LHigh, LMid: Integer;
begin
  LLow := 0;
  LHigh := Length(AText);
  while LLow < LHigh do
  begin
    LMid := (LLow + LHigh + 1) div 2;
    if TextWidthUncached(AFont, Copy(AText, 1, LMid)) <= AWidth + 0.01 then
      LLow := LMid
    else
      LHigh := LMid - 1;
  end;
  Result := LLow;
  if (Result > 0) and (Result < Length(AText)) and AText[Result].IsHighSurrogate then
    Dec(Result);
end;

{ TCWSHelpLayoutData }

constructor TCWSHelpLayoutData.Create;
begin
  inherited Create;
  FRuns := TList<TCWSHelpRun>.Create;
  FLines := TList<TCWSHelpLine>.Create;
  FDecorations := TList<TCWSHelpDecoration>.Create;
  FBands := TList<TCWSHelpBand>.Create;
  FLinks := TList<TCWSHelpLayoutLink>.Create;
  FAnchors := TDictionary<string, Single>.Create(TIStringComparer.Ordinal);
  FText := TStringBuilder.Create;
end;

destructor TCWSHelpLayoutData.Destroy;
begin
  FText.Free;
  FAnchors.Free;
  FLinks.Free;
  FBands.Free;
  FDecorations.Free;
  FLines.Free;
  FRuns.Free;
  inherited;
end;

procedure TCWSHelpLayoutData.Clear;
begin
  FRuns.Clear;
  FLines.Clear;
  FDecorations.Clear;
  FBands.Clear;
  FLinks.Clear;
  FAnchors.Clear;
  FText.Clear;
  FMaxRight := 0;
end;

function TCWSHelpLayoutData.AddRun(const ARun: TCWSHelpRun): Integer;
begin
  Result := FRuns.Add(ARun);
end;

procedure TCWSHelpLayoutData.SetRun(AIndex: Integer; const ARun: TCWSHelpRun);
begin
  FRuns[AIndex] := ARun;
end;

function TCWSHelpLayoutData.AddLine(const ALine: TCWSHelpLine): Integer;
begin
  Result := FLines.Add(ALine);
end;

function TCWSHelpLayoutData.AddDecoration(const ADecoration: TCWSHelpDecoration): Integer;
begin
  Result := FDecorations.Add(ADecoration);
end;

procedure TCWSHelpLayoutData.SetDecorationRect(AIndex: Integer; const ARect: TRectF);
var
  LDecoration: TCWSHelpDecoration;
begin
  LDecoration := FDecorations[AIndex];
  LDecoration.Rect := ARect;
  FDecorations[AIndex] := LDecoration;
end;

function TCWSHelpLayoutData.AddBand(const ABand: TCWSHelpBand): Integer;
begin
  Result := FBands.Add(ABand);
end;

function TCWSHelpLayoutData.AddLink(const ATarget: TCWSHelpLinkTarget; const ATitle: string;
  ANode: TCWSHelpLink): Integer;
var
  LLink: TCWSHelpLayoutLink;
begin
  LLink.Target := ATarget;
  LLink.Title := ATitle;
  LLink.Node := ANode;
  Result := FLinks.Add(LLink);
end;

procedure TCWSHelpLayoutData.AddAnchor(const AId: string; AY: Single);
begin
  if (AId <> '') and not FAnchors.ContainsKey(AId) then
    FAnchors.Add(AId, AY);
end;

function TCWSHelpLayoutData.TryGetAnchor(const AId: string; out AY: Single): Boolean;
begin
  Result := FAnchors.TryGetValue(AId, AY);
end;

procedure TCWSHelpLayoutData.AppendText(const AText: string);
begin
  FText.Append(AText);
end;

procedure TCWSHelpLayoutData.EnsureBlockBreak;
begin
  if (FText.Length > 0) and (FText.Chars[FText.Length - 1] <> #10) then
    FText.Append(#10);
end;

function TCWSHelpLayoutData.PlainText: string;
begin
  Result := FText.ToString;
end;

procedure TCWSHelpLayoutData.UpdateMaxRight(ARight: Single);
begin
  if ARight > FMaxRight then
    FMaxRight := ARight;
end;

function TCWSHelpLayoutData.GetRun(AIndex: Integer): TCWSHelpRun;
begin
  Result := FRuns[AIndex];
end;

function TCWSHelpLayoutData.GetLine(AIndex: Integer): TCWSHelpLine;
begin
  Result := FLines[AIndex];
end;

function TCWSHelpLayoutData.GetDecoration(AIndex: Integer): TCWSHelpDecoration;
begin
  Result := FDecorations[AIndex];
end;

function TCWSHelpLayoutData.GetBand(AIndex: Integer): TCWSHelpBand;
begin
  Result := FBands[AIndex];
end;

function TCWSHelpLayoutData.GetLink(AIndex: Integer): TCWSHelpLayoutLink;
begin
  Result := FLinks[AIndex];
end;

function TCWSHelpLayoutData.GetRunCount: Integer;
begin
  Result := FRuns.Count;
end;

function TCWSHelpLayoutData.GetLineCount: Integer;
begin
  Result := FLines.Count;
end;

function TCWSHelpLayoutData.GetDecorationCount: Integer;
begin
  Result := FDecorations.Count;
end;

function TCWSHelpLayoutData.GetBandCount: Integer;
begin
  Result := FBands.Count;
end;

function TCWSHelpLayoutData.GetLinkCount: Integer;
begin
  Result := FLinks.Count;
end;

function TCWSHelpLayoutData.GetTextLength: Integer;
begin
  Result := FText.Length;
end;

end.
