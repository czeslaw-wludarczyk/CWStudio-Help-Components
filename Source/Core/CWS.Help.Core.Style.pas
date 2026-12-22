unit CWS.Help.Core.Style;

{ Styling model of the help viewer: per-element styles, style sheet with
  built-in presets and JSON persistence. RTL only (System.UITypes colours). }

interface

uses
  System.SysUtils, System.Classes, System.Types, System.UITypes, System.JSON,
  CWS.Help.Core.Types, CWS.Help.Core.Document;

type
  ECWSHelpStyleError = class(Exception);

  TCWSHelpBorderSide = (hbsLeft, hbsTop, hbsRight, hbsBottom);
  TCWSHelpBorderSides = set of TCWSHelpBorderSide;

const
  CWSHelpAllBorderSides = [hbsLeft, hbsTop, hbsRight, hbsBottom];

type
  /// <summary>Four-sided spacing (margin / padding) in logical pixels.</summary>
  TCWSHelpSpacing = class(TPersistent)
  private
    FLeft: Single;
    FTop: Single;
    FRight: Single;
    FBottom: Single;
    FOnChange: TNotifyEvent;
    procedure SetBottom(const AValue: Single);
    procedure SetLeft(const AValue: Single);
    procedure SetRight(const AValue: Single);
    procedure SetTop(const AValue: Single);
  protected
    procedure Changed;
    procedure AssignTo(ADest: TPersistent); override;
  public
    procedure Assign(ASource: TPersistent); override;
    procedure SetAll(ALeft, ATop, ARight, ABottom: Single);
    function AsRect: TRectF;
    function IsZero: Boolean;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  published
    property Left: Single read FLeft write SetLeft;
    property Top: Single read FTop write SetTop;
    property Right: Single read FRight write SetRight;
    property Bottom: Single read FBottom write SetBottom;
  end;

  /// <summary>Visual style of one document element.
  /// Inheritance rules: FontFamily '' and FontSize 0 inherit from the
  /// enclosing context; FontSizeScale multiplies the resolved size;
  /// FontStyles are added to the inherited styles; a fully transparent
  /// colour (TAlphaColors.Null) means "inherit" for Color and "none" for
  /// BackColor/BorderColor; LineHeight 0 inherits.</summary>
  TCWSHelpElementStyle = class(TPersistent)
  private
    FFontFamily: string;
    FFontSize: Single;
    FFontSizeScale: Single;
    FFontStyles: TCWSHelpFontStyles;
    FColor: TAlphaColor;
    FBackColor: TAlphaColor;
    FBorderColor: TAlphaColor;
    FBorderWidth: Single;
    FBorderSides: TCWSHelpBorderSides;
    FCornerRadius: Single;
    FMargin: TCWSHelpSpacing;
    FPadding: TCWSHelpSpacing;
    FLineHeight: Single;
    FOnChange: TNotifyEvent;
    procedure SpacingChanged(ASender: TObject);
    procedure SetBackColor(const AValue: TAlphaColor);
    procedure SetBorderColor(const AValue: TAlphaColor);
    procedure SetBorderSides(const AValue: TCWSHelpBorderSides);
    procedure SetBorderWidth(const AValue: Single);
    procedure SetColor(const AValue: TAlphaColor);
    procedure SetCornerRadius(const AValue: Single);
    procedure SetFontFamily(const AValue: string);
    procedure SetFontSize(const AValue: Single);
    procedure SetFontSizeScale(const AValue: Single);
    procedure SetFontStyles(const AValue: TCWSHelpFontStyles);
    procedure SetLineHeight(const AValue: Single);
    procedure SetMargin(const AValue: TCWSHelpSpacing);
    procedure SetPadding(const AValue: TCWSHelpSpacing);
  protected
    procedure Changed;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Assign(ASource: TPersistent); override;
    /// <summary>Restores the neutral "inherit everything" state.</summary>
    procedure Reset;
    /// <summary>Applies this style's font overrides on top of ABase.</summary>
    function ResolveFont(const ABase: TCWSHelpFont): TCWSHelpFont;
    /// <summary>Resolved line height multiplier (falls back to ADefault).</summary>
    function ResolveLineHeight(ADefault: Single): Single;
    /// <summary>True when a visible border is defined.</summary>
    function HasBorder: Boolean;
    /// <summary>Border thickness per side (0 for sides not drawn).</summary>
    function BorderInsets: TRectF;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  published
    property FontFamily: string read FFontFamily write SetFontFamily;
    property FontSize: Single read FFontSize write SetFontSize;
    property FontSizeScale: Single read FFontSizeScale write SetFontSizeScale;
    property FontStyles: TCWSHelpFontStyles read FFontStyles write SetFontStyles default [];
    property Color: TAlphaColor read FColor write SetColor;
    property BackColor: TAlphaColor read FBackColor write SetBackColor;
    property BorderColor: TAlphaColor read FBorderColor write SetBorderColor;
    property BorderWidth: Single read FBorderWidth write SetBorderWidth;
    property BorderSides: TCWSHelpBorderSides read FBorderSides write SetBorderSides
      default CWSHelpAllBorderSides;
    property CornerRadius: Single read FCornerRadius write SetCornerRadius;
    property Margin: TCWSHelpSpacing read FMargin write SetMargin;
    property Padding: TCWSHelpSpacing read FPadding write SetPadding;
    property LineHeight: Single read FLineHeight write SetLineHeight;
  end;

  TCWSHelpStyleElement = (
    hseBody, hseH1, hseH2, hseH3, hseH4, hseH5, hseH6, hseParagraph,
    hseLink, hseLinkHover, hseInlineCode, hseCodeBlock, hseBlockQuote,
    hseCalloutNote, hseCalloutTip, hseCalloutImportant, hseCalloutWarning,
    hseCalloutCaution, hseTable, hseTableHeader, hseTableCell, hseListMarker,
    hseImage, hseThematicBreak, hseSelection, hseSearchHighlight,
    // syntax highlighting token styles (order = TCWSHelpTokenKind, without htkText)
    hseCodeKeyword, hseCodeIdentifier, hseCodeString, hseCodeNumber, hseCodeComment,
    hseCodeOperator, hseCodeDirective, hseCodeTag, hseCodeAttribute, hseCodeType);

  TCWSHelpStylePreset = (hspLight, hspDark);

  /// <summary>Complete set of element styles used by the layout engine.
  /// Changing any style fires OnChange (batched by BeginUpdate/EndUpdate).</summary>
  TCWSHelpStyleSheet = class(TPersistent)
  private
    FStyles: array[TCWSHelpStyleElement] of TCWSHelpElementStyle;
    FListIndent: Single;
    FListItemSpacing: Single;
    FUpdateCount: Integer;
    FPendingChange: Boolean;
    FOnChange: TNotifyEvent;
    function GetStyle(AIndex: Integer): TCWSHelpElementStyle;
    procedure SetStyle(AIndex: Integer; const AValue: TCWSHelpElementStyle);
    function GetElement(AElement: TCWSHelpStyleElement): TCWSHelpElementStyle;
    procedure ElementChanged(ASender: TObject);
    procedure SetListIndent(const AValue: Single);
    procedure SetListItemSpacing(const AValue: Single);
    procedure ApplyLightPreset;
    procedure ApplyDarkPreset;
  protected
    procedure Changed;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Assign(ASource: TPersistent); override;
    procedure BeginUpdate;
    procedure EndUpdate;
    procedure LoadPreset(APreset: TCWSHelpStylePreset);
    /// <summary>Serialises all styles to a JSON document.</summary>
    function SaveToJSON: string;
    /// <summary>Loads styles from JSON. Keys missing in the JSON keep their
    /// current values, so partial "theme patches" are supported.</summary>
    procedure LoadFromJSON(const AJSON: string);
    procedure SaveToFile(const AFileName: string);
    procedure LoadFromFile(const AFileName: string);
    function HeadingStyle(ALevel: Integer): TCWSHelpElementStyle;
    function CalloutStyle(AKind: TCWSHelpCalloutKind): TCWSHelpElementStyle;
    /// <summary>Style of a syntax-highlighting token kind; nil for htkText.
    /// Only Color, BackColor, FontStyles (and optionally FontFamily/FontSize)
    /// are used; they are applied on top of the CodeBlock font.</summary>
    function TokenStyle(AKind: TCWSHelpTokenKind): TCWSHelpElementStyle;
    /// <summary>Font of the Body element (fallbacks applied).</summary>
    function BodyFont: TCWSHelpFont;
    property Elements[AElement: TCWSHelpStyleElement]: TCWSHelpElementStyle read GetElement; default;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  published
    property Body: TCWSHelpElementStyle index Ord(hseBody) read GetStyle write SetStyle;
    property H1: TCWSHelpElementStyle index Ord(hseH1) read GetStyle write SetStyle;
    property H2: TCWSHelpElementStyle index Ord(hseH2) read GetStyle write SetStyle;
    property H3: TCWSHelpElementStyle index Ord(hseH3) read GetStyle write SetStyle;
    property H4: TCWSHelpElementStyle index Ord(hseH4) read GetStyle write SetStyle;
    property H5: TCWSHelpElementStyle index Ord(hseH5) read GetStyle write SetStyle;
    property H6: TCWSHelpElementStyle index Ord(hseH6) read GetStyle write SetStyle;
    property Paragraph: TCWSHelpElementStyle index Ord(hseParagraph) read GetStyle write SetStyle;
    property Link: TCWSHelpElementStyle index Ord(hseLink) read GetStyle write SetStyle;
    property LinkHover: TCWSHelpElementStyle index Ord(hseLinkHover) read GetStyle write SetStyle;
    property InlineCode: TCWSHelpElementStyle index Ord(hseInlineCode) read GetStyle write SetStyle;
    property CodeBlock: TCWSHelpElementStyle index Ord(hseCodeBlock) read GetStyle write SetStyle;
    property BlockQuote: TCWSHelpElementStyle index Ord(hseBlockQuote) read GetStyle write SetStyle;
    property CalloutNote: TCWSHelpElementStyle index Ord(hseCalloutNote) read GetStyle write SetStyle;
    property CalloutTip: TCWSHelpElementStyle index Ord(hseCalloutTip) read GetStyle write SetStyle;
    property CalloutImportant: TCWSHelpElementStyle index Ord(hseCalloutImportant) read GetStyle write SetStyle;
    property CalloutWarning: TCWSHelpElementStyle index Ord(hseCalloutWarning) read GetStyle write SetStyle;
    property CalloutCaution: TCWSHelpElementStyle index Ord(hseCalloutCaution) read GetStyle write SetStyle;
    property Table: TCWSHelpElementStyle index Ord(hseTable) read GetStyle write SetStyle;
    property TableHeader: TCWSHelpElementStyle index Ord(hseTableHeader) read GetStyle write SetStyle;
    property TableCell: TCWSHelpElementStyle index Ord(hseTableCell) read GetStyle write SetStyle;
    property ListMarker: TCWSHelpElementStyle index Ord(hseListMarker) read GetStyle write SetStyle;
    property Image: TCWSHelpElementStyle index Ord(hseImage) read GetStyle write SetStyle;
    property ThematicBreak: TCWSHelpElementStyle index Ord(hseThematicBreak) read GetStyle write SetStyle;
    property Selection: TCWSHelpElementStyle index Ord(hseSelection) read GetStyle write SetStyle;
    property SearchHighlight: TCWSHelpElementStyle index Ord(hseSearchHighlight) read GetStyle write SetStyle;
    property CodeKeyword: TCWSHelpElementStyle index Ord(hseCodeKeyword) read GetStyle write SetStyle;
    property CodeIdentifier: TCWSHelpElementStyle index Ord(hseCodeIdentifier) read GetStyle write SetStyle;
    property CodeString: TCWSHelpElementStyle index Ord(hseCodeString) read GetStyle write SetStyle;
    property CodeNumber: TCWSHelpElementStyle index Ord(hseCodeNumber) read GetStyle write SetStyle;
    property CodeComment: TCWSHelpElementStyle index Ord(hseCodeComment) read GetStyle write SetStyle;
    property CodeOperator: TCWSHelpElementStyle index Ord(hseCodeOperator) read GetStyle write SetStyle;
    property CodeDirective: TCWSHelpElementStyle index Ord(hseCodeDirective) read GetStyle write SetStyle;
    property CodeTag: TCWSHelpElementStyle index Ord(hseCodeTag) read GetStyle write SetStyle;
    property CodeAttribute: TCWSHelpElementStyle index Ord(hseCodeAttribute) read GetStyle write SetStyle;
    property CodeType: TCWSHelpElementStyle index Ord(hseCodeType) read GetStyle write SetStyle;
    /// <summary>Horizontal indent of list item content (marker area).</summary>
    property ListIndent: Single read FListIndent write SetListIndent;
    /// <summary>Extra vertical gap between items of tight lists.</summary>
    property ListItemSpacing: Single read FListItemSpacing write SetListItemSpacing;
  end;

const
  CWSHelpStyleElementNames: array[TCWSHelpStyleElement] of string = (
    'Body', 'H1', 'H2', 'H3', 'H4', 'H5', 'H6', 'Paragraph',
    'Link', 'LinkHover', 'InlineCode', 'CodeBlock', 'BlockQuote',
    'CalloutNote', 'CalloutTip', 'CalloutImportant', 'CalloutWarning',
    'CalloutCaution', 'Table', 'TableHeader', 'TableCell', 'ListMarker',
    'Image', 'ThematicBreak', 'Selection', 'SearchHighlight',
    'CodeKeyword', 'CodeIdentifier', 'CodeString', 'CodeNumber', 'CodeComment',
    'CodeOperator', 'CodeDirective', 'CodeTag', 'CodeAttribute', 'CodeType');

  /// <summary>Platform default proportional font family.</summary>
  CWSHelpDefaultFontFamily =
    {$IF Defined(MSWINDOWS)} 'Segoe UI'
    {$ELSEIF Defined(MACOS)} 'Helvetica Neue'
    {$ELSE} 'DejaVu Sans'
    {$ENDIF};
  /// <summary>Platform default monospace font family.</summary>
  CWSHelpDefaultMonoFamily =
    {$IF Defined(MSWINDOWS)} 'Consolas'
    {$ELSEIF Defined(MACOS)} 'Menlo'
    {$ELSE} 'DejaVu Sans Mono'
    {$ENDIF};

implementation

uses
  System.Math, System.IOUtils, System.Generics.Collections;

const
  FontStyleNames: array[TCWSHelpFontStyle] of string = ('Bold', 'Italic', 'Underline', 'StrikeOut');
  BorderSideNames: array[TCWSHelpBorderSide] of string = ('Left', 'Top', 'Right', 'Bottom');

{ TCWSHelpSpacing }

procedure TCWSHelpSpacing.Changed;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TCWSHelpSpacing.Assign(ASource: TPersistent);
var
  LSource: TCWSHelpSpacing;
begin
  if ASource is TCWSHelpSpacing then
  begin
    LSource := TCWSHelpSpacing(ASource);
    SetAll(LSource.Left, LSource.Top, LSource.Right, LSource.Bottom);
  end
  else
    inherited;
end;

procedure TCWSHelpSpacing.AssignTo(ADest: TPersistent);
begin
  if ADest is TCWSHelpSpacing then
    ADest.Assign(Self)
  else
    inherited;
end;

procedure TCWSHelpSpacing.SetAll(ALeft, ATop, ARight, ABottom: Single);
begin
  if SameValue(FLeft, ALeft) and SameValue(FTop, ATop) and SameValue(FRight, ARight) and
    SameValue(FBottom, ABottom) then
    Exit;
  FLeft := ALeft;
  FTop := ATop;
  FRight := ARight;
  FBottom := ABottom;
  Changed;
end;

function TCWSHelpSpacing.AsRect: TRectF;
begin
  Result := TRectF.Create(FLeft, FTop, FRight, FBottom);
end;

function TCWSHelpSpacing.IsZero: Boolean;
begin
  Result := (FLeft = 0) and (FTop = 0) and (FRight = 0) and (FBottom = 0);
end;

procedure TCWSHelpSpacing.SetBottom(const AValue: Single);
begin
  SetAll(FLeft, FTop, FRight, AValue);
end;

procedure TCWSHelpSpacing.SetLeft(const AValue: Single);
begin
  SetAll(AValue, FTop, FRight, FBottom);
end;

procedure TCWSHelpSpacing.SetRight(const AValue: Single);
begin
  SetAll(FLeft, FTop, AValue, FBottom);
end;

procedure TCWSHelpSpacing.SetTop(const AValue: Single);
begin
  SetAll(FLeft, AValue, FRight, FBottom);
end;

{ TCWSHelpElementStyle }

constructor TCWSHelpElementStyle.Create;
begin
  inherited Create;
  FMargin := TCWSHelpSpacing.Create;
  FMargin.OnChange := SpacingChanged;
  FPadding := TCWSHelpSpacing.Create;
  FPadding.OnChange := SpacingChanged;
  Reset;
end;

destructor TCWSHelpElementStyle.Destroy;
begin
  FMargin.Free;
  FPadding.Free;
  inherited;
end;

procedure TCWSHelpElementStyle.Reset;
var
  LHandler: TNotifyEvent;
begin
  LHandler := FOnChange;
  FOnChange := nil;
  try
    FFontFamily := '';
    FFontSize := 0;
    FFontSizeScale := 1;
    FFontStyles := [];
    FColor := TAlphaColors.Null;
    FBackColor := TAlphaColors.Null;
    FBorderColor := TAlphaColors.Null;
    FBorderWidth := 0;
    FBorderSides := CWSHelpAllBorderSides;
    FCornerRadius := 0;
    FMargin.SetAll(0, 0, 0, 0);
    FPadding.SetAll(0, 0, 0, 0);
    FLineHeight := 0;
  finally
    FOnChange := LHandler;
  end;
  Changed;
end;

procedure TCWSHelpElementStyle.Assign(ASource: TPersistent);
var
  LSource: TCWSHelpElementStyle;
  LHandler: TNotifyEvent;
begin
  if not (ASource is TCWSHelpElementStyle) then
  begin
    inherited;
    Exit;
  end;
  LSource := TCWSHelpElementStyle(ASource);
  LHandler := FOnChange;
  FOnChange := nil;
  try
    FFontFamily := LSource.FFontFamily;
    FFontSize := LSource.FFontSize;
    FFontSizeScale := LSource.FFontSizeScale;
    FFontStyles := LSource.FFontStyles;
    FColor := LSource.FColor;
    FBackColor := LSource.FBackColor;
    FBorderColor := LSource.FBorderColor;
    FBorderWidth := LSource.FBorderWidth;
    FBorderSides := LSource.FBorderSides;
    FCornerRadius := LSource.FCornerRadius;
    FMargin.Assign(LSource.FMargin);
    FPadding.Assign(LSource.FPadding);
    FLineHeight := LSource.FLineHeight;
  finally
    FOnChange := LHandler;
  end;
  Changed;
end;

procedure TCWSHelpElementStyle.Changed;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TCWSHelpElementStyle.SpacingChanged(ASender: TObject);
begin
  Changed;
end;

function TCWSHelpElementStyle.ResolveFont(const ABase: TCWSHelpFont): TCWSHelpFont;
begin
  Result := ABase;
  if FFontFamily <> '' then
    Result.Family := FFontFamily;
  if FFontSize > 0 then
    Result.Size := FFontSize;
  if (FFontSizeScale > 0) and not SameValue(FFontSizeScale, 1) then
    Result.Size := Result.Size * FFontSizeScale;
  Result.Styles := Result.Styles + FFontStyles;
  if not CWSHelpIsNullColor(FColor) then
    Result.Color := FColor;
end;

function TCWSHelpElementStyle.ResolveLineHeight(ADefault: Single): Single;
begin
  if FLineHeight > 0 then
    Result := FLineHeight
  else
    Result := ADefault;
end;

function TCWSHelpElementStyle.HasBorder: Boolean;
begin
  Result := (FBorderWidth > 0) and not CWSHelpIsNullColor(FBorderColor) and (FBorderSides <> []);
end;

function TCWSHelpElementStyle.BorderInsets: TRectF;
begin
  Result := TRectF.Create(0, 0, 0, 0);
  if not HasBorder then
    Exit;
  if hbsLeft in FBorderSides then
    Result.Left := FBorderWidth;
  if hbsTop in FBorderSides then
    Result.Top := FBorderWidth;
  if hbsRight in FBorderSides then
    Result.Right := FBorderWidth;
  if hbsBottom in FBorderSides then
    Result.Bottom := FBorderWidth;
end;

procedure TCWSHelpElementStyle.SetBackColor(const AValue: TAlphaColor);
begin
  if FBackColor <> AValue then
  begin
    FBackColor := AValue;
    Changed;
  end;
end;

procedure TCWSHelpElementStyle.SetBorderColor(const AValue: TAlphaColor);
begin
  if FBorderColor <> AValue then
  begin
    FBorderColor := AValue;
    Changed;
  end;
end;

procedure TCWSHelpElementStyle.SetBorderSides(const AValue: TCWSHelpBorderSides);
begin
  if FBorderSides <> AValue then
  begin
    FBorderSides := AValue;
    Changed;
  end;
end;

procedure TCWSHelpElementStyle.SetBorderWidth(const AValue: Single);
begin
  if not SameValue(FBorderWidth, AValue) then
  begin
    FBorderWidth := Max(0, AValue);
    Changed;
  end;
end;

procedure TCWSHelpElementStyle.SetColor(const AValue: TAlphaColor);
begin
  if FColor <> AValue then
  begin
    FColor := AValue;
    Changed;
  end;
end;

procedure TCWSHelpElementStyle.SetCornerRadius(const AValue: Single);
begin
  if not SameValue(FCornerRadius, AValue) then
  begin
    FCornerRadius := Max(0, AValue);
    Changed;
  end;
end;

procedure TCWSHelpElementStyle.SetFontFamily(const AValue: string);
begin
  if FFontFamily <> AValue then
  begin
    FFontFamily := AValue;
    Changed;
  end;
end;

procedure TCWSHelpElementStyle.SetFontSize(const AValue: Single);
begin
  if not SameValue(FFontSize, AValue) then
  begin
    FFontSize := Max(0, AValue);
    Changed;
  end;
end;

procedure TCWSHelpElementStyle.SetFontSizeScale(const AValue: Single);
begin
  if not SameValue(FFontSizeScale, AValue) then
  begin
    FFontSizeScale := Max(0, AValue);
    Changed;
  end;
end;

procedure TCWSHelpElementStyle.SetFontStyles(const AValue: TCWSHelpFontStyles);
begin
  if FFontStyles <> AValue then
  begin
    FFontStyles := AValue;
    Changed;
  end;
end;

procedure TCWSHelpElementStyle.SetLineHeight(const AValue: Single);
begin
  if not SameValue(FLineHeight, AValue) then
  begin
    FLineHeight := Max(0, AValue);
    Changed;
  end;
end;

procedure TCWSHelpElementStyle.SetMargin(const AValue: TCWSHelpSpacing);
begin
  FMargin.Assign(AValue);
end;

procedure TCWSHelpElementStyle.SetPadding(const AValue: TCWSHelpSpacing);
begin
  FPadding.Assign(AValue);
end;

{ JSON helpers }

function JSONSpacing(ASpacing: TCWSHelpSpacing): TJSONArray;
begin
  Result := TJSONArray.Create;
  Result.Add(ASpacing.Left);
  Result.Add(ASpacing.Top);
  Result.Add(ASpacing.Right);
  Result.Add(ASpacing.Bottom);
end;

function ElementToJSON(AStyle: TCWSHelpElementStyle): TJSONObject;
var
  LFontStyle: TCWSHelpFontStyle;
  LSide: TCWSHelpBorderSide;
  LArray: TJSONArray;
begin
  Result := TJSONObject.Create;
  try
    Result.AddPair('FontFamily', AStyle.FontFamily);
    Result.AddPair('FontSize', TJSONNumber.Create(AStyle.FontSize));
    Result.AddPair('FontSizeScale', TJSONNumber.Create(AStyle.FontSizeScale));
    LArray := TJSONArray.Create;
    Result.AddPair('FontStyles', LArray);
    for LFontStyle := Low(TCWSHelpFontStyle) to High(TCWSHelpFontStyle) do
      if LFontStyle in AStyle.FontStyles then
        LArray.Add(FontStyleNames[LFontStyle]);
    Result.AddPair('Color', CWSHelpColorToString(AStyle.Color));
    Result.AddPair('BackColor', CWSHelpColorToString(AStyle.BackColor));
    Result.AddPair('BorderColor', CWSHelpColorToString(AStyle.BorderColor));
    Result.AddPair('BorderWidth', TJSONNumber.Create(AStyle.BorderWidth));
    LArray := TJSONArray.Create;
    Result.AddPair('BorderSides', LArray);
    for LSide := Low(TCWSHelpBorderSide) to High(TCWSHelpBorderSide) do
      if LSide in AStyle.BorderSides then
        LArray.Add(BorderSideNames[LSide]);
    Result.AddPair('CornerRadius', TJSONNumber.Create(AStyle.CornerRadius));
    Result.AddPair('Margin', JSONSpacing(AStyle.Margin));
    Result.AddPair('Padding', JSONSpacing(AStyle.Padding));
    Result.AddPair('LineHeight', TJSONNumber.Create(AStyle.LineHeight));
  except
    Result.Free;
    raise;
  end;
end;

function ReadJSONNumber(AObject: TJSONObject; const AName: string; ADefault: Single): Single;
var
  LValue: TJSONValue;
begin
  LValue := AObject.GetValue(AName);
  if LValue = nil then
    Exit(ADefault);
  if not (LValue is TJSONNumber) then
    raise ECWSHelpStyleError.CreateFmt('Style property "%s" must be a number', [AName]);
  Result := TJSONNumber(LValue).AsDouble;
end;

function ReadJSONColor(AObject: TJSONObject; const AName: string; ADefault: TAlphaColor): TAlphaColor;
var
  LValue: TJSONValue;
begin
  LValue := AObject.GetValue(AName);
  if LValue = nil then
    Exit(ADefault);
  if LValue is TJSONNull then
    Exit(TAlphaColors.Null);
  if not ((LValue is TJSONString) and CWSHelpTryStringToColor(LValue.Value, Result)) then
    raise ECWSHelpStyleError.CreateFmt('Style property "%s" is not a valid colour', [AName]);
end;

function ReadJSONNames(AObject: TJSONObject; const AName: string; const ANames: array of string;
  out AFound: Boolean): Cardinal;
var
  LValue, LItem: TJSONValue;
  LIndex: Integer;
  LMatched: Boolean;
begin
  Result := 0;
  LValue := AObject.GetValue(AName);
  AFound := LValue <> nil;
  if not AFound then
    Exit;
  if not (LValue is TJSONArray) then
    raise ECWSHelpStyleError.CreateFmt('Style property "%s" must be an array', [AName]);
  for LItem in TJSONArray(LValue) do
  begin
    LMatched := False;
    for LIndex := Low(ANames) to High(ANames) do
      if SameText(LItem.Value, ANames[LIndex]) then
      begin
        Result := Result or (Cardinal(1) shl LIndex);
        LMatched := True;
        Break;
      end;
    if not LMatched then
      raise ECWSHelpStyleError.CreateFmt('Unknown value "%s" in "%s"', [LItem.Value, AName]);
  end;
end;

procedure ReadJSONSpacing(AObject: TJSONObject; const AName: string; ASpacing: TCWSHelpSpacing);
var
  LValue: TJSONValue;
  LArray: TJSONArray;
  LValues: array[0..3] of Single;
  LIndex: Integer;
begin
  LValue := AObject.GetValue(AName);
  if LValue = nil then
    Exit;
  if LValue is TJSONNumber then
  begin
    LValues[0] := TJSONNumber(LValue).AsDouble;
    ASpacing.SetAll(LValues[0], LValues[0], LValues[0], LValues[0]);
    Exit;
  end;
  if not ((LValue is TJSONArray) and (TJSONArray(LValue).Count = 4)) then
    raise ECWSHelpStyleError.CreateFmt('Style property "%s" must be an array of 4 numbers', [AName]);
  LArray := TJSONArray(LValue);
  for LIndex := 0 to 3 do
  begin
    if not (LArray.Items[LIndex] is TJSONNumber) then
      raise ECWSHelpStyleError.CreateFmt('Style property "%s" must be an array of 4 numbers', [AName]);
    LValues[LIndex] := TJSONNumber(LArray.Items[LIndex]).AsDouble;
  end;
  ASpacing.SetAll(LValues[0], LValues[1], LValues[2], LValues[3]);
end;

procedure ElementFromJSON(AStyle: TCWSHelpElementStyle; AObject: TJSONObject);
var
  LValue: TJSONValue;
  LBits: Cardinal;
  LFound: Boolean;
  LFontStyles: TCWSHelpFontStyles;
  LSides: TCWSHelpBorderSides;
  LFontStyle: TCWSHelpFontStyle;
  LSide: TCWSHelpBorderSide;
begin
  LValue := AObject.GetValue('FontFamily');
  if LValue <> nil then
    AStyle.FontFamily := LValue.Value;
  AStyle.FontSize := ReadJSONNumber(AObject, 'FontSize', AStyle.FontSize);
  AStyle.FontSizeScale := ReadJSONNumber(AObject, 'FontSizeScale', AStyle.FontSizeScale);
  LBits := ReadJSONNames(AObject, 'FontStyles', FontStyleNames, LFound);
  if LFound then
  begin
    LFontStyles := [];
    for LFontStyle := Low(TCWSHelpFontStyle) to High(TCWSHelpFontStyle) do
      if (LBits and (Cardinal(1) shl Ord(LFontStyle))) <> 0 then
        Include(LFontStyles, LFontStyle);
    AStyle.FontStyles := LFontStyles;
  end;
  AStyle.Color := ReadJSONColor(AObject, 'Color', AStyle.Color);
  AStyle.BackColor := ReadJSONColor(AObject, 'BackColor', AStyle.BackColor);
  AStyle.BorderColor := ReadJSONColor(AObject, 'BorderColor', AStyle.BorderColor);
  AStyle.BorderWidth := ReadJSONNumber(AObject, 'BorderWidth', AStyle.BorderWidth);
  LBits := ReadJSONNames(AObject, 'BorderSides', BorderSideNames, LFound);
  if LFound then
  begin
    LSides := [];
    for LSide := Low(TCWSHelpBorderSide) to High(TCWSHelpBorderSide) do
      if (LBits and (Cardinal(1) shl Ord(LSide))) <> 0 then
        Include(LSides, LSide);
    AStyle.BorderSides := LSides;
  end;
  AStyle.CornerRadius := ReadJSONNumber(AObject, 'CornerRadius', AStyle.CornerRadius);
  ReadJSONSpacing(AObject, 'Margin', AStyle.Margin);
  ReadJSONSpacing(AObject, 'Padding', AStyle.Padding);
  AStyle.LineHeight := ReadJSONNumber(AObject, 'LineHeight', AStyle.LineHeight);
end;

{ TCWSHelpStyleSheet }

constructor TCWSHelpStyleSheet.Create;
var
  LElement: TCWSHelpStyleElement;
begin
  inherited Create;
  for LElement := Low(TCWSHelpStyleElement) to High(TCWSHelpStyleElement) do
  begin
    FStyles[LElement] := TCWSHelpElementStyle.Create;
    FStyles[LElement].OnChange := ElementChanged;
  end;
  LoadPreset(hspLight);
end;

destructor TCWSHelpStyleSheet.Destroy;
var
  LElement: TCWSHelpStyleElement;
begin
  for LElement := Low(TCWSHelpStyleElement) to High(TCWSHelpStyleElement) do
    FStyles[LElement].Free;
  inherited;
end;

procedure TCWSHelpStyleSheet.Assign(ASource: TPersistent);
var
  LSource: TCWSHelpStyleSheet;
  LElement: TCWSHelpStyleElement;
begin
  if not (ASource is TCWSHelpStyleSheet) then
  begin
    inherited;
    Exit;
  end;
  LSource := TCWSHelpStyleSheet(ASource);
  BeginUpdate;
  try
    for LElement := Low(TCWSHelpStyleElement) to High(TCWSHelpStyleElement) do
      FStyles[LElement].Assign(LSource.FStyles[LElement]);
    ListIndent := LSource.ListIndent;
    ListItemSpacing := LSource.ListItemSpacing;
  finally
    EndUpdate;
  end;
end;

procedure TCWSHelpStyleSheet.BeginUpdate;
begin
  Inc(FUpdateCount);
end;

procedure TCWSHelpStyleSheet.EndUpdate;
begin
  Assert(FUpdateCount > 0);
  Dec(FUpdateCount);
  if (FUpdateCount = 0) and FPendingChange then
    Changed;
end;

procedure TCWSHelpStyleSheet.Changed;
begin
  if FUpdateCount > 0 then
  begin
    FPendingChange := True;
    Exit;
  end;
  FPendingChange := False;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TCWSHelpStyleSheet.ElementChanged(ASender: TObject);
begin
  Changed;
end;

function TCWSHelpStyleSheet.GetStyle(AIndex: Integer): TCWSHelpElementStyle;
begin
  Result := FStyles[TCWSHelpStyleElement(AIndex)];
end;

procedure TCWSHelpStyleSheet.SetStyle(AIndex: Integer; const AValue: TCWSHelpElementStyle);
begin
  FStyles[TCWSHelpStyleElement(AIndex)].Assign(AValue);
end;

function TCWSHelpStyleSheet.GetElement(AElement: TCWSHelpStyleElement): TCWSHelpElementStyle;
begin
  Result := FStyles[AElement];
end;

procedure TCWSHelpStyleSheet.SetListIndent(const AValue: Single);
begin
  if not SameValue(FListIndent, AValue) then
  begin
    FListIndent := Max(0, AValue);
    Changed;
  end;
end;

procedure TCWSHelpStyleSheet.SetListItemSpacing(const AValue: Single);
begin
  if not SameValue(FListItemSpacing, AValue) then
  begin
    FListItemSpacing := Max(0, AValue);
    Changed;
  end;
end;

function TCWSHelpStyleSheet.HeadingStyle(ALevel: Integer): TCWSHelpElementStyle;
begin
  Result := FStyles[TCWSHelpStyleElement(Ord(hseH1) + EnsureRange(ALevel, 1, 6) - 1)];
end;

function TCWSHelpStyleSheet.CalloutStyle(AKind: TCWSHelpCalloutKind): TCWSHelpElementStyle;
begin
  Result := FStyles[TCWSHelpStyleElement(Ord(hseCalloutNote) + Ord(AKind))];
end;

function TCWSHelpStyleSheet.TokenStyle(AKind: TCWSHelpTokenKind): TCWSHelpElementStyle;
begin
  if AKind = htkText then
    Result := nil
  else
    Result := FStyles[TCWSHelpStyleElement(Ord(hseCodeKeyword) + Ord(AKind) - Ord(htkKeyword))];
end;

function TCWSHelpStyleSheet.BodyFont: TCWSHelpFont;
begin
  Result := TCWSHelpFont.Create(CWSHelpDefaultFontFamily, 10, [], TAlphaColors.Black);
  Result := FStyles[hseBody].ResolveFont(Result);
end;

procedure TCWSHelpStyleSheet.LoadPreset(APreset: TCWSHelpStylePreset);
var
  LElement: TCWSHelpStyleElement;
begin
  BeginUpdate;
  try
    for LElement := Low(TCWSHelpStyleElement) to High(TCWSHelpStyleElement) do
      FStyles[LElement].Reset;
    ListIndent := 24;
    ListItemSpacing := 2;
    case APreset of
      hspLight: ApplyLightPreset;
      hspDark: ApplyDarkPreset;
    end;
    Changed;
  finally
    EndUpdate;
  end;
end;

type
  TPresetColors = record
    Text, Muted, Back, Border, Link, LinkHover, CodeBack, InlineCodeBack,
    TableHeaderBack, Selection, Highlight: TAlphaColor;
    Callout: array[TCWSHelpCalloutKind] of TAlphaColor;
    CalloutBack: array[TCWSHelpCalloutKind] of TAlphaColor;
    /// <summary>Token colours; Null = inherit the code block colour.</summary>
    Token: array[TCWSHelpTokenKind] of TAlphaColor;
  end;

procedure ApplyPreset(ASheet: TCWSHelpStyleSheet; const AColors: TPresetColors);
const
  HeadingSizes: array[1..6] of Single = (20, 16, 13, 11.5, 10.5, 10);
var
  LLevel: Integer;
  LStyle: TCWSHelpElementStyle;
  LKind: TCWSHelpCalloutKind;
  LToken: TCWSHelpTokenKind;
begin
  LStyle := ASheet.Body;
  LStyle.FontFamily := CWSHelpDefaultFontFamily;
  LStyle.FontSize := 10;
  LStyle.Color := AColors.Text;
  LStyle.BackColor := AColors.Back;
  LStyle.Padding.SetAll(16, 16, 16, 16);
  LStyle.LineHeight := 1.4;

  for LLevel := 1 to 6 do
  begin
    LStyle := ASheet.HeadingStyle(LLevel);
    LStyle.FontSize := HeadingSizes[LLevel];
    LStyle.FontStyles := [hfsBold];
    LStyle.LineHeight := 1.25;
    LStyle.Margin.SetAll(0, 20, 0, 10);
    if LLevel <= 2 then
    begin
      LStyle.BorderColor := AColors.Border;
      LStyle.BorderWidth := 1;
      LStyle.BorderSides := [hbsBottom];
      LStyle.Padding.SetAll(0, 0, 0, 6);
    end;
  end;
  ASheet.H6.Color := AColors.Muted;

  ASheet.Paragraph.Margin.SetAll(0, 0, 0, 10);

  ASheet.Link.Color := AColors.Link;
  ASheet.LinkHover.Color := AColors.LinkHover;
  ASheet.LinkHover.FontStyles := [hfsUnderline];

  LStyle := ASheet.InlineCode;
  LStyle.FontFamily := CWSHelpDefaultMonoFamily;
  LStyle.FontSizeScale := 0.9;
  LStyle.BackColor := AColors.InlineCodeBack;
  LStyle.Padding.SetAll(3, 0, 3, 0);
  LStyle.CornerRadius := 3;

  LStyle := ASheet.CodeBlock;
  LStyle.FontFamily := CWSHelpDefaultMonoFamily;
  LStyle.FontSize := 9;
  LStyle.LineHeight := 1.35;
  LStyle.BackColor := AColors.CodeBack;
  LStyle.Padding.SetAll(12, 10, 12, 10);
  LStyle.CornerRadius := 6;
  LStyle.Margin.SetAll(0, 0, 0, 12);

  LStyle := ASheet.BlockQuote;
  LStyle.Color := AColors.Muted;
  LStyle.BorderColor := AColors.Border;
  LStyle.BorderWidth := 4;
  LStyle.BorderSides := [hbsLeft];
  LStyle.Padding.SetAll(12, 0, 12, 0);
  LStyle.Margin.SetAll(0, 0, 0, 12);

  for LKind := Low(TCWSHelpCalloutKind) to High(TCWSHelpCalloutKind) do
  begin
    LStyle := ASheet.CalloutStyle(LKind);
    LStyle.BorderColor := AColors.Callout[LKind];
    LStyle.BackColor := AColors.CalloutBack[LKind];
    LStyle.BorderWidth := 4;
    LStyle.BorderSides := [hbsLeft];
    LStyle.Padding.SetAll(12, 8, 12, 8);
    LStyle.Margin.SetAll(0, 0, 0, 12);
  end;

  LStyle := ASheet.Table;
  LStyle.BorderColor := AColors.Border;
  LStyle.BorderWidth := 1;
  LStyle.Margin.SetAll(0, 0, 0, 12);
  ASheet.TableHeader.FontStyles := [hfsBold];
  ASheet.TableHeader.BackColor := AColors.TableHeaderBack;
  ASheet.TableCell.Padding.SetAll(10, 5, 10, 5);

  ASheet.ListMarker.Padding.SetAll(0, 0, 6, 0);
  ASheet.ListMarker.Color := AColors.Muted;

  ASheet.Image.BorderColor := AColors.Border;
  ASheet.Image.BorderWidth := 1;

  LStyle := ASheet.ThematicBreak;
  LStyle.BorderColor := AColors.Border;
  LStyle.BorderWidth := 2;
  LStyle.Margin.SetAll(0, 16, 0, 16);

  ASheet.Selection.BackColor := AColors.Selection;
  ASheet.SearchHighlight.BackColor := AColors.Highlight;

  for LToken := Succ(htkText) to High(TCWSHelpTokenKind) do
    ASheet.TokenStyle(LToken).Color := AColors.Token[LToken];
  ASheet.CodeKeyword.FontStyles := [hfsBold];
  ASheet.CodeComment.FontStyles := [hfsItalic];
end;

procedure TCWSHelpStyleSheet.ApplyLightPreset;
var
  LColors: TPresetColors;
begin
  LColors.Text := $FF1F2328;
  LColors.Muted := $FF59636E;
  LColors.Back := $FFFFFFFF;
  LColors.Border := $FFD1D9E0;
  LColors.Link := $FF0969DA;
  LColors.LinkHover := $FF0550AE;
  LColors.CodeBack := $FFF6F8FA;
  LColors.InlineCodeBack := $FFEFF1F3;
  LColors.TableHeaderBack := $FFF6F8FA;
  LColors.Selection := $FFB4D5FE;
  LColors.Highlight := $FFFFE58F;
  LColors.Callout[hckNote] := $FF0969DA;
  LColors.Callout[hckTip] := $FF1A7F37;
  LColors.Callout[hckImportant] := $FF8250DF;
  LColors.Callout[hckWarning] := $FF9A6700;
  LColors.Callout[hckCaution] := $FFCF222E;
  LColors.CalloutBack[hckNote] := $FFEDF6FF;
  LColors.CalloutBack[hckTip] := $FFEDFAF0;
  LColors.CalloutBack[hckImportant] := $FFF6F0FF;
  LColors.CalloutBack[hckWarning] := $FFFFF8E1;
  LColors.CalloutBack[hckCaution] := $FFFFF0EE;
  // GitHub-light-like palette, all >= 4.5:1 on CodeBack
  LColors.Token[htkText] := TAlphaColors.Null;
  LColors.Token[htkKeyword] := $FFCF222E;
  LColors.Token[htkIdentifier] := TAlphaColors.Null;
  LColors.Token[htkString] := $FF0A3069;
  LColors.Token[htkNumber] := $FF0550AE;
  LColors.Token[htkComment] := $FF59636E;
  LColors.Token[htkOperator] := $FF953800;
  LColors.Token[htkDirective] := $FF8250DF;
  LColors.Token[htkTag] := $FF116329;
  LColors.Token[htkAttribute] := $FF0550AE;
  LColors.Token[htkType] := $FF953800;
  ApplyPreset(Self, LColors);
end;

procedure TCWSHelpStyleSheet.ApplyDarkPreset;
var
  LColors: TPresetColors;
begin
  LColors.Text := $FFE6EDF3;
  LColors.Muted := $FF9198A1;
  LColors.Back := $FF0D1117;
  LColors.Border := $FF3D444D;
  LColors.Link := $FF4493F8;
  LColors.LinkHover := $FF79B8FF;
  LColors.CodeBack := $FF151B23;
  LColors.InlineCodeBack := $FF262C36;
  LColors.TableHeaderBack := $FF151B23;
  LColors.Selection := $FF264F78;
  LColors.Highlight := $FF6E5A00;
  LColors.Callout[hckNote] := $FF4493F8;
  LColors.Callout[hckTip] := $FF3FB950;
  LColors.Callout[hckImportant] := $FFAB7DF8;
  LColors.Callout[hckWarning] := $FFD29922;
  LColors.Callout[hckCaution] := $FFF85149;
  LColors.CalloutBack[hckNote] := $FF121D2F;
  LColors.CalloutBack[hckTip] := $FF122117;
  LColors.CalloutBack[hckImportant] := $FF1C1730;
  LColors.CalloutBack[hckWarning] := $FF231C0E;
  LColors.CalloutBack[hckCaution] := $FF2A1215;
  // GitHub-dark-like palette, all >= 4.5:1 on CodeBack
  LColors.Token[htkText] := TAlphaColors.Null;
  LColors.Token[htkKeyword] := $FFFF7B72;
  LColors.Token[htkIdentifier] := TAlphaColors.Null;
  LColors.Token[htkString] := $FFA5D6FF;
  LColors.Token[htkNumber] := $FF79C0FF;
  LColors.Token[htkComment] := $FF8B949E;
  LColors.Token[htkOperator] := $FFFFA657;
  LColors.Token[htkDirective] := $FFD2A8FF;
  LColors.Token[htkTag] := $FF7EE787;
  LColors.Token[htkAttribute] := $FF79C0FF;
  LColors.Token[htkType] := $FFFFA657;
  ApplyPreset(Self, LColors);
end;

function TCWSHelpStyleSheet.SaveToJSON: string;
var
  LRoot: TJSONObject;
  LElement: TCWSHelpStyleElement;
begin
  LRoot := TJSONObject.Create;
  try
    LRoot.AddPair('ListIndent', TJSONNumber.Create(FListIndent));
    LRoot.AddPair('ListItemSpacing', TJSONNumber.Create(FListItemSpacing));
    for LElement := Low(TCWSHelpStyleElement) to High(TCWSHelpStyleElement) do
      LRoot.AddPair(CWSHelpStyleElementNames[LElement], ElementToJSON(FStyles[LElement]));
    Result := LRoot.Format(2);
  finally
    LRoot.Free;
  end;
end;

procedure TCWSHelpStyleSheet.LoadFromJSON(const AJSON: string);
var
  LValue, LElementValue: TJSONValue;
  LRoot: TJSONObject;
  LElement: TCWSHelpStyleElement;
begin
  LValue := TJSONObject.ParseJSONValue(AJSON);
  if not (LValue is TJSONObject) then
  begin
    LValue.Free;
    raise ECWSHelpStyleError.Create('Invalid style sheet JSON');
  end;
  try
    LRoot := TJSONObject(LValue);
    BeginUpdate;
    try
      ListIndent := ReadJSONNumber(LRoot, 'ListIndent', FListIndent);
      ListItemSpacing := ReadJSONNumber(LRoot, 'ListItemSpacing', FListItemSpacing);
      for LElement := Low(TCWSHelpStyleElement) to High(TCWSHelpStyleElement) do
      begin
        LElementValue := LRoot.GetValue(CWSHelpStyleElementNames[LElement]);
        if LElementValue = nil then
          Continue;
        if not (LElementValue is TJSONObject) then
          raise ECWSHelpStyleError.CreateFmt('Style element "%s" must be an object',
            [CWSHelpStyleElementNames[LElement]]);
        ElementFromJSON(FStyles[LElement], TJSONObject(LElementValue));
      end;
    finally
      EndUpdate;
    end;
  finally
    LValue.Free;
  end;
end;

procedure TCWSHelpStyleSheet.SaveToFile(const AFileName: string);
begin
  TFile.WriteAllText(AFileName, SaveToJSON, TEncoding.UTF8);
end;

procedure TCWSHelpStyleSheet.LoadFromFile(const AFileName: string);
begin
  LoadFromJSON(TFile.ReadAllText(AFileName, TEncoding.UTF8));
end;

end.
