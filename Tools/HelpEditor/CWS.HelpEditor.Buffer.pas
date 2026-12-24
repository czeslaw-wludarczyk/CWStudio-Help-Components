unit CWS.HelpEditor.Buffer;

{ Text of one topic file in the help editor. The text in memory uses LF only;
  the encoding, the BOM and the line endings of the file are remembered and
  written back. Files are written to a temporary file that then replaces the
  target, so a failed save never leaves half a file. No UI. }

interface

uses
  System.SysUtils,
  CWS.HelpEditor.Markdown, CWS.HelpEditor.History;

type
  ECWSHelpEditorError = class(Exception);

  TCWSHelpTextEncoding = (hteUtf8, hteUtf8Bom, hteUtf16LE, hteUtf16BE, hteAnsi);
  TCWSHelpLineEnding = (hleCRLF, hleLF, hleCR);

  /// <summary>How a text is stored on disk.</summary>
  TCWSHelpTextFormat = record
    Encoding: TCWSHelpTextEncoding;
    /// Ending used for new lines (the most frequent one of the file).
    LineEnding: TCWSHelpLineEnding;
    /// Ending of every line of the saved text; files may mix them.
    Endings: TArray<TCWSHelpLineEnding>;
    class function CreateDefault: TCWSHelpTextFormat; static;
    function Description: string;
  end;

  /// <summary>What the user saw of a text when another topic was opened.</summary>
  TCWSHelpTextView = record
    SelStart: Integer;
    SelLength: Integer;
    ScrollX: Single;
    ScrollY: Single;
  end;

  TCWSHelpTextBuffer = class
  private
    FFileName: string;
    FText: string;
    FSavedText: string;
    FFormat: TCWSHelpTextFormat;
    FDiskBytes: TBytes;
    FDiskExists: Boolean;
    FCreateOnSave: Boolean;
    FMovedFrom: string;
    FMovedBytes: TBytes;
    FReadOnly: Boolean;
    FHistory: TCWSHelpTextHistory;
    FView: TCWSHelpTextView;
    procedure SetText(const AValue: string);
  public
    constructor Create(const AFileName: string);
    destructor Destroy; override;
    /// <summary>Reads the file; a missing one gives an empty text and
    /// the undo steps are gone.</summary>
    procedure Load(const APhysicalName: string);
    /// <summary>Writes the text; the caller has checked ChangedOnDisk.</summary>
    procedure Save(const APhysicalName: string);
    /// <summary>True when the file is not the one that was loaded or saved
    /// last (changed, deleted or created by another program).</summary>
    function ChangedOnDisk(const APhysicalName: string): Boolean;
    /// <summary>The text goes to another file with the next Save. When it is on
    /// disk the old file is remembered (see MovedFrom).</summary>
    procedure Rename(const ANewFileName: string);
    procedure CopyTextFrom(ASource: TCWSHelpTextBuffer);
    /// <summary>Changes a text that is not in the control now, as one step that can
    /// be taken back. The selection in View moves with the text.</summary>
    procedure Replace(const AReplacements: TArray<TCWSHelpReplacement>);
    /// <summary>The old file is gone (or stays): nothing left to do.</summary>
    procedure ForgetMove;
    function NeedsSave: Boolean;
    /// <summary>Source path (relative to the help folder, '/' separators).</summary>
    property FileName: string read FFileName;
    /// <summary>Text with LF line ends.</summary>
    property Text: string read FText write SetText;
    property Format: TCWSHelpTextFormat read FFormat;
    property DiskExists: Boolean read FDiskExists;
    /// <summary>The file is written even when its text is still empty.</summary>
    property CreateOnSave: Boolean read FCreateOnSave write FCreateOnSave;
    /// <summary>File on disk that held this text before Rename ('' = none).</summary>
    property MovedFrom: string read FMovedFrom;
    /// <summary>Content of MovedFrom as it was loaded.</summary>
    property MovedBytes: TBytes read FMovedBytes;
    /// <summary>The file cannot be written back unchanged (binary data).</summary>
    property ReadOnly: Boolean read FReadOnly;
    /// <summary>Undo steps from the loading of the file on; Save keeps them.</summary>
    property History: TCWSHelpTextHistory read FHistory;
    property View: TCWSHelpTextView read FView write FView;
  end;

/// <summary>Splits off encoding and line ends; the result has LF only.</summary>
function CWSHelpDecodeText(const ABytes: TBytes; out AFormat: TCWSHelpTextFormat): string;
/// <summary>Bytes of AText (LF). Lines that also start or end ASavedText keep
/// their line ends. Text that ANSI cannot hold is stored as UTF-8.</summary>
function CWSHelpEncodeText(const AText, ASavedText: string;
  var AFormat: TCWSHelpTextFormat): TBytes;
/// <summary>CRLF / CR -> LF.</summary>
function CWSHelpNormalizeText(const AText: string): string;
/// <summary>Writes through a temporary file in the same folder. With
/// AReplace = False an existing file is never touched (exception).</summary>
procedure CWSHelpWriteFile(const AFileName: string; const ABytes: TBytes; AReplace: Boolean);
/// <summary>Reads the whole file; False when it does not exist.</summary>
function CWSHelpReadFile(const AFileName: string; out ABytes: TBytes): Boolean;
function CWSHelpSameBytes(const A, B: TBytes): Boolean;

implementation

uses
  Winapi.Windows, System.Classes, System.Generics.Collections,
  CWS.Help.Core.Content;

const
  EndingTexts: array[TCWSHelpLineEnding] of string = (#13#10, #10, #13);
  EndingNames: array[TCWSHelpLineEnding] of string = ('CRLF', 'LF', 'CR');
  EncodingNames: array[TCWSHelpTextEncoding] of string = (
    'UTF-8', 'UTF-8 with BOM', 'UTF-16 LE', 'UTF-16 BE', 'ANSI');

function CWSHelpSameBytes(const A, B: TBytes): Boolean;
begin
  Result := (Length(A) = Length(B)) and
    ((Length(A) = 0) or CompareMem(@A[0], @B[0], Length(A)));
end;

function CWSHelpReadFile(const AFileName: string; out ABytes: TBytes): Boolean;
var
  LStream: TFileStream;
begin
  ABytes := nil;
  Result := FileExists(AFileName);
  if not Result then
    Exit;
  LStream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
  try
    SetLength(ABytes, LStream.Size);
    if Length(ABytes) > 0 then
      LStream.ReadBuffer(ABytes[0], Length(ABytes));
  finally
    LStream.Free;
  end;
end;

procedure WriteAndFlush(const AFileName: string; const ABytes: TBytes);
var
  LStream: TFileStream;
begin
  LStream := TFileStream.Create(AFileName, fmCreate);
  try
    if Length(ABytes) > 0 then
      LStream.WriteBuffer(ABytes[0], Length(ABytes));
    FlushFileBuffers(LStream.Handle);
  finally
    LStream.Free;
  end;
end;

procedure CWSHelpWriteFile(const AFileName: string; const ABytes: TBytes; AReplace: Boolean);
var
  LTemp: string;
begin
  ForceDirectories(ExtractFilePath(AFileName));
  LTemp := CWSHelpTempFileName(AFileName);
  try
    WriteAndFlush(LTemp, ABytes);
    if AReplace then
      CWSHelpReplaceFile(LTemp, AFileName)
    else if not MoveFileEx(PChar(LTemp), PChar(AFileName), MOVEFILE_WRITE_THROUGH) then
      raise ECWSHelpEditorError.CreateFmt('Cannot create "%s": %s',
        [AFileName, SysErrorMessage(GetLastError)]);
  finally
    System.SysUtils.DeleteFile(LTemp); // only left after a failure
  end;
end;

function CWSHelpNormalizeText(const AText: string): string;
begin
  Result := AText.Replace(#13#10, #10).Replace(#13, #10);
end;

{ Decoding }

function EncodingOf(AKind: TCWSHelpTextEncoding): TEncoding;
begin
  case AKind of
    hteUtf16LE: Result := TEncoding.Unicode;
    hteUtf16BE: Result := TEncoding.BigEndianUnicode;
    hteAnsi: Result := TEncoding.ANSI;
  else
    Result := TEncoding.UTF8;
  end;
end;

function EncodeRaw(const AText: string; AKind: TCWSHelpTextEncoding): TBytes;
var
  LBytes: TBytes;
begin
  LBytes := EncodingOf(AKind).GetBytes(AText);
  if AKind in [hteUtf8, hteAnsi] then
    Result := LBytes
  else
    Result := EncodingOf(AKind).GetPreamble + LBytes;
end;

function DetectEncoding(const ABytes: TBytes; out APreamble: Integer): TCWSHelpTextEncoding;
var
  LEncoding: TEncoding;
begin
  LEncoding := nil;
  APreamble := TEncoding.GetBufferEncoding(ABytes, LEncoding, TEncoding.ANSI);
  if APreamble = 0 then
    Result := hteUtf8
  else if LEncoding = TEncoding.Unicode then
    Result := hteUtf16LE
  else if LEncoding = TEncoding.BigEndianUnicode then
    Result := hteUtf16BE
  else
    Result := hteUtf8Bom;
end;

function TryDecodeRaw(const ABytes: TBytes; APreamble: Integer; AKind: TCWSHelpTextEncoding;
  out AText: string): Boolean;
begin
  try
    AText := EncodingOf(AKind).GetString(ABytes, APreamble, Length(ABytes) - APreamble);
  except
    on EEncodingError do
      AText := ''; // not this encoding: the comparison below fails
  end;
  Result := CWSHelpSameBytes(EncodeRaw(AText, AKind), ABytes);
end;

function MostFrequent(const AEndings: TArray<TCWSHelpLineEnding>): TCWSHelpLineEnding;
var
  LCounts: array[TCWSHelpLineEnding] of Integer;
  LEnding: TCWSHelpLineEnding;
begin
  FillChar(LCounts, SizeOf(LCounts), 0);
  for LEnding in AEndings do
    Inc(LCounts[LEnding]);
  Result := hleCRLF;
  for LEnding := Low(LEnding) to High(LEnding) do
    if LCounts[LEnding] > LCounts[Result] then
      Result := LEnding;
end;

function FindEndings(const AText: string): TArray<TCWSHelpLineEnding>;
var
  LList: TList<TCWSHelpLineEnding>;
  LIndex: Integer;
begin
  LList := TList<TCWSHelpLineEnding>.Create;
  try
    LIndex := 1;
    while LIndex <= Length(AText) do
    begin
      if AText[LIndex] = #10 then
        LList.Add(hleLF)
      else if AText[LIndex] = #13 then
        if (LIndex < Length(AText)) and (AText[LIndex + 1] = #10) then
        begin
          LList.Add(hleCRLF);
          Inc(LIndex);
        end
        else
          LList.Add(hleCR);
      Inc(LIndex);
    end;
    Result := LList.ToArray;
  finally
    LList.Free;
  end;
end;

function CWSHelpDecodeText(const ABytes: TBytes; out AFormat: TCWSHelpTextFormat): string;
var
  LPreamble: Integer;
begin
  AFormat := TCWSHelpTextFormat.CreateDefault;
  AFormat.Encoding := DetectEncoding(ABytes, LPreamble);
  if not TryDecodeRaw(ABytes, LPreamble, AFormat.Encoding, Result) and (LPreamble = 0) then
  begin
    AFormat.Encoding := hteAnsi;
    TryDecodeRaw(ABytes, 0, hteAnsi, Result);
  end;
  AFormat.Endings := FindEndings(Result);
  AFormat.LineEnding := MostFrequent(AFormat.Endings);
  Result := CWSHelpNormalizeText(Result);
end;

{ Encoding }

/// <summary>Always one more line than line ends (string.Split drops an empty
/// last part).</summary>
function SplitLines(const AText: string): TArray<string>;
var
  LIndex, LFrom, LTo: Integer;
begin
  SetLength(Result, AText.CountChar(#10) + 1);
  LFrom := 1;
  for LIndex := 0 to High(Result) do
  begin
    LTo := Pos(#10, AText, LFrom);
    if LTo = 0 then
      LTo := Length(AText) + 1;
    Result[LIndex] := Copy(AText, LFrom, LTo - LFrom);
    LFrom := LTo + 1;
  end;
end;

/// <summary>Ends of the lines of ALines: the known ones for the unchanged lines
/// at the start and at the end, the usual one of the file between them.</summary>
function MatchEndings(const ALines, ASaved: TArray<string>;
  const AFormat: TCWSHelpTextFormat): TArray<TCWSHelpLineEnding>;
var
  LCount, LSavedCount, LHead, LTail, LIndex: Integer;
begin
  LCount := Length(ALines) - 1; // the last line has no end
  LSavedCount := Length(AFormat.Endings);
  SetLength(Result, LCount);
  for LIndex := 0 to LCount - 1 do
    Result[LIndex] := AFormat.LineEnding;
  LHead := 0;
  while (LHead < LCount) and (LHead < LSavedCount) and (ALines[LHead] = ASaved[LHead]) do
  begin
    Result[LHead] := AFormat.Endings[LHead];
    Inc(LHead);
  end;
  LTail := 1;
  while (LCount - LTail >= LHead) and (LSavedCount - LTail >= LHead) and
    (ALines[LCount - LTail + 1] = ASaved[LSavedCount - LTail + 1]) do
  begin
    Result[LCount - LTail] := AFormat.Endings[LSavedCount - LTail];
    Inc(LTail);
  end;
end;

function CWSHelpEncodeText(const AText, ASavedText: string;
  var AFormat: TCWSHelpTextFormat): TBytes;
var
  LLines: TArray<string>;
  LEndings: TArray<TCWSHelpLineEnding>;
  LBuilder: TStringBuilder;
  LIndex: Integer;
  LText: string;
begin
  LLines := SplitLines(AText);
  LEndings := MatchEndings(LLines, SplitLines(ASavedText), AFormat);
  LBuilder := TStringBuilder.Create;
  try
    for LIndex := 0 to High(LLines) do
    begin
      LBuilder.Append(LLines[LIndex]);
      if LIndex < High(LLines) then
        LBuilder.Append(EndingTexts[LEndings[LIndex]]);
    end;
    LText := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
  AFormat.Endings := LEndings;
  if AFormat.Encoding = hteAnsi then
    if TEncoding.ANSI.GetString(TEncoding.ANSI.GetBytes(LText)) <> LText then
      AFormat.Encoding := hteUtf8;
  Result := EncodeRaw(LText, AFormat.Encoding);
end;

{ TCWSHelpTextFormat }

class function TCWSHelpTextFormat.CreateDefault: TCWSHelpTextFormat;
begin
  Result.Encoding := hteUtf8;
  Result.LineEnding := hleCRLF;
  Result.Endings := nil;
end;

function TCWSHelpTextFormat.Description: string;
begin
  Result := EncodingNames[Encoding] + ', ' + EndingNames[LineEnding];
end;

{ TCWSHelpTextBuffer }

constructor TCWSHelpTextBuffer.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
  FFormat := TCWSHelpTextFormat.CreateDefault;
  FHistory := TCWSHelpTextHistory.Create;
end;

destructor TCWSHelpTextBuffer.Destroy;
begin
  FHistory.Free;
  inherited;
end;

procedure TCWSHelpTextBuffer.Load(const APhysicalName: string);
var
  LFormat: TCWSHelpTextFormat;
begin
  FHistory.Clear;
  FDiskExists := CWSHelpReadFile(APhysicalName, FDiskBytes);
  FText := CWSHelpDecodeText(FDiskBytes, FFormat);
  FSavedText := FText;
  LFormat := FFormat;
  FReadOnly := (Pos(#0, FText) > 0) or
    not CWSHelpSameBytes(CWSHelpEncodeText(FText, FText, LFormat), FDiskBytes);
end;

procedure TCWSHelpTextBuffer.Save(const APhysicalName: string);
var
  LBytes: TBytes;
begin
  LBytes := CWSHelpEncodeText(FText, FSavedText, FFormat);
  CWSHelpWriteFile(APhysicalName, LBytes, FileExists(APhysicalName));
  FDiskBytes := LBytes;
  FDiskExists := True;
  FSavedText := FText;
  FCreateOnSave := False;
end;

function TCWSHelpTextBuffer.ChangedOnDisk(const APhysicalName: string): Boolean;
var
  LBytes: TBytes;
  LExists: Boolean;
begin
  LExists := CWSHelpReadFile(APhysicalName, LBytes);
  Result := (LExists <> FDiskExists) or not CWSHelpSameBytes(LBytes, FDiskBytes);
end;

procedure TCWSHelpTextBuffer.Rename(const ANewFileName: string);
begin
  if SameText(ANewFileName, FMovedFrom) then
  begin
    // back to the file on disk
    FDiskExists := True;
    FDiskBytes := FMovedBytes;
    ForgetMove;
  end
  else if FDiskExists then
  begin
    FMovedFrom := FFileName;
    FMovedBytes := FDiskBytes;
    FDiskExists := False;
    FDiskBytes := nil;
  end;
  FFileName := ANewFileName;
end;

procedure TCWSHelpTextBuffer.CopyTextFrom(ASource: TCWSHelpTextBuffer);
begin
  FText := ASource.FText;
  FSavedText := ASource.FSavedText;
  FFormat := ASource.FFormat;
  FCreateOnSave := True;
end;

procedure TCWSHelpTextBuffer.Replace(const AReplacements: TArray<TCWSHelpReplacement>);
var
  LEdit: TCWSHelpTextEdit;
  LStep: TCWSHelpTextStep;
begin
  if FReadOnly or (AReplacements = nil) then
    Exit;
  LEdit := TCWSHelpMarkdown.Merge(FText, AReplacements, FView.SelStart, FView.SelLength);
  LStep := Default(TCWSHelpTextStep);
  LStep.Key := -1;
  LStep.Start := LEdit.Start;
  LStep.OldText := FText.Substring(LEdit.Start, LEdit.Count);
  LStep.NewText := LEdit.NewText;
  LStep.OldSelStart := FView.SelStart;
  LStep.OldSelLength := FView.SelLength;
  LStep.NewSelStart := LEdit.SelStart;
  LStep.NewSelLength := LEdit.SelLength;
  if LStep.OldText = LStep.NewText then
    Exit;
  FHistory.Add(LStep);
  FText := TCWSHelpMarkdown.Apply(FText, LEdit);
  FView.SelStart := LEdit.SelStart;
  FView.SelLength := LEdit.SelLength;
end;

procedure TCWSHelpTextBuffer.ForgetMove;
begin
  FMovedFrom := '';
  FMovedBytes := nil;
end;

function TCWSHelpTextBuffer.NeedsSave: Boolean;
begin
  Result := FCreateOnSave or (FMovedFrom <> '') or (FText <> FSavedText);
end;

procedure TCWSHelpTextBuffer.SetText(const AValue: string);
begin
  if not FReadOnly then
    FText := CWSHelpNormalizeText(AValue);
end;

end.
