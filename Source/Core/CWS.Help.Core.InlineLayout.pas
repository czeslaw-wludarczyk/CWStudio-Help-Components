unit CWS.Help.Core.InlineLayout;

{ Inline formatting context: collects styled inline items (text, images,
  hard breaks), breaks them into lines (word wrap at spaces, character
  wrap for over-long words), aligns runs on a common baseline and emits
  runs/lines/decorations into the display list. Also lays out
  preformatted text (code blocks). RTL only. }

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Generics.Collections,
  CWS.Help.Core.Types, CWS.Help.Core.Document, CWS.Help.Core.Canvas,
  CWS.Help.Core.Layout.Types;

type
  /// <summary>Font override for part of a preformatted line (syntax
  /// highlighting). StartPos is a 0-based offset into the line.</summary>
  TCWSHelpStyledSpan = record
    StartPos: Integer;
    Length: Integer;
    Font: TCWSHelpFont;
  end;

  /// <summary>Spans of one line, sorted by StartPos and non-overlapping.</summary>
  TCWSHelpStyledSpans = TArray<TCWSHelpStyledSpan>;

  TCWSHelpInlineLayouter = class
  private type
    TItemKind = (ikText, ikImage, ikBreak);

    TItem = record
      Kind: TItemKind;
      Text: string;
      Font: TCWSHelpFont;
      FontKey: string;
      LinkIndex: Integer;
      PreserveSpaces: Boolean;
      BackColor: TAlphaColor;
      BackRadius: Single;
      BackPadding: Single;
      Image: ICWSHelpImage;
      ImageSource: string;
      ImageAlt: string;
      ImageWidth: Single;
      ImageHeight: Single;
    end;

    TTokenKind = (tkWord, tkSpace, tkBreak, tkImage);

    TToken = record
      Kind: TTokenKind;
      ItemIndex: Integer;
      Text: string;
      Width: Single;
    end;

    TPlaced = record
      TokenIndex: Integer;
      ItemIndex: Integer;
      Text: string;
      X: Single;
      Width: Single;
    end;
  private
    FData: TCWSHelpLayoutData;
    FMeasurer: TCWSHelpTextMeasurer;
    FItems: TList<TItem>;
    FTokens: TList<TToken>;
    FTokensValid: Boolean;
    FPlaced: TList<TPlaced>;
    // state of the current Layout call
    FLeft: Single;
    FWidth: Single;
    FCurrentY: Single;
    FLineWidth: Single;
    FAlign: TCWSHelpTableAlign;
    FLineHeight: Single;
    FBaseFont: TCWSHelpFont;
    procedure AddItem(const AItem: TItem);
    procedure EnsureTokens;
    procedure AddToken(AKind: TTokenKind; AItemIndex: Integer; const AText: string; AWidth: Single);
    function TokenWidth(AIndex: Integer): Single;
    procedure ImageSize(const AItem: TItem; out AWidth, AHeight: Single);
    procedure Place(ATokenIndex: Integer; const AText: string; AWidth: Single);
    procedure PlaceGroup(AFirst, ALast: Integer);
    procedure FlushLine(AAddSpace, AHardBreak: Boolean);
  public
    constructor Create(AData: TCWSHelpLayoutData; AMeasurer: TCWSHelpTextMeasurer);
    destructor Destroy; override;
    procedure Clear;
    procedure AddText(const AText: string; const AFont: TCWSHelpFont; ALinkIndex: Integer;
      APreserveSpaces: Boolean = False; ABackColor: TAlphaColor = TAlphaColors.Null;
      ABackRadius: Single = 0; ABackPadding: Single = 0);
    procedure AddImage(const AImage: ICWSHelpImage; const ASource, AAlt: string;
      AWidth, AHeight: Single; const AFont: TCWSHelpFont; ALinkIndex: Integer);
    procedure AddBreak(const AFont: TCWSHelpFont);
    function IsEmpty: Boolean;
    /// <summary>Lays out the collected items into lines starting at (AX, AY)
    /// within AWidth. Returns the total height.</summary>
    function Layout(AX, AY, AWidth: Single; AAlign: TCWSHelpTableAlign; ALineHeight: Single;
      const ABaseFont: TCWSHelpFont): Single;
    /// <summary>Min-content (widest unbreakable group) and max-content
    /// (longest line without wrapping) widths of the collected items.</summary>
    procedure MeasureContent(out AMinWidth, AMaxWidth: Single);
    /// <summary>Lays out preformatted lines (no space collapsing). When AWrap
    /// is False lines are never broken and ANeededWidth reports the widest
    /// line. ALineSpans (optional, one entry per line) gives per-token fonts;
    /// text outside spans uses AFont. Returns the total height.</summary>
    function LayoutPreformatted(const ALines: TArray<string>; const AFont: TCWSHelpFont;
      AX, AY, AWidth, ALineHeight: Single; AWrap: Boolean; out ANeededWidth: Single;
      const ALineSpans: TArray<TCWSHelpStyledSpans> = nil): Single;
  end;

implementation

uses
  System.Math, System.Character;

const
  WidthEpsilon = 0.01;

{ TCWSHelpInlineLayouter }

constructor TCWSHelpInlineLayouter.Create(AData: TCWSHelpLayoutData; AMeasurer: TCWSHelpTextMeasurer);
begin
  inherited Create;
  FData := AData;
  FMeasurer := AMeasurer;
  FItems := TList<TItem>.Create;
  FTokens := TList<TToken>.Create;
  FPlaced := TList<TPlaced>.Create;
end;

destructor TCWSHelpInlineLayouter.Destroy;
begin
  FPlaced.Free;
  FTokens.Free;
  FItems.Free;
  inherited;
end;

procedure TCWSHelpInlineLayouter.Clear;
begin
  FItems.Clear;
  FTokens.Clear;
  FPlaced.Clear;
  FTokensValid := False;
end;

function TCWSHelpInlineLayouter.IsEmpty: Boolean;
begin
  Result := FItems.Count = 0;
end;

procedure TCWSHelpInlineLayouter.AddItem(const AItem: TItem);
begin
  FItems.Add(AItem);
  FTokensValid := False;
end;

procedure TCWSHelpInlineLayouter.AddText(const AText: string; const AFont: TCWSHelpFont;
  ALinkIndex: Integer; APreserveSpaces: Boolean; ABackColor: TAlphaColor; ABackRadius,
  ABackPadding: Single);
var
  LItem: TItem;
  LLast: Integer;
begin
  if AText = '' then
    Exit;
  LLast := FItems.Count - 1;
  // Merge with the previous item when the style is identical.
  if (LLast >= 0) and (FItems[LLast].Kind = ikText) and (FItems[LLast].Font = AFont) and
    (FItems[LLast].LinkIndex = ALinkIndex) and (FItems[LLast].PreserveSpaces = APreserveSpaces) and
    (FItems[LLast].BackColor = ABackColor) then
  begin
    LItem := FItems[LLast];
    LItem.Text := LItem.Text + AText;
    FItems[LLast] := LItem;
    FTokensValid := False;
    Exit;
  end;
  LItem := Default(TItem);
  LItem.Kind := ikText;
  LItem.Text := AText;
  LItem.Font := AFont;
  LItem.FontKey := AFont.MetricsKey;
  LItem.LinkIndex := ALinkIndex;
  LItem.PreserveSpaces := APreserveSpaces;
  LItem.BackColor := ABackColor;
  LItem.BackRadius := ABackRadius;
  LItem.BackPadding := ABackPadding;
  AddItem(LItem);
end;

procedure TCWSHelpInlineLayouter.AddImage(const AImage: ICWSHelpImage; const ASource, AAlt: string;
  AWidth, AHeight: Single; const AFont: TCWSHelpFont; ALinkIndex: Integer);
var
  LItem: TItem;
begin
  LItem := Default(TItem);
  LItem.Kind := ikImage;
  LItem.Font := AFont;
  LItem.FontKey := AFont.MetricsKey;
  LItem.LinkIndex := ALinkIndex;
  LItem.Image := AImage;
  LItem.ImageSource := ASource;
  LItem.ImageAlt := AAlt;
  LItem.ImageWidth := Max(1, AWidth);
  LItem.ImageHeight := Max(1, AHeight);
  LItem.BackColor := TAlphaColors.Null;
  AddItem(LItem);
end;

procedure TCWSHelpInlineLayouter.AddBreak(const AFont: TCWSHelpFont);
var
  LItem: TItem;
begin
  LItem := Default(TItem);
  LItem.Kind := ikBreak;
  LItem.Font := AFont;
  LItem.FontKey := AFont.MetricsKey;
  LItem.LinkIndex := -1;
  LItem.BackColor := TAlphaColors.Null;
  AddItem(LItem);
end;

procedure TCWSHelpInlineLayouter.AddToken(AKind: TTokenKind; AItemIndex: Integer;
  const AText: string; AWidth: Single);
var
  LToken: TToken;
begin
  LToken.Kind := AKind;
  LToken.ItemIndex := AItemIndex;
  LToken.Text := AText;
  LToken.Width := AWidth;
  FTokens.Add(LToken);
end;

procedure TCWSHelpInlineLayouter.EnsureTokens;
var
  LItemIndex, LPos, LStart: Integer;
  LItem: TItem;
  LIsSpace: Boolean;
  LText: string;
begin
  if FTokensValid then
    Exit;
  FTokens.Clear;
  for LItemIndex := 0 to FItems.Count - 1 do
  begin
    LItem := FItems[LItemIndex];
    case LItem.Kind of
      ikBreak:
        AddToken(tkBreak, LItemIndex, '', 0);
      ikImage:
        AddToken(tkImage, LItemIndex, '', LItem.ImageWidth);
      ikText:
        begin
          LPos := 1;
          while LPos <= Length(LItem.Text) do
          begin
            LStart := LPos;
            LIsSpace := LItem.Text[LPos] = ' ';
            while (LPos <= Length(LItem.Text)) and ((LItem.Text[LPos] = ' ') = LIsSpace) do
              Inc(LPos);
            LText := Copy(LItem.Text, LStart, LPos - LStart);
            if LIsSpace then
            begin
              if not LItem.PreserveSpaces then
                LText := ' ';
              AddToken(tkSpace, LItemIndex, LText, FMeasurer.TextWidth(LItem.FontKey, LItem.Font, LText));
            end
            else
              AddToken(tkWord, LItemIndex, LText, FMeasurer.TextWidth(LItem.FontKey, LItem.Font, LText));
          end;
        end;
    end;
  end;
  FTokensValid := True;
end;

procedure TCWSHelpInlineLayouter.ImageSize(const AItem: TItem; out AWidth, AHeight: Single);
begin
  AWidth := AItem.ImageWidth;
  AHeight := AItem.ImageHeight;
  if (FWidth > 0) and (AWidth > FWidth) then
  begin
    AHeight := AHeight * FWidth / AWidth;
    AWidth := FWidth;
  end;
end;

function TCWSHelpInlineLayouter.TokenWidth(AIndex: Integer): Single;
var
  LHeight: Single;
begin
  if FTokens[AIndex].Kind = tkImage then
    ImageSize(FItems[FTokens[AIndex].ItemIndex], Result, LHeight)
  else
    Result := FTokens[AIndex].Width;
end;

procedure TCWSHelpInlineLayouter.Place(ATokenIndex: Integer; const AText: string; AWidth: Single);
var
  LPlaced: TPlaced;
begin
  LPlaced.TokenIndex := ATokenIndex;
  LPlaced.ItemIndex := FTokens[ATokenIndex].ItemIndex;
  LPlaced.Text := AText;
  LPlaced.X := FLineWidth;
  LPlaced.Width := AWidth;
  FPlaced.Add(LPlaced);
  FLineWidth := FLineWidth + AWidth;
end;

procedure TCWSHelpInlineLayouter.PlaceGroup(AFirst, ALast: Integer);
var
  LIndex, LCount: Integer;
  LToken: TToken;
  LWidth: Single;
  LRemaining, LPart: string;
  LFont: TCWSHelpFont;
begin
  for LIndex := AFirst to ALast do
  begin
    LToken := FTokens[LIndex];
    LWidth := TokenWidth(LIndex);
    if FLineWidth + LWidth <= FWidth + WidthEpsilon then
    begin
      Place(LIndex, LToken.Text, LWidth);
      Continue;
    end;
    if (LToken.Kind = tkImage) or (LWidth <= FWidth + WidthEpsilon) then
    begin
      if FPlaced.Count > 0 then
        FlushLine(False, False);
      Place(LIndex, LToken.Text, LWidth);
      Continue;
    end;
    // Over-long word: break by characters.
    LFont := FItems[LToken.ItemIndex].Font;
    LRemaining := LToken.Text;
    while LRemaining <> '' do
    begin
      LCount := FMeasurer.FitChars(LFont, LRemaining, FWidth - FLineWidth);
      if LCount = 0 then
      begin
        if FPlaced.Count > 0 then
        begin
          FlushLine(False, False);
          Continue;
        end;
        LCount := 1;
        if (Length(LRemaining) > 1) and LRemaining[1].IsHighSurrogate then
          LCount := 2;
      end;
      LPart := Copy(LRemaining, 1, LCount);
      LRemaining := Copy(LRemaining, LCount + 1, MaxInt);
      Place(LIndex, LPart, FMeasurer.TextWidthUncached(LFont, LPart));
      if LRemaining <> '' then
        FlushLine(False, False);
    end;
  end;
end;

function TCWSHelpInlineLayouter.Layout(AX, AY, AWidth: Single; AAlign: TCWSHelpTableAlign;
  ALineHeight: Single; const ABaseFont: TCWSHelpFont): Single;
var
  LIndex, LGroupEnd, LPendingSpace: Integer;
  LGroupWidth, LSpaceWidth: Single;
begin
  EnsureTokens;
  FLeft := AX;
  FWidth := Max(AWidth, 1);
  FCurrentY := AY;
  FLineWidth := 0;
  FAlign := AAlign;
  FLineHeight := ALineHeight;
  FBaseFont := ABaseFont;
  FPlaced.Clear;
  LPendingSpace := -1;
  LIndex := 0;
  while LIndex < FTokens.Count do
  begin
    case FTokens[LIndex].Kind of
      tkBreak:
        begin
          FlushLine(False, True);
          LPendingSpace := -1;
          Inc(LIndex);
          Continue;
        end;
      tkSpace:
        begin
          if FPlaced.Count > 0 then
            LPendingSpace := LIndex;
          Inc(LIndex);
          Continue;
        end;
    end;

    // A group is a sequence of words without break opportunities inside;
    // images are break opportunities on both sides.
    LGroupEnd := LIndex;
    LGroupWidth := TokenWidth(LIndex);
    while (LGroupEnd + 1 < FTokens.Count) and (FTokens[LGroupEnd + 1].Kind = tkWord) and
      (FTokens[LGroupEnd].Kind = tkWord) do
    begin
      Inc(LGroupEnd);
      LGroupWidth := LGroupWidth + TokenWidth(LGroupEnd);
    end;

    if LPendingSpace >= 0 then
      LSpaceWidth := FTokens[LPendingSpace].Width
    else
      LSpaceWidth := 0;
    if (FPlaced.Count = 0) or (FLineWidth + LSpaceWidth + LGroupWidth <= FWidth + WidthEpsilon) then
    begin
      if (LPendingSpace >= 0) and (FPlaced.Count > 0) then
        Place(LPendingSpace, FTokens[LPendingSpace].Text, LSpaceWidth);
    end
    else
      FlushLine(LPendingSpace >= 0, False);
    PlaceGroup(LIndex, LGroupEnd);
    LPendingSpace := -1;
    LIndex := LGroupEnd + 1;
  end;
  if FPlaced.Count > 0 then
    FlushLine(False, False);
  Result := FCurrentY - AY;
end;

procedure TCWSHelpInlineLayouter.FlushLine(AAddSpace, AHardBreak: Boolean);
var
  LIndex, LMerge: Integer;
  LMaxAscent, LMaxDescent, LLeading, LLineHeight, LBaseline, LOffset, LWidth, LHeight: Single;
  LMetrics, LBaseMetrics: TCWSHelpTextMetrics;
  LPlaced: TPlaced;
  LItem: TItem;
  LRun: TCWSHelpRun;
  LLine: TCWSHelpLine;
  LText: string;
  LLeft: Single;
begin
  LBaseMetrics := FMeasurer.FontMetrics(FBaseFont);
  LMaxAscent := 0;
  LMaxDescent := 0;
  if FPlaced.Count = 0 then
  begin
    LMaxAscent := LBaseMetrics.Ascent;
    LMaxDescent := LBaseMetrics.Descent;
  end;
  for LPlaced in FPlaced do
  begin
    LItem := FItems[LPlaced.ItemIndex];
    if LItem.Kind = ikImage then
    begin
      ImageSize(LItem, LWidth, LHeight);
      LMaxAscent := Max(LMaxAscent, LHeight);
    end
    else
    begin
      LMetrics := FMeasurer.FontMetrics(LItem.Font);
      LMaxAscent := Max(LMaxAscent, LMetrics.Ascent);
      LMaxDescent := Max(LMaxDescent, LMetrics.Descent);
    end;
  end;
  LLeading := Max(0, (FLineHeight - 1) * LBaseMetrics.Height);
  LLineHeight := LMaxAscent + LMaxDescent + LLeading;
  LBaseline := FCurrentY + LLeading / 2 + LMaxAscent;

  case FAlign of
    htaCenter: LOffset := Max(0, (FWidth - FLineWidth) / 2);
    htaRight: LOffset := Max(0, FWidth - FLineWidth);
  else
    LOffset := 0;
  end;

  LLine.Rect := TRectF.Create(FLeft, FCurrentY, FLeft + FWidth, FCurrentY + LLineHeight);
  LLine.Baseline := LBaseline;
  LLine.FirstRun := FData.RunCount;
  LLine.TextStart := FData.TextLength;

  LIndex := 0;
  while LIndex < FPlaced.Count do
  begin
    LPlaced := FPlaced[LIndex];
    LItem := FItems[LPlaced.ItemIndex];
    LRun := Default(TCWSHelpRun);
    LRun.Font := LItem.Font;
    LRun.LinkIndex := LItem.LinkIndex;
    LRun.LineIndex := FData.LineCount;
    LRun.Baseline := LBaseline;
    LRun.TextStart := FData.TextLength;
    LLeft := FLeft + LOffset + LPlaced.X;
    if LItem.Kind = ikImage then
    begin
      ImageSize(LItem, LWidth, LHeight);
      LRun.Kind := hrkImage;
      LRun.Image := LItem.Image;
      LRun.ImageSource := LItem.ImageSource;
      LRun.ImageAlt := LItem.ImageAlt;
      LRun.Rect := TRectF.Create(LLeft, LBaseline - LHeight, LLeft + LWidth, LBaseline);
      FData.AddRun(LRun);
      Inc(LIndex);
      Continue;
    end;
    LText := LPlaced.Text;
    LWidth := LPlaced.Width;
    LMerge := LIndex + 1;
    while (LMerge < FPlaced.Count) and (FPlaced[LMerge].ItemIndex = LPlaced.ItemIndex) do
    begin
      LText := LText + FPlaced[LMerge].Text;
      LWidth := FPlaced[LMerge].X + FPlaced[LMerge].Width - LPlaced.X;
      Inc(LMerge);
    end;
    LMetrics := FMeasurer.FontMetrics(LItem.Font);
    LRun.Kind := hrkText;
    LRun.Text := LText;
    LRun.TextLength := Length(LText);
    LRun.Rect := TRectF.Create(LLeft, LBaseline - LMetrics.Ascent, LLeft + LWidth,
      LBaseline + LMetrics.Descent);
    if not CWSHelpIsNullColor(LItem.BackColor) then
      FData.AddDecoration(TCWSHelpDecoration.Fill(TRectF.Create(LRun.Rect.Left - LItem.BackPadding,
        LRun.Rect.Top, LRun.Rect.Right + LItem.BackPadding, LRun.Rect.Bottom), LItem.BackColor,
        LItem.BackRadius));
    FData.AddRun(LRun);
    FData.AppendText(LText);
    LIndex := LMerge;
  end;

  LLine.RunCount := FData.RunCount - LLine.FirstRun;
  LLine.TextEnd := FData.TextLength;
  FData.AddLine(LLine);
  FData.UpdateMaxRight(FLeft + LOffset + FLineWidth);
  if AHardBreak then
    FData.AppendText(#10)
  else if AAddSpace then
    FData.AppendText(' ');
  FCurrentY := FCurrentY + LLineHeight;
  FPlaced.Clear;
  FLineWidth := 0;
end;

procedure TCWSHelpInlineLayouter.MeasureContent(out AMinWidth, AMaxWidth: Single);
var
  LToken: TToken;
  LCurrent, LGroup: Single;
begin
  EnsureTokens;
  AMinWidth := 0;
  AMaxWidth := 0;
  LCurrent := 0;
  LGroup := 0;
  for LToken in FTokens do
    case LToken.Kind of
      tkWord:
        begin
          LGroup := LGroup + LToken.Width;
          LCurrent := LCurrent + LToken.Width;
        end;
      tkSpace:
        begin
          AMinWidth := Max(AMinWidth, LGroup);
          LGroup := 0;
          LCurrent := LCurrent + LToken.Width;
        end;
      tkImage:
        begin
          AMinWidth := Max(AMinWidth, Max(LGroup, LToken.Width));
          LGroup := 0;
          LCurrent := LCurrent + LToken.Width;
        end;
      tkBreak:
        begin
          AMinWidth := Max(AMinWidth, LGroup);
          AMaxWidth := Max(AMaxWidth, LCurrent);
          LGroup := 0;
          LCurrent := 0;
        end;
    end;
  AMinWidth := Max(AMinWidth, LGroup);
  AMaxWidth := Max(AMaxWidth, LCurrent);
end;

function TCWSHelpInlineLayouter.LayoutPreformatted(const ALines: TArray<string>;
  const AFont: TCWSHelpFont; AX, AY, AWidth, ALineHeight: Single; AWrap: Boolean;
  out ANeededWidth: Single; const ALineSpans: TArray<TCWSHelpStyledSpans>): Single;
var
  LMetrics: TCWSHelpTextMetrics;
  LLeading, LLineHeight, LY, LX: Single;
  LLineIndex, LCount, LOffset, LSpanIndex: Integer;
  LText, LPart, LFontKey: string;
  LLine: TCWSHelpLine;
  LFirstPiece: Boolean;
  LSpans: TCWSHelpStyledSpans;

  procedure EmitRun(const ARunText: string; const ARunFont: TCWSHelpFont);
  var
    LRun: TCWSHelpRun;
    LRunWidth: Single;
  begin
    if ARunText = '' then
      Exit;
    LRunWidth := FMeasurer.TextWidth(ARunFont.MetricsKey, ARunFont, ARunText);
    LRun := Default(TCWSHelpRun);
    LRun.Kind := hrkText;
    LRun.Text := ARunText;
    LRun.Font := ARunFont;
    LRun.LinkIndex := -1;
    LRun.LineIndex := FData.LineCount;
    LRun.Baseline := LLine.Baseline;
    LRun.TextStart := FData.TextLength;
    LRun.TextLength := Length(ARunText);
    LRun.Rect := TRectF.Create(LX, LLine.Baseline - LMetrics.Ascent, LX + LRunWidth,
      LLine.Baseline + LMetrics.Descent);
    FData.AddRun(LRun);
    FData.AppendText(ARunText);
    LX := LX + LRunWidth;
  end;

  /// Emits LPart (which starts at 0-based line offset LOffset) split at span borders.
  procedure EmitPiece;
  var
    LPos, LEnd, LSpanStart, LSpanEnd: Integer;
  begin
    if Length(LSpans) = 0 then
    begin
      EmitRun(LPart, AFont);
      Exit;
    end;
    LPos := LOffset;
    LEnd := LOffset + Length(LPart);
    while LPos < LEnd do
    begin
      while (LSpanIndex < Length(LSpans)) and
        (LSpans[LSpanIndex].StartPos + LSpans[LSpanIndex].Length <= LPos) do
        Inc(LSpanIndex);
      if LSpanIndex >= Length(LSpans) then
      begin
        EmitRun(Copy(LPart, LPos - LOffset + 1, LEnd - LPos), AFont);
        Break;
      end;
      LSpanStart := LSpans[LSpanIndex].StartPos;
      LSpanEnd := Min(LEnd, LSpanStart + LSpans[LSpanIndex].Length);
      if LSpanStart > LPos then
      begin
        // unstyled gap before the next span
        LSpanStart := Min(LSpanStart, LEnd);
        EmitRun(Copy(LPart, LPos - LOffset + 1, LSpanStart - LPos), AFont);
        LPos := LSpanStart;
      end
      else
      begin
        EmitRun(Copy(LPart, LPos - LOffset + 1, LSpanEnd - LPos), LSpans[LSpanIndex].Font);
        LPos := LSpanEnd;
      end;
    end;
  end;

begin
  LMetrics := FMeasurer.FontMetrics(AFont);
  LLeading := Max(0, (ALineHeight - 1) * LMetrics.Height);
  LLineHeight := LMetrics.Height + LLeading;
  LFontKey := AFont.MetricsKey;
  LY := AY;
  ANeededWidth := 0;
  for LLineIndex := 0 to High(ALines) do
  begin
    if LLineIndex > 0 then
      FData.AppendText(#10);
    LText := ALines[LLineIndex];
    if LLineIndex < Length(ALineSpans) then
      LSpans := ALineSpans[LLineIndex]
    else
      LSpans := nil;
    LSpanIndex := 0;
    LOffset := 0;
    LFirstPiece := True;
    repeat
      LPart := LText;
      if AWrap and (LText <> '') and (FMeasurer.TextWidth(LFontKey, AFont, LText) > AWidth) then
      begin
        LCount := Max(1, FMeasurer.FitChars(AFont, LText, AWidth));
        LPart := Copy(LText, 1, LCount);
      end;
      LText := Copy(LText, Length(LPart) + 1, MaxInt);
      if (LPart = '') and not LFirstPiece then
        Break;
      LLine := Default(TCWSHelpLine);
      LLine.Rect := TRectF.Create(AX, LY, AX + AWidth, LY + LLineHeight);
      LLine.Baseline := LY + LLeading / 2 + LMetrics.Ascent;
      LLine.FirstRun := FData.RunCount;
      LLine.TextStart := FData.TextLength;
      if LPart <> '' then
      begin
        LX := AX;
        EmitPiece;
        ANeededWidth := Max(ANeededWidth, LX - AX);
      end;
      Inc(LOffset, Length(LPart));
      LLine.RunCount := FData.RunCount - LLine.FirstRun;
      LLine.TextEnd := FData.TextLength;
      FData.AddLine(LLine);
      LY := LY + LLineHeight;
      LFirstPiece := False;
    until LText = '';
  end;
  Result := LY - AY;
end;

end.
