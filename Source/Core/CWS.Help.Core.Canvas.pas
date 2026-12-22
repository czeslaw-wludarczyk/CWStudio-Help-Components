unit CWS.Help.Core.Canvas;

{ Abstract drawing surface used by the layout engine. VCL and FMX adapters
  implement these interfaces. RTL only.

  Coordinate system: logical pixels (1/96 inch, "DIPs"), Single precision,
  origin top-left, Y growing downwards. Font sizes are in points; adapters
  convert points to their native unit. Adapters are responsible for mapping
  logical pixels to device pixels (see ICWSHelpCanvas.Scale). }

interface

uses
  System.Types, System.UITypes,
  CWS.Help.Core.Types;

type
  /// <summary>Opaque image handle. Adapters wrap their native bitmap
  /// (TGraphic / FMX TBitmap) and down-cast inside DrawImage.</summary>
  ICWSHelpImage = interface
    ['{6B1B3E41-7C3A-4B52-9A57-0D4C4A2F7B11}']
    function GetWidth: Single;
    function GetHeight: Single;
    /// <summary>Intrinsic width in logical pixels.</summary>
    property Width: Single read GetWidth;
    /// <summary>Intrinsic height in logical pixels.</summary>
    property Height: Single read GetHeight;
  end;

  /// <summary>Resolves an image source (as written in Markdown) to an image.
  /// Return nil when the image cannot be loaded; the layout then draws a
  /// placeholder with the alt text.</summary>
  ICWSHelpImageProvider = interface
    ['{0E8C9F7D-5D0A-4E2C-8E4B-2B7C8D1F9A22}']
    function GetImage(const ASource: string): ICWSHelpImage;
  end;

  /// <summary>Anonymous-method alternative to ICWSHelpImageProvider.</summary>
  TCWSHelpImageResolver = reference to function(const ASource: string): ICWSHelpImage;

  /// <summary>Drawing and measuring surface. All coordinates in logical pixels.</summary>
  ICWSHelpCanvas = interface
    ['{A3C1D2E4-9B8F-4C6A-B1D3-7E5F2A9C8B33}']
    /// <summary>Measures a single line of text (no line breaks).</summary>
    function MeasureText(const AFont: TCWSHelpFont; const AText: string): TCWSHelpTextMetrics;
    /// <summary>Ascent/descent/height of the font (Width = 0).</summary>
    function GetFontMetrics(const AFont: TCWSHelpFont): TCWSHelpTextMetrics;
    /// <summary>Draws text with its top-left corner (top of the ascent) at APoint.
    /// Underline/strike-out come from AFont.Styles; colour from AFont.Color.</summary>
    procedure DrawText(const AFont: TCWSHelpFont; const AText: string; const APoint: TPointF);
    procedure FillRect(const ARect: TRectF; AColor: TAlphaColor);
    procedure FillRoundRect(const ARect: TRectF; ARadius: Single; AColor: TAlphaColor);
    /// <summary>Strokes a rectangle; the stroke is centred on ARect's edges.</summary>
    procedure DrawRect(const ARect: TRectF; AColor: TAlphaColor; AWidth: Single);
    procedure DrawRoundRect(const ARect: TRectF; ARadius: Single; AColor: TAlphaColor; AWidth: Single);
    procedure DrawLine(const AFrom, ATo: TPointF; AColor: TAlphaColor; AWidth: Single);
    /// <summary>Draws AImage stretched into ADest.</summary>
    procedure DrawImage(const AImage: ICWSHelpImage; const ADest: TRectF);
    /// <summary>Intersects the current clip with ARect; must be balanced by PopClip.</summary>
    procedure PushClip(const ARect: TRectF);
    procedure PopClip;
    /// <summary>Device pixels per logical pixel (1.0 at 96 DPI).</summary>
    function GetScale: Single;
    property Scale: Single read GetScale;
  end;

  /// <summary>Adapter that turns a TCWSHelpImageResolver into an
  /// ICWSHelpImageProvider.</summary>
  TCWSHelpImageResolverProvider = class(TInterfacedObject, ICWSHelpImageProvider)
  private
    FResolver: TCWSHelpImageResolver;
  public
    constructor Create(const AResolver: TCWSHelpImageResolver);
    function GetImage(const ASource: string): ICWSHelpImage;
  end;

implementation

{ TCWSHelpImageResolverProvider }

constructor TCWSHelpImageResolverProvider.Create(const AResolver: TCWSHelpImageResolver);
begin
  inherited Create;
  FResolver := AResolver;
end;

function TCWSHelpImageResolverProvider.GetImage(const ASource: string): ICWSHelpImage;
begin
  if Assigned(FResolver) then
    Result := FResolver(ASource)
  else
    Result := nil;
end;

end.
