unit CWS.Help.Fmx.Canvas;

{ FMX implementation of the CWSHelp drawing interfaces.

  Text: both measuring and drawing use TTextLayout (the default layout class
  of the platform), cached per font, so measured widths match drawn text.

  Font metrics: FMX exposes no ascent/descent. The line height is the height
  of a TTextLayout for a reference string; the ascent is that height times an
  ascent ratio. On Windows the ratio comes from GDI text metrics
  (tmAscent / (tmAscent + tmDescent)) of the same face, elsewhere a typical
  ratio of 0.8 is used. Descent = height - ascent.

  Units: FMX works in logical pixels, so Scale = 1. FMX font sizes are in
  logical pixels, so points are converted with x 96/72. }

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes,
  System.Generics.Collections,
  {$IFDEF MSWINDOWS}Winapi.Windows,{$ENDIF}
  FMX.Graphics, FMX.TextLayout,
  CWS.Help.Core.Types, CWS.Help.Core.Canvas, CWS.Help.Core.Viewer;

type
  /// <summary>Image wrapping an FMX TBitmap (owned).</summary>
  TCWSHelpFmxImage = class(TInterfacedObject, ICWSHelpImage)
  private
    FBitmap: TBitmap;
    function GetWidth: Single;
    function GetHeight: Single;
  public
    /// <summary>Takes ownership of ABitmap.</summary>
    constructor Create(ABitmap: TBitmap);
    destructor Destroy; override;
    /// <summary>Loads an image; returns nil when the file cannot be decoded.</summary>
    class function FromFile(const AFileName: string): ICWSHelpImage; static;
    class function FromStream(AStream: TStream): ICWSHelpImage; static;
    property Bitmap: TBitmap read FBitmap;
  end;

  /// <summary>Resolves relative sources against BaseDirectory, accepts absolute
  /// paths and calls OnResolve first. Images are cached by source.</summary>
  TCWSHelpFmxImageProvider = class(TInterfacedObject, ICWSHelpImageProvider)
  private
    FOwner: TObject;
    FBaseDirectory: string;
    FOnResolve: TCWSHelpResolveImageEvent;
    FCache: TDictionary<string, ICWSHelpImage>;
    function Load(const ASource: string): ICWSHelpImage;
  public
    constructor Create(AOwner: TObject);
    destructor Destroy; override;
    function GetImage(const ASource: string): ICWSHelpImage;
    procedure ClearCache;
    property BaseDirectory: string read FBaseDirectory write FBaseDirectory;
    property OnResolve: TCWSHelpResolveImageEvent read FOnResolve write FOnResolve;
  end;

  /// <summary>ICWSHelpCanvas on an FMX TCanvas. Set Canvas before drawing
  /// (between BeginScene/EndScene); measuring works without it.</summary>
  TCWSHelpFmxCanvas = class(TInterfacedObject, ICWSHelpCanvas)
  private
    FCanvas: TCanvas;
    FMeasureLayouts: TObjectDictionary<string, TTextLayout>;
    FDrawLayouts: TObjectDictionary<string, TTextLayout>;
    FMetrics: TDictionary<string, TCWSHelpTextMetrics>;
    FClipStack: TList<TCanvasSaveState>;
    procedure SetCanvas(const AValue: TCanvas);
    procedure ConfigureLayout(ALayout: TTextLayout; const AFont: TCWSHelpFont;
      AWithStyle: Boolean);
    function MeasureLayout(const AFont: TCWSHelpFont): TTextLayout;
    function DrawLayout(const AFont: TCWSHelpFont): TTextLayout;
    function RawWidth(const AFont: TCWSHelpFont; const AText: string): Single;
    class function AscentRatio(const AFont: TCWSHelpFont): Single; static;
    procedure SetFill(AColor: TAlphaColor);
    procedure SetStroke(AColor: TAlphaColor; AWidth: Single);
  public
    constructor Create;
    destructor Destroy; override;
    function MeasureText(const AFont: TCWSHelpFont; const AText: string): TCWSHelpTextMetrics;
    function GetFontMetrics(const AFont: TCWSHelpFont): TCWSHelpTextMetrics;
    procedure DrawText(const AFont: TCWSHelpFont; const AText: string; const APoint: TPointF);
    procedure FillRect(const ARect: TRectF; AColor: TAlphaColor);
    procedure FillRoundRect(const ARect: TRectF; ARadius: Single; AColor: TAlphaColor);
    procedure DrawRect(const ARect: TRectF; AColor: TAlphaColor; AWidth: Single);
    procedure DrawRoundRect(const ARect: TRectF; ARadius: Single; AColor: TAlphaColor; AWidth: Single);
    procedure DrawLine(const AFrom, ATo: TPointF; AColor: TAlphaColor; AWidth: Single);
    procedure DrawImage(const AImage: ICWSHelpImage; const ADest: TRectF);
    procedure PushClip(const ARect: TRectF);
    procedure PopClip;
    function GetScale: Single;
    /// <summary>Target canvas for drawing; nil outside of painting.</summary>
    property Canvas: TCanvas read FCanvas write SetCanvas;
  end;

implementation

uses
  System.IOUtils, System.NetEncoding, System.Math, System.Character,
  FMX.Types;

const
  PointToPx = 96 / 72;
  DefaultAscentRatio = 0.8;
  ReferenceText = 'Hxgj';
  UnlimitedSize = 100000;

{ TCWSHelpFmxImage }

constructor TCWSHelpFmxImage.Create(ABitmap: TBitmap);
begin
  inherited Create;
  FBitmap := ABitmap;
end;

destructor TCWSHelpFmxImage.Destroy;
begin
  FBitmap.Free;
  inherited;
end;

class function TCWSHelpFmxImage.FromFile(const AFileName: string): ICWSHelpImage;
var
  LStream: TFileStream;
begin
  Result := nil;
  if not TFile.Exists(AFileName) then
    Exit;
  try
    LStream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyWrite);
  except
    on EStreamError do
      Exit;
  end;
  try
    Result := FromStream(LStream);
  finally
    LStream.Free;
  end;
end;

class function TCWSHelpFmxImage.FromStream(AStream: TStream): ICWSHelpImage;
var
  LBitmap: TBitmap;
begin
  Result := nil;
  LBitmap := TBitmap.Create;
  try
    LBitmap.LoadFromStream(AStream);
    if LBitmap.IsEmpty then
      raise EBitmapLoadingFailed.Create('Empty image');
  except
    LBitmap.Free;
    Exit;
  end;
  Result := TCWSHelpFmxImage.Create(LBitmap);
end;

function TCWSHelpFmxImage.GetWidth: Single;
begin
  Result := FBitmap.Width / FBitmap.BitmapScale;
end;

function TCWSHelpFmxImage.GetHeight: Single;
begin
  Result := FBitmap.Height / FBitmap.BitmapScale;
end;

{ TCWSHelpFmxImageProvider }

constructor TCWSHelpFmxImageProvider.Create(AOwner: TObject);
begin
  inherited Create;
  FOwner := AOwner;
  FCache := TDictionary<string, ICWSHelpImage>.Create;
end;

destructor TCWSHelpFmxImageProvider.Destroy;
begin
  FCache.Free;
  inherited;
end;

procedure TCWSHelpFmxImageProvider.ClearCache;
begin
  FCache.Clear;
end;

function TCWSHelpFmxImageProvider.GetImage(const ASource: string): ICWSHelpImage;
begin
  if not FCache.TryGetValue(ASource, Result) then
  begin
    Result := Load(ASource);
    FCache.AddOrSetValue(ASource, Result);
  end;
end;

function TCWSHelpFmxImageProvider.Load(const ASource: string): ICWSHelpImage;
const
  // "file:///C:/x" -> "C:/x", but "file:///Users/x" -> "/Users/x"
  FileUrlPrefix = {$IFDEF MSWINDOWS}'file:///'{$ELSE}'file://'{$ENDIF};
var
  LFileName: string;
  LStream: TStream;
  LBase, LCandidate: string;
begin
  Result := nil;
  if ASource = '' then
    Exit;
  LFileName := '';
  LStream := nil;
  if Assigned(FOnResolve) then
  begin
    try
      FOnResolve(FOwner, ASource, LFileName, LStream);
      if LStream <> nil then
        Result := TCWSHelpFmxImage.FromStream(LStream);
    finally
      LStream.Free;
    end;
    if Result <> nil then
      Exit;
  end;
  if LFileName = '' then
    LFileName := ASource;
  if LFileName.StartsWith(FileUrlPrefix, True) then
    LFileName := LFileName.Substring(Length(FileUrlPrefix));
  LBase := FBaseDirectory;
  if LBase = '' then
    LBase := ExtractFilePath(ParamStr(0));
  for LCandidate in [LFileName, TNetEncoding.URL.Decode(LFileName)] do
  begin
    LFileName := LCandidate.Replace('/', PathDelim).Replace('\', PathDelim);
    if not TPath.IsPathRooted(LFileName) then
      LFileName := TPath.Combine(LBase, LFileName);
    Result := TCWSHelpFmxImage.FromFile(LFileName);
    if Result <> nil then
      Exit;
  end;
end;

{ TCWSHelpFmxCanvas }

constructor TCWSHelpFmxCanvas.Create;
begin
  inherited Create;
  FMeasureLayouts := TObjectDictionary<string, TTextLayout>.Create([doOwnsValues]);
  FDrawLayouts := TObjectDictionary<string, TTextLayout>.Create([doOwnsValues]);
  FMetrics := TDictionary<string, TCWSHelpTextMetrics>.Create;
  FClipStack := TList<TCanvasSaveState>.Create;
end;

destructor TCWSHelpFmxCanvas.Destroy;
begin
  FClipStack.Free;
  FMetrics.Free;
  FDrawLayouts.Free;
  FMeasureLayouts.Free;
  inherited;
end;

procedure TCWSHelpFmxCanvas.SetCanvas(const AValue: TCanvas);
begin
  if AValue <> FCanvas then
  begin
    FCanvas := AValue;
    FClipStack.Clear;
  end;
end;

procedure TCWSHelpFmxCanvas.ConfigureLayout(ALayout: TTextLayout; const AFont: TCWSHelpFont;
  AWithStyle: Boolean);
var
  LStyle: TFontStyles;
begin
  LStyle := [];
  if hfsBold in AFont.Styles then
    Include(LStyle, TFontStyle.fsBold);
  if hfsItalic in AFont.Styles then
    Include(LStyle, TFontStyle.fsItalic);
  if AWithStyle then
  begin
    if hfsUnderline in AFont.Styles then
      Include(LStyle, TFontStyle.fsUnderline);
    if hfsStrikeOut in AFont.Styles then
      Include(LStyle, TFontStyle.fsStrikeOut);
  end;
  ALayout.BeginUpdate;
  try
    ALayout.Font.Family := AFont.Family;
    ALayout.Font.Size := AFont.Size * PointToPx;
    ALayout.Font.Style := LStyle;
    ALayout.WordWrap := False;
    ALayout.Trimming := TTextTrimming.None;
    ALayout.HorizontalAlign := TTextAlign.Leading;
    ALayout.VerticalAlign := TTextAlign.Leading;
    ALayout.Padding.Rect := TRectF.Empty;
    ALayout.MaxSize := PointF(UnlimitedSize, UnlimitedSize);
    ALayout.Opacity := 1;
    ALayout.Color := AFont.Color;
  finally
    ALayout.EndUpdate;
  end;
end;

function TCWSHelpFmxCanvas.MeasureLayout(const AFont: TCWSHelpFont): TTextLayout;
var
  LKey: string;
begin
  LKey := AFont.MetricsKey;
  if not FMeasureLayouts.TryGetValue(LKey, Result) then
  begin
    Result := TTextLayoutManager.DefaultTextLayout.Create(TCanvasManager.MeasureCanvas);
    ConfigureLayout(Result, AFont, False);
    FMeasureLayouts.Add(LKey, Result);
  end;
end;

function TCWSHelpFmxCanvas.DrawLayout(const AFont: TCWSHelpFont): TTextLayout;
var
  LKey: string;
begin
  LKey := AFont.MetricsKey + '|' +
    IntToStr(Ord(hfsUnderline in AFont.Styles)) + IntToStr(Ord(hfsStrikeOut in AFont.Styles)) +
    IntToHex(AFont.Color, 8);
  if not FDrawLayouts.TryGetValue(LKey, Result) then
  begin
    Result := TTextLayoutManager.DefaultTextLayout.Create(TCanvasManager.MeasureCanvas);
    ConfigureLayout(Result, AFont, True);
    FDrawLayouts.Add(LKey, Result);
  end;
end;

function TCWSHelpFmxCanvas.RawWidth(const AFont: TCWSHelpFont; const AText: string): Single;
var
  LLayout: TTextLayout;
begin
  LLayout := MeasureLayout(AFont);
  LLayout.Text := AText;
  Result := LLayout.TextWidth;
end;

class function TCWSHelpFmxCanvas.AscentRatio(const AFont: TCWSHelpFont): Single;
{$IFDEF MSWINDOWS}
var
  LDC: HDC;
  LFont, LOld: HFONT;
  LMetric: TTextMetric;
begin
  Result := DefaultAscentRatio;
  LDC := GetDC(0);
  try
    LFont := CreateFont(-100, 0, 0, 0, IfThen(hfsBold in AFont.Styles, FW_BOLD, FW_NORMAL),
      Ord(hfsItalic in AFont.Styles), 0, 0, DEFAULT_CHARSET, OUT_DEFAULT_PRECIS,
      CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY, DEFAULT_PITCH, PChar(AFont.Family));
    if LFont <> 0 then
    try
      LOld := SelectObject(LDC, LFont);
      try
        if GetTextMetrics(LDC, LMetric) and (LMetric.tmAscent + LMetric.tmDescent > 0) then
          Result := LMetric.tmAscent / (LMetric.tmAscent + LMetric.tmDescent);
      finally
        SelectObject(LDC, LOld);
      end;
    finally
      DeleteObject(LFont);
    end;
  finally
    ReleaseDC(0, LDC);
  end;
end;
{$ELSE}
begin
  Result := DefaultAscentRatio;
end;
{$ENDIF}

function TCWSHelpFmxCanvas.GetFontMetrics(const AFont: TCWSHelpFont): TCWSHelpTextMetrics;
var
  LKey: string;
  LLayout: TTextLayout;
  LHeight, LAscent: Single;
begin
  LKey := AFont.MetricsKey;
  if FMetrics.TryGetValue(LKey, Result) then
    Exit;
  LLayout := MeasureLayout(AFont);
  LLayout.Text := ReferenceText;
  LHeight := LLayout.TextHeight;
  LAscent := LHeight * AscentRatio(AFont);
  Result := TCWSHelpTextMetrics.Create(0, LAscent, LHeight - LAscent);
  FMetrics.Add(LKey, Result);
end;

function TCWSHelpFmxCanvas.MeasureText(const AFont: TCWSHelpFont;
  const AText: string): TCWSHelpTextMetrics;
var
  LWidth: Single;
begin
  Result := GetFontMetrics(AFont);
  if AText = '' then
  begin
    Result.Width := 0;
    Exit;
  end;
  if AText[Length(AText)].IsWhiteSpace then
    // Text layouts ignore trailing white space: measure against a sentinel.
    LWidth := RawWidth(AFont, AText + '|') - RawWidth(AFont, '|')
  else
    LWidth := RawWidth(AFont, AText);
  Result.Width := LWidth;
end;

procedure TCWSHelpFmxCanvas.DrawText(const AFont: TCWSHelpFont; const AText: string;
  const APoint: TPointF);
var
  LLayout: TTextLayout;
begin
  if (FCanvas = nil) or (AText = '') then
    Exit;
  LLayout := DrawLayout(AFont);
  LLayout.BeginUpdate;
  try
    LLayout.Text := AText;
    LLayout.TopLeft := APoint;
  finally
    LLayout.EndUpdate;
  end;
  LLayout.RenderLayout(FCanvas);
end;

procedure TCWSHelpFmxCanvas.SetFill(AColor: TAlphaColor);
begin
  FCanvas.Fill.Kind := TBrushKind.Solid;
  FCanvas.Fill.Color := AColor;
end;

procedure TCWSHelpFmxCanvas.SetStroke(AColor: TAlphaColor; AWidth: Single);
begin
  FCanvas.Stroke.Kind := TBrushKind.Solid;
  FCanvas.Stroke.Dash := TStrokeDash.Solid;
  FCanvas.Stroke.Color := AColor;
  FCanvas.Stroke.Thickness := AWidth;
end;

procedure TCWSHelpFmxCanvas.FillRect(const ARect: TRectF; AColor: TAlphaColor);
begin
  if (FCanvas = nil) or CWSHelpIsNullColor(AColor) then
    Exit;
  SetFill(AColor);
  FCanvas.FillRect(ARect, 0, 0, [], 1);
end;

procedure TCWSHelpFmxCanvas.FillRoundRect(const ARect: TRectF; ARadius: Single;
  AColor: TAlphaColor);
begin
  if (FCanvas = nil) or CWSHelpIsNullColor(AColor) then
    Exit;
  SetFill(AColor);
  FCanvas.FillRect(ARect, ARadius, ARadius, AllCorners, 1);
end;

procedure TCWSHelpFmxCanvas.DrawRect(const ARect: TRectF; AColor: TAlphaColor; AWidth: Single);
begin
  if (FCanvas = nil) or CWSHelpIsNullColor(AColor) or (AWidth <= 0) then
    Exit;
  SetStroke(AColor, AWidth);
  FCanvas.DrawRect(ARect, 0, 0, [], 1);
end;

procedure TCWSHelpFmxCanvas.DrawRoundRect(const ARect: TRectF; ARadius: Single;
  AColor: TAlphaColor; AWidth: Single);
begin
  if (FCanvas = nil) or CWSHelpIsNullColor(AColor) or (AWidth <= 0) then
    Exit;
  SetStroke(AColor, AWidth);
  FCanvas.DrawRect(ARect, ARadius, ARadius, AllCorners, 1);
end;

procedure TCWSHelpFmxCanvas.DrawLine(const AFrom, ATo: TPointF; AColor: TAlphaColor;
  AWidth: Single);
begin
  if (FCanvas = nil) or CWSHelpIsNullColor(AColor) or (AWidth <= 0) then
    Exit;
  SetStroke(AColor, AWidth);
  FCanvas.DrawLine(AFrom, ATo, 1);
end;

procedure TCWSHelpFmxCanvas.DrawImage(const AImage: ICWSHelpImage; const ADest: TRectF);
var
  LBitmap: TBitmap;
begin
  if (FCanvas = nil) or not (AImage is TCWSHelpFmxImage) then
    Exit;
  LBitmap := (AImage as TCWSHelpFmxImage).Bitmap;
  FCanvas.DrawBitmap(LBitmap, TRectF.Create(0, 0, LBitmap.Width, LBitmap.Height), ADest, 1);
end;

procedure TCWSHelpFmxCanvas.PushClip(const ARect: TRectF);
begin
  if FCanvas = nil then
    Exit;
  FClipStack.Add(FCanvas.SaveState);
  FCanvas.IntersectClipRect(ARect);
end;

procedure TCWSHelpFmxCanvas.PopClip;
begin
  if (FCanvas = nil) or (FClipStack.Count = 0) then
    Exit;
  FCanvas.RestoreState(FClipStack.Last);
  FClipStack.Delete(FClipStack.Count - 1);
end;

function TCWSHelpFmxCanvas.GetScale: Single;
begin
  Result := 1;
end;

end.
