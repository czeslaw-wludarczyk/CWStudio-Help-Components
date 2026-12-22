unit CWS.Help.Core.Types;

{ Basic framework-independent value types shared by all CWSHelp core units:
  font descriptor, text metrics and colour helpers. RTL only. }

interface

uses
  System.SysUtils, System.UITypes;

type
  TCWSHelpFontStyle = (hfsBold, hfsItalic, hfsUnderline, hfsStrikeOut);
  TCWSHelpFontStyles = set of TCWSHelpFontStyle;

  /// <summary>Value-type font descriptor. Size is in typographic points,
  /// colour is a TAlphaColor (usable by VCL and FMX).</summary>
  TCWSHelpFont = record
    Family: string;
    Size: Single;
    Styles: TCWSHelpFontStyles;
    Color: TAlphaColor;
    class function Create(const AFamily: string; ASize: Single;
      AStyles: TCWSHelpFontStyles; AColor: TAlphaColor): TCWSHelpFont; static;
    /// <summary>Key identifying everything that influences text metrics
    /// (family, size, bold, italic). Colour/underline/strike are excluded.</summary>
    function MetricsKey: string;
    function SameMetrics(const AOther: TCWSHelpFont): Boolean;
    class operator Equal(const A, B: TCWSHelpFont): Boolean;
    class operator NotEqual(const A, B: TCWSHelpFont): Boolean;
  end;

  /// <summary>Kind of a syntax-highlighting token (see CWS.Help.Core.Highlight).
  /// htkText is plain, unstyled text (whitespace and anything unclassified).</summary>
  TCWSHelpTokenKind = (htkText, htkKeyword, htkIdentifier, htkString, htkNumber,
    htkComment, htkOperator, htkDirective, htkTag, htkAttribute, htkType);

  /// <summary>Result of a text measurement. Height = Ascent + Descent
  /// (single line, no extra leading).</summary>
  TCWSHelpTextMetrics = record
    Width: Single;
    Height: Single;
    Ascent: Single;
    Descent: Single;
    class function Create(AWidth, AAscent, ADescent: Single): TCWSHelpTextMetrics; static;
  end;

/// <summary>Formats a colour as #AARRGGBB.</summary>
function CWSHelpColorToString(AColor: TAlphaColor): string;
/// <summary>Parses #RGB, #RRGGBB or #AARRGGBB (the '#' is optional).</summary>
function CWSHelpTryStringToColor(const AText: string; out AColor: TAlphaColor): Boolean;
/// <summary>True when the colour is fully transparent (treated as "not set").</summary>
function CWSHelpIsNullColor(AColor: TAlphaColor): Boolean; inline;

implementation

uses
  System.Math;

{ TCWSHelpFont }

class function TCWSHelpFont.Create(const AFamily: string; ASize: Single;
  AStyles: TCWSHelpFontStyles; AColor: TAlphaColor): TCWSHelpFont;
begin
  Result.Family := AFamily;
  Result.Size := ASize;
  Result.Styles := AStyles;
  Result.Color := AColor;
end;

function TCWSHelpFont.MetricsKey: string;
const
  BoldFlag: array[Boolean] of Char = ('r', 'b');
  ItalicFlag: array[Boolean] of Char = ('n', 'i');
begin
  Result := Family + '|' + IntToStr(Round(Size * 100)) + BoldFlag[hfsBold in Styles] +
    ItalicFlag[hfsItalic in Styles];
end;

function TCWSHelpFont.SameMetrics(const AOther: TCWSHelpFont): Boolean;
begin
  Result := SameText(Family, AOther.Family) and SameValue(Size, AOther.Size, 0.001) and
    ((Styles * [hfsBold, hfsItalic]) = (AOther.Styles * [hfsBold, hfsItalic]));
end;

class operator TCWSHelpFont.Equal(const A, B: TCWSHelpFont): Boolean;
begin
  Result := A.SameMetrics(B) and (A.Styles = B.Styles) and (A.Color = B.Color);
end;

class operator TCWSHelpFont.NotEqual(const A, B: TCWSHelpFont): Boolean;
begin
  Result := not (A = B);
end;

{ TCWSHelpTextMetrics }

class function TCWSHelpTextMetrics.Create(AWidth, AAscent, ADescent: Single): TCWSHelpTextMetrics;
begin
  Result.Width := AWidth;
  Result.Ascent := AAscent;
  Result.Descent := ADescent;
  Result.Height := AAscent + ADescent;
end;

{ Colour helpers }

function CWSHelpColorToString(AColor: TAlphaColor): string;
begin
  Result := '#' + IntToHex(AColor, 8);
end;

function CWSHelpTryStringToColor(const AText: string; out AColor: TAlphaColor): Boolean;
var
  LText: string;
  LValue: Int64;
begin
  AColor := TAlphaColors.Null;
  LText := Trim(AText);
  if LText.StartsWith('#') then
    LText := Copy(LText, 2, MaxInt);
  if Length(LText) = 3 then
    LText := LText[1] + LText[1] + LText[2] + LText[2] + LText[3] + LText[3];
  if not (Length(LText) in [6, 8]) then
    Exit(False);
  if not TryStrToInt64('$' + LText, LValue) then
    Exit(False);
  if Length(LText) = 6 then
    LValue := LValue or $FF000000;
  AColor := TAlphaColor(Cardinal(LValue));
  Result := True;
end;

function CWSHelpIsNullColor(AColor: TAlphaColor): Boolean;
begin
  Result := (AColor and $FF000000) = 0;
end;

end.
