unit CWS.Help.Test.FakeCanvas;

{ Deterministic canvas for layout tests: every character is 0.6 * size wide,
  ascent = 0.8 * size, descent = 0.2 * size. Drawing calls are counted. }

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Generics.Collections,
  CWS.Help.Core.Types, CWS.Help.Core.Canvas;

type
  TFakeCanvas = class(TInterfacedObject, ICWSHelpCanvas)
  private
    FDrawTextCount: Integer;
    FFillCount: Integer;
    FImageCount: Integer;
    FClipDepth: Integer;
    FDrawnTexts: TList<string>;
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
    procedure ResetCounters;
    property DrawTextCount: Integer read FDrawTextCount;
    property FillCount: Integer read FFillCount;
    property ImageCount: Integer read FImageCount;
    property ClipDepth: Integer read FClipDepth;
    property DrawnTexts: TList<string> read FDrawnTexts;
  end;

  TFakeImage = class(TInterfacedObject, ICWSHelpImage)
  private
    FWidth: Single;
    FHeight: Single;
  public
    constructor Create(AWidth, AHeight: Single);
    function GetWidth: Single;
    function GetHeight: Single;
  end;

  TFakeImageProvider = class(TInterfacedObject, ICWSHelpImageProvider)
  public
    /// <summary>"WxH.png" (e.g. "400x200.png") returns an image of that size.</summary>
    function GetImage(const ASource: string): ICWSHelpImage;
  end;

const
  FakeCharFactor = 0.6;

implementation

{ TFakeCanvas }

constructor TFakeCanvas.Create;
begin
  inherited Create;
  FDrawnTexts := TList<string>.Create;
end;

destructor TFakeCanvas.Destroy;
begin
  FDrawnTexts.Free;
  inherited;
end;

function TFakeCanvas.MeasureText(const AFont: TCWSHelpFont; const AText: string): TCWSHelpTextMetrics;
begin
  Result := TCWSHelpTextMetrics.Create(Length(AText) * FakeCharFactor * AFont.Size,
    AFont.Size * 0.8, AFont.Size * 0.2);
end;

function TFakeCanvas.GetFontMetrics(const AFont: TCWSHelpFont): TCWSHelpTextMetrics;
begin
  Result := TCWSHelpTextMetrics.Create(0, AFont.Size * 0.8, AFont.Size * 0.2);
end;

procedure TFakeCanvas.DrawText(const AFont: TCWSHelpFont; const AText: string; const APoint: TPointF);
begin
  Inc(FDrawTextCount);
  FDrawnTexts.Add(AText);
end;

procedure TFakeCanvas.FillRect(const ARect: TRectF; AColor: TAlphaColor);
begin
  Inc(FFillCount);
end;

procedure TFakeCanvas.FillRoundRect(const ARect: TRectF; ARadius: Single; AColor: TAlphaColor);
begin
  Inc(FFillCount);
end;

procedure TFakeCanvas.DrawRect(const ARect: TRectF; AColor: TAlphaColor; AWidth: Single);
begin
end;

procedure TFakeCanvas.DrawRoundRect(const ARect: TRectF; ARadius: Single; AColor: TAlphaColor;
  AWidth: Single);
begin
end;

procedure TFakeCanvas.DrawLine(const AFrom, ATo: TPointF; AColor: TAlphaColor; AWidth: Single);
begin
end;

procedure TFakeCanvas.DrawImage(const AImage: ICWSHelpImage; const ADest: TRectF);
begin
  Inc(FImageCount);
end;

procedure TFakeCanvas.PushClip(const ARect: TRectF);
begin
  Inc(FClipDepth);
end;

procedure TFakeCanvas.PopClip;
begin
  Dec(FClipDepth);
end;

function TFakeCanvas.GetScale: Single;
begin
  Result := 1;
end;

procedure TFakeCanvas.ResetCounters;
begin
  FDrawTextCount := 0;
  FFillCount := 0;
  FImageCount := 0;
  FDrawnTexts.Clear;
end;

{ TFakeImage }

constructor TFakeImage.Create(AWidth, AHeight: Single);
begin
  inherited Create;
  FWidth := AWidth;
  FHeight := AHeight;
end;

function TFakeImage.GetWidth: Single;
begin
  Result := FWidth;
end;

function TFakeImage.GetHeight: Single;
begin
  Result := FHeight;
end;

{ TFakeImageProvider }

function TFakeImageProvider.GetImage(const ASource: string): ICWSHelpImage;
var
  LName: string;
  LParts: TArray<string>;
  LWidth, LHeight: Integer;
begin
  Result := nil;
  LName := ChangeFileExt(ASource, '');
  LParts := LName.Split(['x']);
  if (Length(LParts) = 2) and TryStrToInt(LParts[0], LWidth) and TryStrToInt(LParts[1], LHeight) then
    Result := TFakeImage.Create(LWidth, LHeight);
end;

end.
