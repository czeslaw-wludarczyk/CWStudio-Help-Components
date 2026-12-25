unit CWS.Help.Vcl.Canvas;

{ VCL adapters of the CWSHelp drawing interfaces.

  * TCWSHelpD2DCanvas - Direct2D + DirectWrite implementation. Measuring and
    drawing both use DirectWrite so they always match. The render target is
    set to 96 * Scale DPI, hence all coordinates stay logical pixels.
  * TCWSHelpGdiCanvas - GDI fallback (no anti-aliased shapes).
  * TCWSHelpVclImage  - image wrapper around TWICImage (PNG, JPG, GIF, BMP ...).
  * TCWSHelpVclImageProvider - resolves image sources against a base
    directory with an event hook and a cache. }

interface

uses
  System.SysUtils, System.Classes, System.Types, System.UITypes,
  System.Generics.Collections,
  Winapi.Windows, Winapi.D2D1,
  Vcl.Graphics,
  CWS.Help.Core.Types, CWS.Help.Core.Canvas, CWS.Help.Core.Viewer;

type
  /// <summary>Selects the rendering back end of the viewer.</summary>
  TCWSHelpRenderMode = (hrmAuto, hrmDirect2D, hrmGDI);

  /// <summary>Image backed by a TWICImage. Owns the WIC image.</summary>
  TCWSHelpVclImage = class(TInterfacedObject, ICWSHelpImage)
  private
    FImage: TWICImage;
    FBitmap: ID2D1Bitmap;
    FBitmapTarget: ID2D1RenderTarget;
    function GetWidth: Single;
    function GetHeight: Single;
  public
    /// <summary>Takes ownership of AImage.</summary>
    constructor Create(AImage: TWICImage);
    destructor Destroy; override;
    /// <summary>Loads an image; returns nil when the file cannot be decoded.</summary>
    class function FromFile(const AFileName: string): ICWSHelpImage; static;
    class function FromStream(AStream: TStream): ICWSHelpImage; static;
    /// <summary>Direct2D bitmap for ATarget (cached per render target).</summary>
    function D2DBitmap(const ATarget: ID2D1RenderTarget): ID2D1Bitmap;
    property Image: TWICImage read FImage;
  end;

  /// <summary>Resolves relative sources against BaseDirectory, accepts absolute
  /// paths and calls OnResolve first. Images are cached by source.</summary>
  TCWSHelpVclImageProvider = class(TInterfacedObject, ICWSHelpImageProvider)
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

  /// <summary>Common base of the VCL canvases. A canvas is created for one
  /// scale factor (device pixels per logical pixel); create a new one when the
  /// scale changes.</summary>
  TCWSHelpVclCanvas = class abstract(TInterfacedObject, ICWSHelpCanvas)
  private
    FScale: Single;
  public
    constructor Create(AScale: Single);
    function MeasureText(const AFont: TCWSHelpFont; const AText: string): TCWSHelpTextMetrics; virtual; abstract;
    function GetFontMetrics(const AFont: TCWSHelpFont): TCWSHelpTextMetrics; virtual; abstract;
    procedure DrawText(const AFont: TCWSHelpFont; const AText: string; const APoint: TPointF); virtual; abstract;
    procedure FillRect(const ARect: TRectF; AColor: TAlphaColor); virtual; abstract;
    procedure FillRoundRect(const ARect: TRectF; ARadius: Single; AColor: TAlphaColor); virtual; abstract;
    procedure DrawRect(const ARect: TRectF; AColor: TAlphaColor; AWidth: Single); virtual; abstract;
    procedure DrawRoundRect(const ARect: TRectF; ARadius: Single; AColor: TAlphaColor;
      AWidth: Single); virtual; abstract;
    procedure DrawLine(const AFrom, ATo: TPointF; AColor: TAlphaColor; AWidth: Single); virtual; abstract;
    procedure DrawImage(const AImage: ICWSHelpImage; const ADest: TRectF); virtual; abstract;
    procedure PushClip(const ARect: TRectF); virtual; abstract;
    procedure PopClip; virtual; abstract;
    function GetScale: Single;
    property Scale: Single read GetScale;
  end;

  /// <summary>Direct2D / DirectWrite canvas.</summary>
  TCWSHelpD2DCanvas = class(TCWSHelpVclCanvas)
  private
    FDWrite: IDWriteFactory;
    FTarget: ID2D1RenderTarget;
    FBrush: ID2D1SolidColorBrush;
    FFormats: TDictionary<string, IDWriteTextFormat>;
    FLayouts: TDictionary<string, IDWriteTextLayout>;
    FMetrics: TDictionary<string, TCWSHelpTextMetrics>;
    function GetFormat(const AFont: TCWSHelpFont): IDWriteTextFormat;
    function CreateLayout(const AFont: TCWSHelpFont; const AText: string;
      AWithLines: Boolean): IDWriteTextLayout;
    function UseBrush(AColor: TAlphaColor): ID2D1SolidColorBrush;
  public
    constructor Create(AScale: Single);
    destructor Destroy; override;
    /// <summary>True when Direct2D and DirectWrite can be used.</summary>
    class function IsAvailable: Boolean; static;
    /// <summary>Binds the canvas to a render target for drawing (between
    /// BeginDraw/EndDraw of the target) and sets its DPI from Scale.</summary>
    procedure Attach(const ATarget: ID2D1RenderTarget);
    procedure Detach;
    function MeasureText(const AFont: TCWSHelpFont; const AText: string): TCWSHelpTextMetrics; override;
    function GetFontMetrics(const AFont: TCWSHelpFont): TCWSHelpTextMetrics; override;
    procedure DrawText(const AFont: TCWSHelpFont; const AText: string; const APoint: TPointF); override;
    procedure FillRect(const ARect: TRectF; AColor: TAlphaColor); override;
    procedure FillRoundRect(const ARect: TRectF; ARadius: Single; AColor: TAlphaColor); override;
    procedure DrawRect(const ARect: TRectF; AColor: TAlphaColor; AWidth: Single); override;
    procedure DrawRoundRect(const ARect: TRectF; ARadius: Single; AColor: TAlphaColor;
      AWidth: Single); override;
    procedure DrawLine(const AFrom, ATo: TPointF; AColor: TAlphaColor; AWidth: Single); override;
    procedure DrawImage(const AImage: ICWSHelpImage; const ADest: TRectF); override;
    procedure PushClip(const ARect: TRectF); override;
    procedure PopClip; override;
  end;

  /// <summary>GDI canvas (fallback). Draws on a device context.</summary>
  TCWSHelpGdiCanvas = class(TCWSHelpVclCanvas)
  private
    FDC: HDC;
    FMeasureDC: HDC;
    FPixelDC: HDC;
    FPixelBitmap: HBITMAP;
    FPixelBits: PCardinal;
    FFonts: TDictionary<string, HFONT>;
    FMetrics: TDictionary<string, TCWSHelpTextMetrics>;
    FVclCanvas: TCanvas;
    function SelectFont(const AFont: TCWSHelpFont): HFONT;
    function ToPixels(const ARect: TRectF): TRect;
    procedure BlendRect(const ARect: TRect; AColor: TAlphaColor);
    procedure SolidRect(const ARect: TRect; AColor: TAlphaColor);
  public
    constructor Create(AScale: Single);
    destructor Destroy; override;
    /// <summary>Binds the canvas to a device context for drawing.</summary>
    procedure Attach(ADC: HDC);
    procedure Detach;
    function MeasureText(const AFont: TCWSHelpFont; const AText: string): TCWSHelpTextMetrics; override;
    function GetFontMetrics(const AFont: TCWSHelpFont): TCWSHelpTextMetrics; override;
    procedure DrawText(const AFont: TCWSHelpFont; const AText: string; const APoint: TPointF); override;
    procedure FillRect(const ARect: TRectF; AColor: TAlphaColor); override;
    procedure FillRoundRect(const ARect: TRectF; ARadius: Single; AColor: TAlphaColor); override;
    procedure DrawRect(const ARect: TRectF; AColor: TAlphaColor; AWidth: Single); override;
    procedure DrawRoundRect(const ARect: TRectF; ARadius: Single; AColor: TAlphaColor;
      AWidth: Single); override;
    procedure DrawLine(const AFrom, ATo: TPointF; AColor: TAlphaColor; AWidth: Single); override;
    procedure DrawImage(const AImage: ICWSHelpImage; const ADest: TRectF); override;
    procedure PushClip(const ARect: TRectF); override;
    procedure PopClip; override;
  end;

/// <summary>Converts TAlphaColor to a VCL TColor (alpha is dropped).</summary>
function CWSHelpAlphaToColor(AColor: TAlphaColor): TColor;
/// <summary>Converts a VCL TColor (RGB or system colour) to an opaque TAlphaColor.</summary>
function CWSHelpColorToAlpha(AColor: TColor): TAlphaColor;
/// <summary>AColor over ABackground with AOpacity (0..1).</summary>
function CWSHelpBlend(AColor, ABackground: TColor; AOpacity: Single): TColor;
/// <summary>True for a colour that needs light text on it.</summary>
function CWSHelpIsDarkColor(AColor: TColor): Boolean;

implementation

uses
  System.Math, System.IOUtils, System.NetEncoding,
  Winapi.Wincodec, Winapi.DxgiFormat, Winapi.ActiveX,
  Vcl.Direct2D;

const
  PointsToDips = 96 / 72;
  MaxCachedLayouts = 2000;

function CWSHelpAlphaToColor(AColor: TAlphaColor): TColor;
begin
  Result := TColor(RGB(TAlphaColorRec(AColor).R, TAlphaColorRec(AColor).G,
    TAlphaColorRec(AColor).B));
end;

function CWSHelpColorToAlpha(AColor: TColor): TAlphaColor;
var
  LRgb: Cardinal;
begin
  LRgb := Cardinal(ColorToRGB(AColor));
  TAlphaColorRec(Result).R := GetRValue(LRgb);
  TAlphaColorRec(Result).G := GetGValue(LRgb);
  TAlphaColorRec(Result).B := GetBValue(LRgb);
  TAlphaColorRec(Result).A := 255;
end;

function CWSHelpBlend(AColor, ABackground: TColor; AOpacity: Single): TColor;
var
  LFore, LBack: Cardinal;

  function Mix(AFore, ABack: Byte): Byte;
  begin
    Result := Round(ABack + (AFore - ABack) * AOpacity);
  end;

begin
  LFore := ColorToRGB(AColor);
  LBack := ColorToRGB(ABackground);
  Result := TColor(RGB(Mix(GetRValue(LFore), GetRValue(LBack)),
    Mix(GetGValue(LFore), GetGValue(LBack)), Mix(GetBValue(LFore), GetBValue(LBack))));
end;

function CWSHelpIsDarkColor(AColor: TColor): Boolean;
var
  LRgb: Cardinal;
begin
  LRgb := ColorToRGB(AColor);
  Result := GetRValue(LRgb) * 0.299 + GetGValue(LRgb) * 0.587 + GetBValue(LRgb) * 0.114 < 127.5;
end;

function FontKey(const AFont: TCWSHelpFont): string;
begin
  Result := AFont.MetricsKey;
end;

{ TCWSHelpVclImage }

constructor TCWSHelpVclImage.Create(AImage: TWICImage);
begin
  inherited Create;
  FImage := AImage;
end;

destructor TCWSHelpVclImage.Destroy;
begin
  FBitmap := nil;
  FBitmapTarget := nil;
  FImage.Free;
  inherited;
end;

class function TCWSHelpVclImage.FromFile(const AFileName: string): ICWSHelpImage;
var
  LImage: TWICImage;
begin
  Result := nil;
  if not TFile.Exists(AFileName) then
    Exit;
  LImage := TWICImage.Create;
  try
    LImage.LoadFromFile(AFileName);
    if LImage.Empty then
      raise EInvalidGraphic.Create('Empty image');
  except
    LImage.Free;
    Exit;
  end;
  Result := TCWSHelpVclImage.Create(LImage);
end;

class function TCWSHelpVclImage.FromStream(AStream: TStream): ICWSHelpImage;
var
  LImage: TWICImage;
begin
  Result := nil;
  LImage := TWICImage.Create;
  try
    LImage.LoadFromStream(AStream);
    if LImage.Empty then
      raise EInvalidGraphic.Create('Empty image');
  except
    LImage.Free;
    Exit;
  end;
  Result := TCWSHelpVclImage.Create(LImage);
end;

function TCWSHelpVclImage.GetWidth: Single;
begin
  Result := FImage.Width;
end;

function TCWSHelpVclImage.GetHeight: Single;
begin
  Result := FImage.Height;
end;

function TCWSHelpVclImage.D2DBitmap(const ATarget: ID2D1RenderTarget): ID2D1Bitmap;
var
  LConverter: IWICFormatConverter;
begin
  if (FBitmap <> nil) and (FBitmapTarget = ATarget) then
    Exit(FBitmap);
  FBitmap := nil;
  FBitmapTarget := nil;
  Result := nil;
  if FImage.Handle = nil then
    Exit;
  if Failed(TWICImage.ImagingFactory.CreateFormatConverter(LConverter)) then
    Exit;
  if Failed(LConverter.Initialize(FImage.Handle, GUID_WICPixelFormat32bppPBGRA,
    WICBitmapDitherTypeNone, nil, 0, WICBitmapPaletteTypeCustom)) then
    Exit;
  if Failed(ATarget.CreateBitmapFromWicBitmap(LConverter, nil, FBitmap)) then
  begin
    FBitmap := nil;
    Exit;
  end;
  FBitmapTarget := ATarget;
  Result := FBitmap;
end;

{ TCWSHelpVclImageProvider }

constructor TCWSHelpVclImageProvider.Create(AOwner: TObject);
begin
  inherited Create;
  FOwner := AOwner;
  FCache := TDictionary<string, ICWSHelpImage>.Create;
end;

destructor TCWSHelpVclImageProvider.Destroy;
begin
  FCache.Free;
  inherited;
end;

procedure TCWSHelpVclImageProvider.ClearCache;
begin
  FCache.Clear;
end;

function TCWSHelpVclImageProvider.GetImage(const ASource: string): ICWSHelpImage;
begin
  if not FCache.TryGetValue(ASource, Result) then
  begin
    Result := Load(ASource);
    FCache.AddOrSetValue(ASource, Result);
  end;
end;

function TCWSHelpVclImageProvider.Load(const ASource: string): ICWSHelpImage;
var
  LFileName: string;
  LStream: TStream;
  LBase, LPath, LDecoded: string;
  LCandidates: TArray<string>;
  LCandidate: string;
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
        Result := TCWSHelpVclImage.FromStream(LStream);
    finally
      LStream.Free;
    end;
    if Result <> nil then
      Exit;
  end;
  if LFileName = '' then
    LFileName := ASource;
  if LFileName.StartsWith('file:///', True) then
    LFileName := Copy(LFileName, 9, MaxInt);
  LPath := LFileName.Replace('/', PathDelim);
  LDecoded := TNetEncoding.URL.Decode(LFileName).Replace('/', PathDelim);
  LBase := FBaseDirectory;
  if LBase = '' then
    LBase := ExtractFilePath(ParamStr(0));
  if TPath.IsPathRooted(LPath) and (Pos(':', LPath) = 2) then
    LCandidates := [LPath, LDecoded]
  else
    LCandidates := [TPath.Combine(LBase, LPath), TPath.Combine(LBase, LDecoded)];
  for LCandidate in LCandidates do
  begin
    Result := TCWSHelpVclImage.FromFile(LCandidate);
    if Result <> nil then
      Exit;
  end;
end;

{ TCWSHelpVclCanvas }

constructor TCWSHelpVclCanvas.Create(AScale: Single);
begin
  inherited Create;
  FScale := Max(0.1, AScale);
end;

function TCWSHelpVclCanvas.GetScale: Single;
begin
  Result := FScale;
end;

{ Helpers for Direct2D }

function D2DColor(AColor: TAlphaColor): TD2D1ColorF;
begin
  Result.r := TAlphaColorRec(AColor).R / 255;
  Result.g := TAlphaColorRec(AColor).G / 255;
  Result.b := TAlphaColorRec(AColor).B / 255;
  Result.a := TAlphaColorRec(AColor).A / 255;
end;

function D2DRect(const ARect: TRectF): TD2D1RectF;
begin
  Result.left := ARect.Left;
  Result.top := ARect.Top;
  Result.right := ARect.Right;
  Result.bottom := ARect.Bottom;
end;

var
  GD2DAvailable: Integer = -1;

{ TCWSHelpD2DCanvas }

class function TCWSHelpD2DCanvas.IsAvailable: Boolean;
begin
  if GD2DAvailable < 0 then
  begin
    GD2DAvailable := 0;
    try
      if TDirect2DCanvas.Supported and (DWriteFactory <> nil) and (D2DFactory <> nil) then
        GD2DAvailable := 1;
    except
      GD2DAvailable := 0;
    end;
  end;
  Result := GD2DAvailable = 1;
end;

constructor TCWSHelpD2DCanvas.Create(AScale: Single);
begin
  inherited Create(AScale);
  FDWrite := DWriteFactory;
  FFormats := TDictionary<string, IDWriteTextFormat>.Create;
  FLayouts := TDictionary<string, IDWriteTextLayout>.Create;
  FMetrics := TDictionary<string, TCWSHelpTextMetrics>.Create;
end;

destructor TCWSHelpD2DCanvas.Destroy;
begin
  Detach;
  FMetrics.Free;
  FLayouts.Free;
  FFormats.Free;
  FDWrite := nil;
  inherited;
end;

procedure TCWSHelpD2DCanvas.Attach(const ATarget: ID2D1RenderTarget);
begin
  if FTarget <> ATarget then
  begin
    FBrush := nil;
    FTarget := ATarget;
    FTarget.CreateSolidColorBrush(D2DColor(TAlphaColors.Black), nil, FBrush);
  end;
  FTarget.SetDpi(96 * Scale, 96 * Scale);
end;

procedure TCWSHelpD2DCanvas.Detach;
begin
  FBrush := nil;
  FTarget := nil;
end;

function TCWSHelpD2DCanvas.UseBrush(AColor: TAlphaColor): ID2D1SolidColorBrush;
begin
  FBrush.SetColor(D2DColor(AColor));
  Result := FBrush;
end;

function TCWSHelpD2DCanvas.GetFormat(const AFont: TCWSHelpFont): IDWriteTextFormat;
var
  LKey: string;
  LWeight: DWRITE_FONT_WEIGHT;
  LStyle: DWRITE_FONT_STYLE;
begin
  LKey := FontKey(AFont);
  if FFormats.TryGetValue(LKey, Result) then
    Exit;
  if hfsBold in AFont.Styles then
    LWeight := DWRITE_FONT_WEIGHT_BOLD
  else
    LWeight := DWRITE_FONT_WEIGHT_NORMAL;
  if hfsItalic in AFont.Styles then
    LStyle := DWRITE_FONT_STYLE_ITALIC
  else
    LStyle := DWRITE_FONT_STYLE_NORMAL;
  if Failed(FDWrite.CreateTextFormat(PWideChar(AFont.Family), nil, LWeight, LStyle,
    DWRITE_FONT_STRETCH_NORMAL, AFont.Size * PointsToDips, 'en-us', Result)) then
    raise EInvalidOperation.Create('DirectWrite: cannot create text format');
  Result.SetWordWrapping(DWRITE_WORD_WRAPPING_NO_WRAP);
  FFormats.Add(LKey, Result);
end;

function TCWSHelpD2DCanvas.CreateLayout(const AFont: TCWSHelpFont; const AText: string;
  AWithLines: Boolean): IDWriteTextLayout;
var
  LRange: TDWriteTextRange;
begin
  if Failed(FDWrite.CreateTextLayout(PWideChar(AText), Length(AText), GetFormat(AFont),
    100000, 100000, Result)) then
    raise EInvalidOperation.Create('DirectWrite: cannot create text layout');
  if AWithLines and (AText <> '') then
  begin
    LRange.startPosition := 0;
    LRange.length := Length(AText);
    if hfsUnderline in AFont.Styles then
      Result.SetUnderline(True, LRange);
    if hfsStrikeOut in AFont.Styles then
      Result.SetStrikethrough(True, LRange);
  end;
end;

function TCWSHelpD2DCanvas.GetFontMetrics(const AFont: TCWSHelpFont): TCWSHelpTextMetrics;
var
  LKey: string;
  LLayout: IDWriteTextLayout;
  LLine: TDwriteLineMetrics;
  LCount: Cardinal;
begin
  LKey := FontKey(AFont);
  if FMetrics.TryGetValue(LKey, Result) then
    Exit;
  LLayout := CreateLayout(AFont, 'Hg', False);
  LCount := 0;
  LLine := Default(TDwriteLineMetrics);
  LLayout.GetLineMetrics(@LLine, 1, LCount);
  Result := TCWSHelpTextMetrics.Create(0, LLine.baseline, LLine.height - LLine.baseline);
  FMetrics.Add(LKey, Result);
end;

function TCWSHelpD2DCanvas.MeasureText(const AFont: TCWSHelpFont;
  const AText: string): TCWSHelpTextMetrics;
var
  LLayout: IDWriteTextLayout;
  LText: TDwriteTextMetrics;
begin
  Result := GetFontMetrics(AFont);
  if AText = '' then
    Exit;
  LLayout := CreateLayout(AFont, AText, False);
  LText := Default(TDwriteTextMetrics);
  LLayout.GetMetrics(LText);
  Result.Width := LText.widthIncludingTrailingWhitespace;
end;

procedure TCWSHelpD2DCanvas.DrawText(const AFont: TCWSHelpFont; const AText: string;
  const APoint: TPointF);
var
  LKey: string;
  LLayout: IDWriteTextLayout;
begin
  if (AText = '') or (FTarget = nil) or (TAlphaColorRec(AFont.Color).A = 0) then
    Exit;
  LKey := FontKey(AFont) + Chr(Ord('0') + Byte(hfsUnderline in AFont.Styles) +
    2 * Byte(hfsStrikeOut in AFont.Styles)) + AText;
  if not FLayouts.TryGetValue(LKey, LLayout) then
  begin
    if FLayouts.Count >= MaxCachedLayouts then
      FLayouts.Clear;
    LLayout := CreateLayout(AFont, AText, True);
    FLayouts.Add(LKey, LLayout);
  end;
  FTarget.DrawTextLayout(D2D1PointF(APoint.X, APoint.Y), LLayout, UseBrush(AFont.Color),
    D2D1_DRAW_TEXT_OPTIONS_NO_SNAP);
end;

procedure TCWSHelpD2DCanvas.FillRect(const ARect: TRectF; AColor: TAlphaColor);
begin
  if (FTarget <> nil) and (TAlphaColorRec(AColor).A > 0) then
    FTarget.FillRectangle(D2DRect(ARect), UseBrush(AColor));
end;

procedure TCWSHelpD2DCanvas.FillRoundRect(const ARect: TRectF; ARadius: Single;
  AColor: TAlphaColor);
begin
  if (FTarget = nil) or (TAlphaColorRec(AColor).A = 0) then
    Exit;
  if ARadius <= 0 then
    FillRect(ARect, AColor)
  else
    FTarget.FillRoundedRectangle(D2D1RoundedRect(D2DRect(ARect), ARadius, ARadius),
      UseBrush(AColor));
end;

procedure TCWSHelpD2DCanvas.DrawRect(const ARect: TRectF; AColor: TAlphaColor; AWidth: Single);
begin
  if (FTarget <> nil) and (TAlphaColorRec(AColor).A > 0) then
    FTarget.DrawRectangle(D2DRect(ARect), UseBrush(AColor), AWidth);
end;

procedure TCWSHelpD2DCanvas.DrawRoundRect(const ARect: TRectF; ARadius: Single;
  AColor: TAlphaColor; AWidth: Single);
begin
  if (FTarget = nil) or (TAlphaColorRec(AColor).A = 0) then
    Exit;
  if ARadius <= 0 then
    DrawRect(ARect, AColor, AWidth)
  else
    FTarget.DrawRoundedRectangle(D2D1RoundedRect(D2DRect(ARect), ARadius, ARadius),
      UseBrush(AColor), AWidth);
end;

procedure TCWSHelpD2DCanvas.DrawLine(const AFrom, ATo: TPointF; AColor: TAlphaColor;
  AWidth: Single);
begin
  if (FTarget <> nil) and (TAlphaColorRec(AColor).A > 0) then
    FTarget.DrawLine(D2D1PointF(AFrom.X, AFrom.Y), D2D1PointF(ATo.X, ATo.Y),
      UseBrush(AColor), AWidth);
end;

procedure TCWSHelpD2DCanvas.DrawImage(const AImage: ICWSHelpImage; const ADest: TRectF);
var
  LBitmap: ID2D1Bitmap;
  LRect: TD2D1RectF;
begin
  if (FTarget = nil) or not (AImage is TCWSHelpVclImage) then
    Exit;
  LBitmap := TCWSHelpVclImage(AImage).D2DBitmap(FTarget);
  if LBitmap = nil then
    Exit;
  LRect := D2DRect(ADest);
  FTarget.DrawBitmap(LBitmap, @LRect, 1.0, D2D1_BITMAP_INTERPOLATION_MODE_LINEAR, nil);
end;

procedure TCWSHelpD2DCanvas.PushClip(const ARect: TRectF);
begin
  if FTarget <> nil then
    FTarget.PushAxisAlignedClip(D2DRect(ARect), D2D1_ANTIALIAS_MODE_ALIASED);
end;

procedure TCWSHelpD2DCanvas.PopClip;
begin
  if FTarget <> nil then
    FTarget.PopAxisAlignedClip;
end;

{ TCWSHelpGdiCanvas }

constructor TCWSHelpGdiCanvas.Create(AScale: Single);
var
  LInfo: TBitmapInfo;
  LBits: Pointer;
begin
  inherited Create(AScale);
  FFonts := TDictionary<string, HFONT>.Create;
  FMetrics := TDictionary<string, TCWSHelpTextMetrics>.Create;
  FMeasureDC := CreateCompatibleDC(0);
  FDC := FMeasureDC;
  FPixelDC := CreateCompatibleDC(0);
  LInfo := Default(TBitmapInfo);
  LInfo.bmiHeader.biSize := SizeOf(TBitmapInfoHeader);
  LInfo.bmiHeader.biWidth := 1;
  LInfo.bmiHeader.biHeight := -1;
  LInfo.bmiHeader.biPlanes := 1;
  LInfo.bmiHeader.biBitCount := 32;
  LInfo.bmiHeader.biCompression := BI_RGB;
  LBits := nil;
  FPixelBitmap := CreateDIBSection(FPixelDC, LInfo, DIB_RGB_COLORS, LBits, 0, 0);
  FPixelBits := LBits;
  SelectObject(FPixelDC, FPixelBitmap);
  FVclCanvas := TCanvas.Create;
end;

destructor TCWSHelpGdiCanvas.Destroy;
var
  LFont: HFONT;
begin
  FVclCanvas.Handle := 0;
  FVclCanvas.Free;
  for LFont in FFonts.Values do
    DeleteObject(LFont);
  FFonts.Free;
  FMetrics.Free;
  DeleteObject(FPixelBitmap);
  DeleteDC(FPixelDC);
  DeleteDC(FMeasureDC);
  inherited;
end;

procedure TCWSHelpGdiCanvas.Attach(ADC: HDC);
begin
  FDC := ADC;
  FVclCanvas.Handle := ADC;
  SetBkMode(FDC, TRANSPARENT);
end;

procedure TCWSHelpGdiCanvas.Detach;
begin
  FVclCanvas.Handle := 0;
  FDC := FMeasureDC;
end;

function TCWSHelpGdiCanvas.SelectFont(const AFont: TCWSHelpFont): HFONT;
var
  LKey: string;
  LLogFont: TLogFont;
begin
  LKey := FontKey(AFont) + Chr(Ord('0') + Byte(hfsUnderline in AFont.Styles) +
    2 * Byte(hfsStrikeOut in AFont.Styles));
  if not FFonts.TryGetValue(LKey, Result) then
  begin
    LLogFont := Default(TLogFont);
    LLogFont.lfHeight := -Max(1, Round(AFont.Size * PointsToDips * Scale));
    if hfsBold in AFont.Styles then
      LLogFont.lfWeight := FW_BOLD
    else
      LLogFont.lfWeight := FW_NORMAL;
    LLogFont.lfItalic := Byte(hfsItalic in AFont.Styles);
    LLogFont.lfUnderline := Byte(hfsUnderline in AFont.Styles);
    LLogFont.lfStrikeOut := Byte(hfsStrikeOut in AFont.Styles);
    LLogFont.lfCharSet := DEFAULT_CHARSET;
    LLogFont.lfQuality := CLEARTYPE_QUALITY;
    StrLCopy(LLogFont.lfFaceName, PChar(AFont.Family), LF_FACESIZE - 1);
    Result := CreateFontIndirect(LLogFont);
    FFonts.Add(LKey, Result);
  end;
  SelectObject(FDC, Result);
end;

function TCWSHelpGdiCanvas.GetFontMetrics(const AFont: TCWSHelpFont): TCWSHelpTextMetrics;
var
  LKey: string;
  LTextMetric: TTextMetric;
begin
  LKey := FontKey(AFont);
  if FMetrics.TryGetValue(LKey, Result) then
    Exit;
  SelectFont(AFont);
  GetTextMetrics(FDC, LTextMetric);
  Result := TCWSHelpTextMetrics.Create(0, LTextMetric.tmAscent / Scale,
    LTextMetric.tmDescent / Scale);
  FMetrics.Add(LKey, Result);
end;

function TCWSHelpGdiCanvas.MeasureText(const AFont: TCWSHelpFont;
  const AText: string): TCWSHelpTextMetrics;
var
  LSize: TSize;
begin
  Result := GetFontMetrics(AFont);
  if AText = '' then
    Exit;
  SelectFont(AFont);
  LSize := Default(TSize);
  GetTextExtentPoint32W(FDC, PWideChar(AText), Length(AText), LSize);
  Result.Width := LSize.cx / Scale;
end;

procedure TCWSHelpGdiCanvas.DrawText(const AFont: TCWSHelpFont; const AText: string;
  const APoint: TPointF);
begin
  if (AText = '') or (TAlphaColorRec(AFont.Color).A = 0) then
    Exit;
  SelectFont(AFont);
  SetBkMode(FDC, TRANSPARENT);
  SetTextColor(FDC, CWSHelpAlphaToColor(AFont.Color));
  ExtTextOutW(FDC, Round(APoint.X * Scale), Round(APoint.Y * Scale), 0, nil,
    PWideChar(AText), Length(AText), nil);
end;

function TCWSHelpGdiCanvas.ToPixels(const ARect: TRectF): TRect;
begin
  Result := Rect(Round(ARect.Left * Scale), Round(ARect.Top * Scale),
    Round(ARect.Right * Scale), Round(ARect.Bottom * Scale));
end;

procedure TCWSHelpGdiCanvas.BlendRect(const ARect: TRect; AColor: TAlphaColor);
var
  LBlend: TBlendFunction;
  LAlpha: Cardinal;
begin
  if (ARect.Width <= 0) or (ARect.Height <= 0) then
    Exit;
  LAlpha := TAlphaColorRec(AColor).A;
  FPixelBits^ := (LAlpha shl 24) or
    (Cardinal(TAlphaColorRec(AColor).R) * LAlpha div 255 shl 16) or
    (Cardinal(TAlphaColorRec(AColor).G) * LAlpha div 255 shl 8) or
    (Cardinal(TAlphaColorRec(AColor).B) * LAlpha div 255);
  LBlend.BlendOp := AC_SRC_OVER;
  LBlend.BlendFlags := 0;
  LBlend.SourceConstantAlpha := 255;
  LBlend.AlphaFormat := AC_SRC_ALPHA;
  AlphaBlend(FDC, ARect.Left, ARect.Top, ARect.Width, ARect.Height, FPixelDC, 0, 0, 1, 1, LBlend);
end;

procedure TCWSHelpGdiCanvas.SolidRect(const ARect: TRect; AColor: TAlphaColor);
var
  LRect: TRect;
begin
  if TAlphaColorRec(AColor).A = 0 then
    Exit;
  if TAlphaColorRec(AColor).A < 255 then
    BlendRect(ARect, AColor)
  else
  begin
    LRect := ARect;
    SetDCBrushColor(FDC, CWSHelpAlphaToColor(AColor));
    Winapi.Windows.FillRect(FDC, LRect, GetStockObject(DC_BRUSH));
  end;
end;

procedure TCWSHelpGdiCanvas.FillRect(const ARect: TRectF; AColor: TAlphaColor);
begin
  SolidRect(ToPixels(ARect), AColor);
end;

procedure TCWSHelpGdiCanvas.FillRoundRect(const ARect: TRectF; ARadius: Single;
  AColor: TAlphaColor);
var
  LRect: TRect;
  LDiameter: Integer;
  LRegion: HRGN;
  LSaved: Integer;
  LOldBrush, LOldPen: HGDIOBJ;
begin
  if TAlphaColorRec(AColor).A = 0 then
    Exit;
  LRect := ToPixels(ARect);
  LDiameter := Round(ARadius * 2 * Scale);
  if LDiameter < 2 then
  begin
    SolidRect(LRect, AColor);
    Exit;
  end;
  if TAlphaColorRec(AColor).A < 255 then
  begin
    LSaved := SaveDC(FDC);
    LRegion := CreateRoundRectRgn(LRect.Left, LRect.Top, LRect.Right + 1, LRect.Bottom + 1,
      LDiameter, LDiameter);
    ExtSelectClipRgn(FDC, LRegion, RGN_AND);
    BlendRect(LRect, AColor);
    RestoreDC(FDC, LSaved);
    DeleteObject(LRegion);
  end
  else
  begin
    SetDCBrushColor(FDC, CWSHelpAlphaToColor(AColor));
    LOldBrush := SelectObject(FDC, GetStockObject(DC_BRUSH));
    LOldPen := SelectObject(FDC, GetStockObject(NULL_PEN));
    RoundRect(FDC, LRect.Left, LRect.Top, LRect.Right + 1, LRect.Bottom + 1, LDiameter, LDiameter);
    SelectObject(FDC, LOldPen);
    SelectObject(FDC, LOldBrush);
  end;
end;

procedure TCWSHelpGdiCanvas.DrawRect(const ARect: TRectF; AColor: TAlphaColor; AWidth: Single);
var
  LRect: TRect;
  LWidth: Integer;
begin
  LWidth := Max(1, Round(AWidth * Scale));
  LRect := ToPixels(ARect);
  LRect.Inflate(LWidth div 2, LWidth div 2);
  SolidRect(Rect(LRect.Left, LRect.Top, LRect.Right, LRect.Top + LWidth), AColor);
  SolidRect(Rect(LRect.Left, LRect.Bottom - LWidth, LRect.Right, LRect.Bottom), AColor);
  SolidRect(Rect(LRect.Left, LRect.Top + LWidth, LRect.Left + LWidth, LRect.Bottom - LWidth), AColor);
  SolidRect(Rect(LRect.Right - LWidth, LRect.Top + LWidth, LRect.Right, LRect.Bottom - LWidth), AColor);
end;

procedure TCWSHelpGdiCanvas.DrawRoundRect(const ARect: TRectF; ARadius: Single;
  AColor: TAlphaColor; AWidth: Single);
var
  LRect: TRect;
  LDiameter, LWidth: Integer;
  LPen, LOldPen: HGDIOBJ;
  LOldBrush: HGDIOBJ;
begin
  if TAlphaColorRec(AColor).A = 0 then
    Exit;
  LDiameter := Round(ARadius * 2 * Scale);
  if LDiameter < 2 then
  begin
    DrawRect(ARect, AColor, AWidth);
    Exit;
  end;
  LWidth := Max(1, Round(AWidth * Scale));
  LRect := ToPixels(ARect);
  LPen := CreatePen(PS_SOLID, LWidth, CWSHelpAlphaToColor(AColor));
  LOldPen := SelectObject(FDC, LPen);
  LOldBrush := SelectObject(FDC, GetStockObject(NULL_BRUSH));
  RoundRect(FDC, LRect.Left, LRect.Top, LRect.Right + 1, LRect.Bottom + 1, LDiameter, LDiameter);
  SelectObject(FDC, LOldBrush);
  SelectObject(FDC, LOldPen);
  DeleteObject(LPen);
end;

procedure TCWSHelpGdiCanvas.DrawLine(const AFrom, ATo: TPointF; AColor: TAlphaColor;
  AWidth: Single);
var
  LWidth: Integer;
  LPen, LOldPen: HGDIOBJ;
  LHalf: Single;
begin
  if TAlphaColorRec(AColor).A = 0 then
    Exit;
  LWidth := Max(1, Round(AWidth * Scale));
  LHalf := AWidth / 2;
  if SameValue(AFrom.Y, ATo.Y, 0.001) then
    SolidRect(ToPixels(TRectF.Create(Min(AFrom.X, ATo.X), AFrom.Y - LHalf,
      Max(AFrom.X, ATo.X), AFrom.Y + LHalf)), AColor)
  else if SameValue(AFrom.X, ATo.X, 0.001) then
    SolidRect(ToPixels(TRectF.Create(AFrom.X - LHalf, Min(AFrom.Y, ATo.Y),
      AFrom.X + LHalf, Max(AFrom.Y, ATo.Y))), AColor)
  else
  begin
    LPen := CreatePen(PS_SOLID, LWidth, CWSHelpAlphaToColor(AColor));
    LOldPen := SelectObject(FDC, LPen);
    MoveToEx(FDC, Round(AFrom.X * Scale), Round(AFrom.Y * Scale), nil);
    LineTo(FDC, Round(ATo.X * Scale), Round(ATo.Y * Scale));
    SelectObject(FDC, LOldPen);
    DeleteObject(LPen);
  end;
end;

procedure TCWSHelpGdiCanvas.DrawImage(const AImage: ICWSHelpImage; const ADest: TRectF);
var
  LSaved: Integer;
begin
  if not (AImage is TCWSHelpVclImage) then
    Exit;
  LSaved := SaveDC(FDC);
  try
    SetStretchBltMode(FDC, HALFTONE);
    SetBrushOrgEx(FDC, 0, 0, nil);
    FVclCanvas.StretchDraw(ToPixels(ADest), TCWSHelpVclImage(AImage).Image);
  finally
    RestoreDC(FDC, LSaved);
  end;
end;

procedure TCWSHelpGdiCanvas.PushClip(const ARect: TRectF);
begin
  SaveDC(FDC);
  IntersectClipRect(FDC, Floor(ARect.Left * Scale), Floor(ARect.Top * Scale),
    Ceil(ARect.Right * Scale), Ceil(ARect.Bottom * Scale));
end;

procedure TCWSHelpGdiCanvas.PopClip;
begin
  RestoreDC(FDC, -1);
end;

end.
