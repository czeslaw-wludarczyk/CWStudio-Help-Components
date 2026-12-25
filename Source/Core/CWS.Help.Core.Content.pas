unit CWS.Help.Core.Content;

{ Content sources: where topic files (Markdown, help.json) and resources
  (images) come from. A source addresses files by relative paths with '/'
  separators; '\' is accepted too, '.' and '..' segments are resolved and
  a path can never escape the source root. Lookups are case-insensitive in
  every source (also in folders on case-sensitive file systems).

    TCWSHelpFolderSource    - a directory on disk
    TCWSHelpZipSource       - a zip archive (file or stream), System.Zip
    TCWSHelpResourceSource  - a zip stored as RCDATA resource (TResourceStream)

  RTL only. Sources are not thread-safe. }

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, System.Zip;

type
  ECWSHelpContentError = class(Exception);

  /// <summary>Abstract read-only file system for help content.</summary>
  TCWSHelpContentSource = class abstract
  protected
    /// <summary>Opens an existing file (APath already normalised); returns
    /// nil when the file does not exist.</summary>
    function DoOpen(const APath: string): TStream; virtual; abstract;
    function DoExists(const APath: string): Boolean; virtual; abstract;
    /// <summary>All files, normalised relative paths.</summary>
    function DoListFiles: TArray<string>; virtual; abstract;
  public
    /// <summary>'\' -> '/', removes leading and duplicate '/', resolves '.'
    /// and '..' segments (never above the root). Returns '' for the root.</summary>
    class function NormalizePath(const APath: string): string; static;
    /// <summary>Resolves ARelative against the folder of ABaseFile (both
    /// source paths). Absolute URLs and 'scheme:' paths are returned as is.
    /// Example: ('guide/setup.md', '../img/a.png') -> 'img/a.png'.</summary>
    class function ResolvePath(const ABaseFile, ARelative: string): string; static;
    /// <summary>Folder part of a source path ('' for root files).</summary>
    class function ExtractDir(const APath: string): string; static;
    function Exists(const APath: string): Boolean;
    /// <summary>Opens a file for reading; the caller owns the stream.
    /// Raises ECWSHelpContentError when the file does not exist.</summary>
    function OpenStream(const APath: string): TStream;
    /// <summary>Like OpenStream but returns False (AStream = nil) when missing.</summary>
    function TryOpenStream(const APath: string; out AStream: TStream): Boolean;
    function ReadBytes(const APath: string): TBytes;
    /// <summary>Reads a text file. A BOM selects the encoding, otherwise
    /// UTF-8 is assumed (falls back to ANSI for invalid UTF-8).</summary>
    function ReadText(const APath: string): string;
    function TryReadText(const APath: string; out AText: string): Boolean;
    /// <summary>All files (sorted, '/' separators). AExtension (e.g. '.md')
    /// filters case-insensitively; '' lists everything.</summary>
    function ListFiles(const AExtension: string = ''): TArray<string>;
    /// <summary>Human-readable description (folder or archive name).</summary>
    function DisplayName: string; virtual;
  end;

  TCWSHelpFolderSource = class(TCWSHelpContentSource)
  private
    FBaseDir: string;
    FIndex: TDictionary<string, string>;
    procedure EnsureIndex;
    function PhysicalPath(const APath: string): string;
  protected
    function DoOpen(const APath: string): TStream; override;
    function DoExists(const APath: string): Boolean; override;
    function DoListFiles: TArray<string>; override;
  public
    constructor Create(const ABaseDir: string);
    destructor Destroy; override;
    /// <summary>Forgets the cached file list (call after files were added).</summary>
    procedure Refresh;
    function DisplayName: string; override;
    property BaseDir: string read FBaseDir;
  end;

  TCWSHelpZipSource = class(TCWSHelpContentSource)
  private
    FZip: TZipFile;
    FStream: TStream;
    FOwnsStream: Boolean;
    FName: string;
    /// lower-case normalised path -> zip index
    FIndex: TDictionary<string, Integer>;
    FFiles: TArray<string>;
    procedure BuildIndex;
  protected
    function DoOpen(const APath: string): TStream; override;
    function DoExists(const APath: string): Boolean; override;
    function DoListFiles: TArray<string>; override;
    procedure OpenZip(AStream: TStream; AOwnsStream: Boolean);
    constructor CreateEmpty;
  public
    /// <summary>Opens a zip file. It is kept open until the source is freed, or with
    /// AInMemory read at once and closed, so that it can be replaced meanwhile.</summary>
    constructor Create(const AFileName: string; AInMemory: Boolean = False); overload;
    /// <summary>Uses a zip in a stream; the stream must stay alive unless
    /// AOwnsStream is True (then the source frees it).</summary>
    constructor Create(AStream: TStream; AOwnsStream: Boolean); overload;
    destructor Destroy; override;
    function DisplayName: string; override;
  end;

  /// <summary>Zip archive linked into the executable as RCDATA resource,
  /// e.g. {$R 'Help.res'} built from 'HELP RCDATA "HelpPack.zip"'.</summary>
  TCWSHelpResourceSource = class(TCWSHelpZipSource)
  public
    /// <summary>AInstance = 0 means HInstance (the module of this unit;
    /// pass the package/module handle when the resource lives elsewhere).
    /// Raises ECWSHelpContentError when the resource does not exist.</summary>
    constructor Create(const AResourceName: string; AInstance: HMODULE = 0); reintroduce;
    class function ResourceExists(const AResourceName: string; AInstance: HMODULE = 0): Boolean; static;
  end;

type
  /// <summary>Returns the folder of the project that is open in the IDE, '' when
  /// there is none.</summary>
  TCWSHelpDesignFolderFunc = function: string;

/// <summary>The design-time packages register here what relative paths mean in
/// the designer. The runtime packages know nothing about the IDE.</summary>
procedure CWSHelpRegisterDesignFolder(AFunc: TCWSHelpDesignFolderFunc);
procedure CWSHelpUnregisterDesignFolder(AFunc: TCWSHelpDesignFolderFunc);
/// <summary>APath as the controls open it. At run time it is unchanged, so a
/// relative path belongs to the current directory. In the designer (ADesigning) a
/// relative path belongs to the folder of the project.</summary>
function CWSHelpResolvePath(const APath: string; ADesigning: Boolean): string;
/// <summary>Reads a text file (UTF-8, BOM respected) and closes it. Never raises:
/// False = AText is a short Markdown page with the reason.</summary>
function CWSHelpLoadTextFile(const AFileName: string; out AText: string): Boolean;
/// <summary>A page with a heading and a text, for messages in the viewer.</summary>
function CWSHelpMessagePage(const ATitle, AText: string): string;
/// <summary>Name for a temporary file in the folder of AFileName.</summary>
function CWSHelpTempFileName(const AFileName: string): string;
/// <summary>Moves ASource over ATarget (same folder) in one step; on failure
/// raises ECWSHelpContentError and leaves ATarget as it was.</summary>
procedure CWSHelpReplaceFile(const ASource, ATarget: string);

implementation

uses
  {$IFDEF MSWINDOWS}
  Winapi.Windows,
  {$ENDIF}
  {$IFDEF POSIX}
  Posix.Stdio,
  {$ENDIF}
  System.Types, System.IOUtils, System.Generics.Defaults;

var
  GDesignFolders: TArray<TCWSHelpDesignFolderFunc>;

procedure CWSHelpRegisterDesignFolder(AFunc: TCWSHelpDesignFolderFunc);
begin
  SetLength(GDesignFolders, Length(GDesignFolders) + 1);
  GDesignFolders[High(GDesignFolders)] := AFunc;
end;

procedure CWSHelpUnregisterDesignFolder(AFunc: TCWSHelpDesignFolderFunc);
var
  LIndex: Integer;
begin
  for LIndex := High(GDesignFolders) downto 0 do
    if @GDesignFolders[LIndex] = @AFunc then
      Delete(GDesignFolders, LIndex, 1);
end;

function CWSHelpResolvePath(const APath: string; ADesigning: Boolean): string;
var
  LFolder: string;
begin
  Result := APath;
  if not ADesigning or (APath = '') or (Length(GDesignFolders) = 0) or
    TPath.IsPathRooted(APath) then
    Exit;
  LFolder := GDesignFolders[0]();
  if LFolder <> '' then
    Result := ExpandFileName(TPath.Combine(LFolder, APath));
end;

function CWSHelpMessagePage(const ATitle, AText: string): string;
begin
  Result := '# ' + ATitle + sLineBreak + sLineBreak + AText;
end;

function CWSHelpTempFileName(const AFileName: string): string;
var
  LGuid: TGUID;
begin
  CreateGUID(LGuid);
  Result := AFileName + '.' + Copy(GUIDToString(LGuid), 2, 8) + '.tmp';
end;

procedure CWSHelpReplaceFile(const ASource, ATarget: string);
var
  LMoved: Boolean;
begin
{$IFDEF MSWINDOWS}
  LMoved := MoveFileEx(PChar(ASource), PChar(ATarget),
    MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH);
{$ELSE}
  LMoved := RenameFile(ASource, ATarget); // rename() replaces the target
{$ENDIF}
  if not LMoved then
    raise ECWSHelpContentError.CreateFmt('Cannot replace "%s": %s',
      [ATarget, SysErrorMessage(GetLastError)]);
end;

/// <summary>All bytes of a file, which others may write or replace meanwhile.</summary>
function ReadFileBytes(const AFileName: string): TBytes;
var
  LStream: TFileStream;
begin
  LStream := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Result, LStream.Size);
    if Length(Result) > 0 then
      LStream.ReadBuffer(Result[0], Length(Result));
  finally
    LStream.Free;
  end;
end;

{ TCWSHelpContentSource }

class function TCWSHelpContentSource.NormalizePath(const APath: string): string;
var
  LParts: TArray<string>;
  LStack: TList<string>;
  LPart: string;
begin
  LParts := APath.Replace('\', '/').Split(['/']);
  LStack := TList<string>.Create;
  try
    for LPart in LParts do
    begin
      if (LPart = '') or (LPart = '.') then
        Continue;
      if LPart = '..' then
      begin
        if LStack.Count > 0 then
          LStack.Delete(LStack.Count - 1);
        Continue;
      end;
      LStack.Add(LPart);
    end;
    Result := string.Join('/', LStack.ToArray);
  finally
    LStack.Free;
  end;
end;

class function TCWSHelpContentSource.ExtractDir(const APath: string): string;
var
  LNormalized: string;
  LSlash: Integer;
begin
  LNormalized := NormalizePath(APath);
  LSlash := LNormalized.LastIndexOf('/');
  if LSlash < 0 then
    Result := ''
  else
    Result := LNormalized.Substring(0, LSlash);
end;

function IsAbsoluteUrl(const APath: string): Boolean;
var
  LColon, LIndex: Integer;
begin
  // "scheme:" with a scheme of 2+ letters (a single letter is a drive)
  LColon := APath.IndexOf(':');
  if LColon < 2 then
    Exit(False);
  for LIndex := 1 to LColon do
    if not CharInSet(APath[LIndex], ['a'..'z', 'A'..'Z', '0'..'9', '+', '-', '.']) then
      Exit(False);
  Result := True;
end;

class function TCWSHelpContentSource.ResolvePath(const ABaseFile, ARelative: string): string;
var
  LRelative, LDir: string;
  LCut: Integer;
begin
  LRelative := ARelative;
  if IsAbsoluteUrl(LRelative) then
    Exit(LRelative);
  // drop query / fragment
  LCut := LRelative.IndexOfAny(['?', '#']);
  if LCut >= 0 then
    LRelative := LRelative.Substring(0, LCut);
  if LRelative.StartsWith('/') or LRelative.StartsWith('\') then
    Exit(NormalizePath(LRelative));
  LDir := ExtractDir(ABaseFile);
  if LDir = '' then
    Result := NormalizePath(LRelative)
  else
    Result := NormalizePath(LDir + '/' + LRelative);
end;

function TCWSHelpContentSource.Exists(const APath: string): Boolean;
var
  LPath: string;
begin
  LPath := NormalizePath(APath);
  Result := (LPath <> '') and DoExists(LPath);
end;

function TCWSHelpContentSource.TryOpenStream(const APath: string; out AStream: TStream): Boolean;
var
  LPath: string;
begin
  LPath := NormalizePath(APath);
  if LPath = '' then
    AStream := nil
  else
    AStream := DoOpen(LPath);
  Result := AStream <> nil;
end;

function TCWSHelpContentSource.OpenStream(const APath: string): TStream;
begin
  if not TryOpenStream(APath, Result) then
    raise ECWSHelpContentError.CreateFmt('Help file "%s" not found in %s', [APath, DisplayName]);
end;

function TCWSHelpContentSource.ReadBytes(const APath: string): TBytes;
var
  LStream: TStream;
begin
  LStream := OpenStream(APath);
  try
    SetLength(Result, LStream.Size - LStream.Position);
    if Length(Result) > 0 then
      LStream.ReadBuffer(Result[0], Length(Result));
  finally
    LStream.Free;
  end;
end;

function DecodeText(const ABytes: TBytes): string;
var
  LEncoding: TEncoding;
  LPreamble: Integer;
begin
  LEncoding := nil;
  LPreamble := TEncoding.GetBufferEncoding(ABytes, LEncoding, TEncoding.UTF8);
  try
    Result := LEncoding.GetString(ABytes, LPreamble, Length(ABytes) - LPreamble);
  except
    on EEncodingError do
      Result := TEncoding.ANSI.GetString(ABytes, LPreamble, Length(ABytes) - LPreamble);
  end;
  if (Result = '') and (Length(ABytes) - LPreamble > 0) then
    Result := TEncoding.ANSI.GetString(ABytes, LPreamble, Length(ABytes) - LPreamble);
end;

function CWSHelpLoadTextFile(const AFileName: string; out AText: string): Boolean;
begin
  Result := FileExists(AFileName);
  if not Result then
  begin
    AText := CWSHelpMessagePage('Help file not found',
      'The file `' + AFileName + '` does not exist.');
    Exit;
  end;
  try
    AText := DecodeText(ReadFileBytes(AFileName));
  except
    on E: Exception do
    begin
      Result := False;
      AText := CWSHelpMessagePage('Help file cannot be loaded', E.Message);
    end;
  end;
end;

function TCWSHelpContentSource.ReadText(const APath: string): string;
begin
  Result := DecodeText(ReadBytes(APath));
end;

function TCWSHelpContentSource.TryReadText(const APath: string; out AText: string): Boolean;
var
  LStream: TStream;
  LBytes: TBytes;
begin
  AText := '';
  Result := TryOpenStream(APath, LStream);
  if not Result then
    Exit;
  try
    SetLength(LBytes, LStream.Size - LStream.Position);
    if Length(LBytes) > 0 then
      LStream.ReadBuffer(LBytes[0], Length(LBytes));
  finally
    LStream.Free;
  end;
  AText := DecodeText(LBytes);
end;

function TCWSHelpContentSource.ListFiles(const AExtension: string): TArray<string>;
var
  LAll: TArray<string>;
  LList: TList<string>;
  LFile: string;
begin
  LAll := DoListFiles;
  LList := TList<string>.Create;
  try
    for LFile in LAll do
      if (AExtension = '') or SameText(ExtractFileExt(LFile), AExtension) then
        LList.Add(LFile);
    LList.Sort(TComparer<string>.Construct(
      function(const A, B: string): Integer
      begin
        Result := CompareText(A, B);
      end));
    Result := LList.ToArray;
  finally
    LList.Free;
  end;
end;

function TCWSHelpContentSource.DisplayName: string;
begin
  Result := ClassName;
end;

{ TCWSHelpFolderSource }

constructor TCWSHelpFolderSource.Create(const ABaseDir: string);
begin
  inherited Create;
  FBaseDir := ExcludeTrailingPathDelimiter(TPath.GetFullPath(ABaseDir));
end;

destructor TCWSHelpFolderSource.Destroy;
begin
  FIndex.Free;
  inherited;
end;

function TCWSHelpFolderSource.DisplayName: string;
begin
  Result := FBaseDir;
end;

procedure TCWSHelpFolderSource.Refresh;
begin
  FreeAndNil(FIndex);
end;

procedure TCWSHelpFolderSource.EnsureIndex;
var
  LFile, LRelative: string;
begin
  if FIndex <> nil then
    Exit;
  FIndex := TDictionary<string, string>.Create;
  if not TDirectory.Exists(FBaseDir) then
    Exit;
  for LFile in TDirectory.GetFiles(FBaseDir, '*', TSearchOption.soAllDirectories) do
  begin
    LRelative := NormalizePath(ExtractRelativePath(IncludeTrailingPathDelimiter(FBaseDir), LFile));
    FIndex.AddOrSetValue(LRelative.ToLower, LRelative);
  end;
end;

function TCWSHelpFolderSource.PhysicalPath(const APath: string): string;
var
  LActual: string;
begin
  Result := TPath.Combine(FBaseDir, APath.Replace('/', PathDelim));
  if TFile.Exists(Result) then
    Exit;
  // case-insensitive fallback (Linux / macOS case-sensitive volumes)
  EnsureIndex;
  if FIndex.TryGetValue(APath.ToLower, LActual) then
    Result := TPath.Combine(FBaseDir, LActual.Replace('/', PathDelim))
  else
    Result := '';
end;

function TCWSHelpFolderSource.DoExists(const APath: string): Boolean;
begin
  Result := PhysicalPath(APath) <> '';
end;

function TCWSHelpFolderSource.DoOpen(const APath: string): TStream;
var
  LFile: string;
begin
  LFile := PhysicalPath(APath);
  if (LFile = '') or not TFile.Exists(LFile) then
    Exit(nil);
  Result := TFileStream.Create(LFile, fmOpenRead or fmShareDenyWrite);
end;

function TCWSHelpFolderSource.DoListFiles: TArray<string>;
begin
  Refresh;
  EnsureIndex;
  Result := FIndex.Values.ToArray;
end;

{ TCWSHelpZipSource }

constructor TCWSHelpZipSource.CreateEmpty;
begin
  inherited Create;
  FIndex := TDictionary<string, Integer>.Create;
  FZip := TZipFile.Create;
end;

constructor TCWSHelpZipSource.Create(const AFileName: string; AInMemory: Boolean);
begin
  CreateEmpty;
  FName := AFileName;
  try
    if AInMemory then
      OpenZip(TBytesStream.Create(ReadFileBytes(AFileName)), True)
    else
      OpenZip(TFileStream.Create(AFileName, fmOpenRead or fmShareDenyWrite), True);
  except
    on E: EFOpenError do
      raise ECWSHelpContentError.CreateFmt('Cannot open help archive "%s": %s', [AFileName, E.Message]);
  end;
end;

constructor TCWSHelpZipSource.Create(AStream: TStream; AOwnsStream: Boolean);
begin
  CreateEmpty;
  FName := 'stream';
  OpenZip(AStream, AOwnsStream);
end;

destructor TCWSHelpZipSource.Destroy;
begin
  if FZip <> nil then
    FZip.Close;
  FZip.Free;
  if FOwnsStream then
    FStream.Free;
  FIndex.Free;
  inherited;
end;

procedure TCWSHelpZipSource.OpenZip(AStream: TStream; AOwnsStream: Boolean);
begin
  FStream := AStream;
  FOwnsStream := AOwnsStream;
  try
    FZip.Open(AStream, zmRead);
  except
    on E: Exception do
      raise ECWSHelpContentError.CreateFmt('Invalid help archive (%s): %s', [FName, E.Message]);
  end;
  BuildIndex;
end;

procedure TCWSHelpZipSource.BuildIndex;
var
  LIndex: Integer;
  LName, LRaw: string;
  LFiles: TList<string>;
begin
  FIndex.Clear;
  LFiles := TList<string>.Create;
  try
    for LIndex := 0 to FZip.FileCount - 1 do
    begin
      LRaw := FZip.FileNames[LIndex];
      if LRaw.EndsWith('/') or LRaw.EndsWith('\') then
        Continue; // directory entry
      LName := NormalizePath(LRaw);
      if LName = '' then
        Continue;
      if not FIndex.ContainsKey(LName.ToLower) then
        LFiles.Add(LName);
      FIndex.AddOrSetValue(LName.ToLower, LIndex);
    end;
    FFiles := LFiles.ToArray;
  finally
    LFiles.Free;
  end;
end;

function TCWSHelpZipSource.DisplayName: string;
begin
  Result := FName;
end;

function TCWSHelpZipSource.DoExists(const APath: string): Boolean;
begin
  Result := FIndex.ContainsKey(APath.ToLower);
end;

function TCWSHelpZipSource.DoListFiles: TArray<string>;
begin
  Result := Copy(FFiles);
end;

function TCWSHelpZipSource.DoOpen(const APath: string): TStream;
var
  LIndex: Integer;
  LBytes: TBytes;
begin
  if not FIndex.TryGetValue(APath.ToLower, LIndex) then
    Exit(nil);
  FZip.Read(LIndex, LBytes);
  Result := TBytesStream.Create(LBytes);
end;

{ TCWSHelpResourceSource }

function ModuleHandle(AInstance: HMODULE): HMODULE;
begin
  if AInstance = 0 then
    Result := HInstance
  else
    Result := AInstance;
end;

class function TCWSHelpResourceSource.ResourceExists(const AResourceName: string;
  AInstance: HMODULE): Boolean;
begin
  Result := System.FindResource(ModuleHandle(AInstance), PChar(AResourceName), RT_RCDATA) <> 0;
end;

constructor TCWSHelpResourceSource.Create(const AResourceName: string; AInstance: HMODULE);
var
  LStream: TResourceStream;
begin
  CreateEmpty;
  FName := 'resource ' + AResourceName;
  if not ResourceExists(AResourceName, AInstance) then
    raise ECWSHelpContentError.CreateFmt('Help resource "%s" not found', [AResourceName]);
  LStream := TResourceStream.Create(ModuleHandle(AInstance), AResourceName, RT_RCDATA);
  OpenZip(LStream, True);
end;

end.
