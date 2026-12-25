unit CWS.Help.Core.Project;

{ Help project: the table of contents (tree of topics) of a manual stored in
  a content source, with lookup by id, help context and keyword, reading
  order navigation and a cache of parsed topic documents. RTL only.

  The project is read from "help.json" (or "toc.json") in the root of the
  content source. Without a project file a flat project is built from all
  *.md files (title = first H1, else the file name). See README for the
  JSON format. }

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, System.JSON,
  CWS.Help.Core.Document, CWS.Help.Core.Content;

type
  ECWSHelpProjectError = class(Exception);

  TCWSHelpProject = class;

  /// <summary>One entry of the table of contents. Owned by its parent topic
  /// (root topics are owned by the project).</summary>
  TCWSHelpTopic = class
  private
    FProject: TCWSHelpProject;
    FParent: TCWSHelpTopic;
    FChildren: TObjectList<TCWSHelpTopic>;
    FId: string;
    FFileName: string;
    FTitle: string;
    FHelpContexts: TArray<Integer>;
    FKeywords: TArray<string>;
    FIndex: Integer;
    FData: TObject;
    /// unknown JSON properties of the entry, kept for SaveToJSON (may be nil)
    FExtra: TJSONObject;
    function GetChild(AIndex: Integer): TCWSHelpTopic;
    function GetChildCount: Integer;
    function GetLevel: Integer;
    function GetHasContent: Boolean;
  public
    constructor Create(AProject: TCWSHelpProject; AParent: TCWSHelpTopic);
    destructor Destroy; override;
    function AddChild(const AId, AFileName, ATitle: string): TCWSHelpTopic;
    /// <summary>Root..Self (breadcrumbs).</summary>
    function Path: TArray<TCWSHelpTopic>;
    function HasHelpContext(AContext: Integer): Boolean;
    function HasKeyword(const AKeyword: string): Boolean;
    /// <summary>True when AAncestor is Self or one of its ancestors.</summary>
    function IsDescendantOf(AAncestor: TCWSHelpTopic): Boolean;
    /// <summary>Position among the siblings (roots included), 0-based.</summary>
    function IndexInParent: Integer;
    property Project: TCWSHelpProject read FProject;
    property Parent: TCWSHelpTopic read FParent;
    property Children[AIndex: Integer]: TCWSHelpTopic read GetChild; default;
    property ChildCount: Integer read GetChildCount;
    /// <summary>Unique id used in "topic:" links (case-insensitive).</summary>
    property Id: string read FId write FId;
    /// <summary>Markdown file (source path); '' for pure grouping nodes.</summary>
    property FileName: string read FFileName write FFileName;
    property Title: string read FTitle write FTitle;
    property HelpContexts: TArray<Integer> read FHelpContexts write FHelpContexts;
    property Keywords: TArray<string> read FKeywords write FKeywords;
    property HasContent: Boolean read GetHasContent;
    /// <summary>Position in reading order (pre-order), 0-based; valid after
    /// Load / Reindex.</summary>
    property Index: Integer read FIndex;
    /// <summary>0 for root topics.</summary>
    property Level: Integer read GetLevel;
    /// <summary>Free slot for the UI (e.g. a tree node); not owned.</summary>
    property Data: TObject read FData write FData;
  end;

  TCWSHelpProject = class
  private type
    TCacheEntry = record
      Document: TCWSHelpDocument;
      Stamp: Int64;
    end;
  private
    FSource: TCWSHelpContentSource;
    FOwnsSource: Boolean;
    FTitle: string;
    FHomeId: string;
    FProjectFile: string;
    FRoots: TObjectList<TCWSHelpTopic>;
    FOrder: TList<TCWSHelpTopic>;
    FById: TDictionary<string, TCWSHelpTopic>;
    FByFile: TDictionary<string, TCWSHelpTopic>;
    FByContext: TDictionary<Integer, TCWSHelpTopic>;
    FByKeyword: TObjectDictionary<string, TList<TCWSHelpTopic>>;
    FCache: TDictionary<TCWSHelpTopic, TCacheEntry>;
    FCacheSize: Integer;
    FStamp: Int64;
    FGeneration: Integer;
    FOnChange: TNotifyEvent;
    /// unknown JSON properties of the root, kept for SaveToJSON (may be nil)
    FExtra: TJSONObject;
    function GetRoot(AIndex: Integer): TCWSHelpTopic;
    function GetRootCount: Integer;
    function GetTopic(AIndex: Integer): TCWSHelpTopic;
    function GetTopicCount: Integer;
    function GetHome: TCWSHelpTopic;
    procedure SetCacheSize(AValue: Integer);
    procedure TrimCache;
    procedure EvictCache(ATopic: TCWSHelpTopic);
    function TitleFromFile(const AFileName: string): string;
  public
    /// <summary>ASource is used by the project; with AOwnsSource the project
    /// frees it. Call Load (or LoadFromJSON / AutoBuild) afterwards.</summary>
    constructor Create(ASource: TCWSHelpContentSource; AOwnsSource: Boolean = True);
    destructor Destroy; override;
    /// <summary>Convenience: folder or .zip file (by extension), loaded. A zip file
    /// stays open until the project is freed, except with AInMemory.</summary>
    class function CreateFromPath(const APath: string;
      AInMemory: Boolean = False): TCWSHelpProject; static;
    /// <summary>Loads help.json / toc.json or auto-builds a flat project.</summary>
    procedure Load;
    procedure LoadFromJSON(const AJSON: string);
    /// <summary>Flat project from all *.md files of the source.</summary>
    procedure AutoBuild;
    procedure Clear;
    /// <summary>Rebuilds lookup tables and reading order after the tree
    /// was changed in code (AddChild, Id, contexts, keywords).</summary>
    procedure Reindex;
    function AddRoot(const AId, AFileName, ATitle: string): TCWSHelpTopic;

    { Editing }
    /// <summary>Creates a topic below AParent (nil = root level) at AIndex
    /// (&lt; 0 or too big = at the end) and reindexes.</summary>
    function InsertTopic(AParent: TCWSHelpTopic; AIndex: Integer;
      const AId, AFileName, ATitle: string): TCWSHelpTopic;
    /// <summary>Moves ATopic with its children; the object stays the same.
    /// AIndex is the position after ATopic was taken out (&lt; 0 = at the end).
    /// Raises ECWSHelpProjectError when ANewParent is ATopic or below it.</summary>
    procedure MoveTopic(ATopic, ANewParent: TCWSHelpTopic; AIndex: Integer);
    /// <summary>Frees ATopic and its children and reindexes. Their cached
    /// documents are freed too; files are not touched.</summary>
    procedure DeleteTopic(ATopic: TCWSHelpTopic);
    /// <summary>The table of contents as help.json text (2 spaces, LF).
    /// Unknown properties of a loaded project file are kept. Raises
    /// ECWSHelpProjectError for a topic without id, file and title.</summary>
    function SaveToJSON: string;
    /// <summary>Writes SaveToJSON as UTF-8 without BOM. The text goes to a
    /// temporary file which then replaces AFileName, so a failure keeps the
    /// old file.</summary>
    procedure SaveToFile(const AFileName: string);

    { Lookup }
    /// <summary>By id (case-insensitive); also accepts the file name with or
    /// without ".md" and "topic:" prefix. Anchors ("id#anchor") are ignored.</summary>
    function FindTopic(const AId: string): TCWSHelpTopic;
    function FindByFile(const AFileName: string): TCWSHelpTopic;
    /// <summary>First topic declaring the help context, or nil.</summary>
    function FindByContext(AContext: Integer): TCWSHelpTopic;
    /// <summary>All topics with the keyword (case-insensitive), reading order.</summary>
    function FindByKeyword(const AKeyword: string): TArray<TCWSHelpTopic>;
    /// <summary>All keywords (as written, first occurrence), sorted.</summary>
    function Keywords: TArray<string>;
    /// <summary>Splits "topic#anchor" / "topic:id#anchor" and looks up the topic.</summary>
    function ResolveTopicRef(const ARef: string; out ATopic: TCWSHelpTopic;
      out AAnchor: string): Boolean;
    /// <summary>ATopic itself if it has content, else its first descendant
    /// with content (grouping nodes), else nil.</summary>
    function ContentTopic(ATopic: TCWSHelpTopic): TCWSHelpTopic;

    { Navigation (reading order = pre-order of the tree, content topics only) }
    function NextTopic(ATopic: TCWSHelpTopic): TCWSHelpTopic;
    function PreviousTopic(ATopic: TCWSHelpTopic): TCWSHelpTopic;
    function Breadcrumbs(ATopic: TCWSHelpTopic): TArray<TCWSHelpTopic>;

    { Content }
    /// <summary>Markdown text of the topic ('' for grouping nodes).</summary>
    function TopicText(ATopic: TCWSHelpTopic): string;
    /// <summary>Parses the topic; the CALLER owns the result.</summary>
    function ParseTopic(ATopic: TCWSHelpTopic): TCWSHelpDocument;
    /// <summary>Cached parsed document, OWNED BY THE PROJECT. It stays valid
    /// until it is evicted (only when CacheSize > 0 and more than CacheSize
    /// other topics were requested since), ClearCache, Load or Free.
    /// Returns nil for grouping nodes / missing files.</summary>
    function GetDocument(ATopic: TCWSHelpTopic): TCWSHelpDocument;
    procedure ClearCache;
    /// <summary>Path of a resource (image src) relative to the topic file.</summary>
    function ResolveResource(ATopic: TCWSHelpTopic; const ASource: string): string;
    /// <summary>Opens a resource referenced from the topic; nil if missing.
    /// The caller owns the stream.</summary>
    function OpenResource(ATopic: TCWSHelpTopic; const ASource: string): TStream;

    property Source: TCWSHelpContentSource read FSource;
    property Title: string read FTitle write FTitle;
    property HomeId: string read FHomeId write FHomeId;
    /// <summary>Home topic (HomeId, else the first content topic).</summary>
    property Home: TCWSHelpTopic read GetHome;
    /// <summary>Project file that was loaded ('' when auto-built).</summary>
    property ProjectFile: string read FProjectFile;
    property RootCount: Integer read GetRootCount;
    property Roots[AIndex: Integer]: TCWSHelpTopic read GetRoot;
    /// <summary>All topics in reading order (pre-order).</summary>
    property TopicCount: Integer read GetTopicCount;
    property Topics[AIndex: Integer]: TCWSHelpTopic read GetTopic; default;
    /// <summary>Max number of cached documents; 0 = unlimited (default).</summary>
    property CacheSize: Integer read FCacheSize write SetCacheSize;
    /// <summary>Fired after Load / LoadFromJSON / AutoBuild / Clear / Reindex.</summary>
    /// <summary>Incremented by every Reindex (tree change); lets dependants
    /// such as TCWSHelpSearchIndex detect a reloaded project.</summary>
    property Generation: Integer read FGeneration;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

const
  CWSHelpProjectFileNames: array[0..1] of string = ('help.json', 'toc.json');

implementation

uses
  {$IFDEF POSIX}
  Posix.Unistd,
  {$ENDIF}
  System.Generics.Defaults,
  CWS.Help.Core.Parser;

/// <summary>Copies of the properties not listed in AKnown, nil when none.</summary>
function UnknownProperties(AObject: TJSONObject; const AKnown: array of string): TJSONObject;
var
  LPair: TJSONPair;
  LName, LKnown: string;
  LFound: Boolean;
begin
  Result := nil;
  for LPair in AObject do
  begin
    LName := LPair.JsonString.Value;
    LFound := False;
    for LKnown in AKnown do
      LFound := LFound or (LName = LKnown);
    if LFound then
      Continue;
    if Result = nil then
      Result := TJSONObject.Create;
    Result.AddPair(LName, LPair.JsonValue.Clone as TJSONValue);
  end;
end;

{ JSON writer: TJSONValue.Format escapes non-ASCII text and cannot keep the
  short arrays on one line. }

function JsonQuote(const AText: string): string;
var
  LBuilder: TStringBuilder;
  LChar: Char;
begin
  LBuilder := TStringBuilder.Create(Length(AText) + 2);
  try
    LBuilder.Append('"');
    for LChar in AText do
      case LChar of
        '"': LBuilder.Append('\"');
        '\': LBuilder.Append('\\');
        #8: LBuilder.Append('\b');
        #9: LBuilder.Append('\t');
        #10: LBuilder.Append('\n');
        #12: LBuilder.Append('\f');
        #13: LBuilder.Append('\r');
      else
        if LChar < ' ' then
          LBuilder.Append('\u').Append(IntToHex(Ord(LChar), 4))
        else
          LBuilder.Append(LChar);
      end;
    LBuilder.Append('"');
    Result := LBuilder.ToString;
  finally
    LBuilder.Free;
  end;
end;

/// <summary>"[a, b]" from already encoded values.</summary>
function JsonLine(const AValues: TArray<string>): string;
begin
  Result := '[' + string.Join(', ', AValues) + ']';
end;

/// <summary>AItems (already encoded, nested lines indented for AIndent + 2)
/// one per line between AOpen and AClose.</summary>
function JsonBlock(const AOpen, AClose: string; const AItems: TArray<string>;
  AIndent: Integer): string;
var
  LPad: string;
begin
  if Length(AItems) = 0 then
    Exit(AOpen + AClose);
  LPad := StringOfChar(' ', AIndent + 2);
  Result := AOpen + #10 + LPad + string.Join(',' + #10 + LPad, AItems) + #10 +
    StringOfChar(' ', AIndent) + AClose;
end;

function JsonValueText(AValue: TJSONValue; AIndent: Integer): string;
var
  LItems: TList<string>;
  LPair: TJSONPair;
  LItem: TJSONValue;
  LNested: Boolean;
begin
  // TJSONNumber descends from TJSONString: test it first
  if AValue is TJSONNumber then
    Exit(TJSONNumber(AValue).Value);
  if AValue is TJSONString then
    Exit(JsonQuote(TJSONString(AValue).Value));
  if not ((AValue is TJSONObject) or (AValue is TJSONArray)) then
    Exit(AValue.ToJSON); // true, false, null
  LItems := TList<string>.Create;
  try
    if AValue is TJSONObject then
    begin
      for LPair in TJSONObject(AValue) do
        LItems.Add(JsonQuote(LPair.JsonString.Value) + ': ' +
          JsonValueText(LPair.JsonValue, AIndent + 2));
      Result := JsonBlock('{', '}', LItems.ToArray, AIndent);
    end
    else
    begin
      LNested := False;
      for LItem in TJSONArray(AValue) do
      begin
        LNested := LNested or (LItem is TJSONObject) or (LItem is TJSONArray);
        LItems.Add(JsonValueText(LItem, AIndent + 2));
      end;
      if LNested then
        Result := JsonBlock('[', ']', LItems.ToArray, AIndent)
      else
        Result := JsonLine(LItems.ToArray);
    end;
  finally
    LItems.Free;
  end;
end;

procedure AddExtra(AMembers: TList<string>; AExtra: TJSONObject; AIndent: Integer);
var
  LPair: TJSONPair;
begin
  if AExtra <> nil then
    for LPair in AExtra do
      AMembers.Add(JsonQuote(LPair.JsonString.Value) + ': ' +
        JsonValueText(LPair.JsonValue, AIndent));
end;

{ TCWSHelpTopic }

constructor TCWSHelpTopic.Create(AProject: TCWSHelpProject; AParent: TCWSHelpTopic);
begin
  inherited Create;
  FProject := AProject;
  FParent := AParent;
  FChildren := TObjectList<TCWSHelpTopic>.Create(True);
  FIndex := -1;
end;

destructor TCWSHelpTopic.Destroy;
begin
  FChildren.Free;
  FExtra.Free;
  inherited;
end;

function TCWSHelpTopic.AddChild(const AId, AFileName, ATitle: string): TCWSHelpTopic;
begin
  Result := TCWSHelpTopic.Create(FProject, Self);
  FChildren.Add(Result);
  Result.FId := AId;
  Result.FFileName := AFileName;
  Result.FTitle := ATitle;
end;

function TCWSHelpTopic.GetChild(AIndex: Integer): TCWSHelpTopic;
begin
  Result := FChildren[AIndex];
end;

function TCWSHelpTopic.GetChildCount: Integer;
begin
  Result := FChildren.Count;
end;

function TCWSHelpTopic.GetHasContent: Boolean;
begin
  Result := FFileName <> '';
end;

function TCWSHelpTopic.GetLevel: Integer;
var
  LTopic: TCWSHelpTopic;
begin
  Result := 0;
  LTopic := FParent;
  while LTopic <> nil do
  begin
    Inc(Result);
    LTopic := LTopic.FParent;
  end;
end;

function TCWSHelpTopic.Path: TArray<TCWSHelpTopic>;
var
  LTopic: TCWSHelpTopic;
  LCount, LIndex: Integer;
begin
  LCount := Level + 1;
  SetLength(Result, LCount);
  LTopic := Self;
  for LIndex := LCount - 1 downto 0 do
  begin
    Result[LIndex] := LTopic;
    LTopic := LTopic.FParent;
  end;
end;

function TCWSHelpTopic.HasHelpContext(AContext: Integer): Boolean;
var
  LContext: Integer;
begin
  for LContext in FHelpContexts do
    if LContext = AContext then
      Exit(True);
  Result := False;
end;

function TCWSHelpTopic.HasKeyword(const AKeyword: string): Boolean;
var
  LKeyword: string;
begin
  for LKeyword in FKeywords do
    if SameText(LKeyword, AKeyword) then
      Exit(True);
  Result := False;
end;

function TCWSHelpTopic.IsDescendantOf(AAncestor: TCWSHelpTopic): Boolean;
var
  LTopic: TCWSHelpTopic;
begin
  LTopic := Self;
  while LTopic <> nil do
  begin
    if LTopic = AAncestor then
      Exit(True);
    LTopic := LTopic.FParent;
  end;
  Result := False;
end;

function TCWSHelpTopic.IndexInParent: Integer;
begin
  if FParent = nil then
    Result := FProject.FRoots.IndexOf(Self)
  else
    Result := FParent.FChildren.IndexOf(Self);
end;

{ TCWSHelpProject }

constructor TCWSHelpProject.Create(ASource: TCWSHelpContentSource; AOwnsSource: Boolean);
begin
  inherited Create;
  if ASource = nil then
    raise ECWSHelpProjectError.Create('Help project needs a content source');
  FSource := ASource;
  FOwnsSource := AOwnsSource;
  FRoots := TObjectList<TCWSHelpTopic>.Create(True);
  FOrder := TList<TCWSHelpTopic>.Create;
  FById := TDictionary<string, TCWSHelpTopic>.Create;
  FByFile := TDictionary<string, TCWSHelpTopic>.Create;
  FByContext := TDictionary<Integer, TCWSHelpTopic>.Create;
  FByKeyword := TObjectDictionary<string, TList<TCWSHelpTopic>>.Create([doOwnsValues]);
  FCache := TDictionary<TCWSHelpTopic, TCacheEntry>.Create;
end;

destructor TCWSHelpProject.Destroy;
begin
  if FCache <> nil then
    ClearCache;
  FExtra.Free;
  FCache.Free;
  FByKeyword.Free;
  FByContext.Free;
  FByFile.Free;
  FById.Free;
  FOrder.Free;
  FRoots.Free;
  if FOwnsSource then
    FSource.Free;
  inherited;
end;

class function TCWSHelpProject.CreateFromPath(const APath: string;
  AInMemory: Boolean): TCWSHelpProject;
var
  LSource: TCWSHelpContentSource;
begin
  if SameText(ExtractFileExt(APath), '.zip') and FileExists(APath) then
    LSource := TCWSHelpZipSource.Create(APath, AInMemory)
  else
    LSource := TCWSHelpFolderSource.Create(APath);
  Result := TCWSHelpProject.Create(LSource, True);
  try
    Result.Load;
  except
    Result.Free;
    raise;
  end;
end;

procedure TCWSHelpProject.Clear;
begin
  ClearCache;
  FRoots.Clear;
  FreeAndNil(FExtra);
  FTitle := '';
  FHomeId := '';
  FProjectFile := '';
  Reindex;
end;

function TCWSHelpProject.AddRoot(const AId, AFileName, ATitle: string): TCWSHelpTopic;
begin
  Result := TCWSHelpTopic.Create(Self, nil);
  FRoots.Add(Result);
  Result.FId := AId;
  Result.FFileName := AFileName;
  Result.FTitle := ATitle;
end;

procedure TCWSHelpProject.Reindex;

  procedure Visit(ATopic: TCWSHelpTopic);
  var
    LChild: TCWSHelpTopic;
    LContext: Integer;
    LKeyword: string;
    LList: TList<TCWSHelpTopic>;
  begin
    ATopic.FIndex := FOrder.Count;
    FOrder.Add(ATopic);
    if (ATopic.FId <> '') and not FById.ContainsKey(ATopic.FId.ToLower) then
      FById.Add(ATopic.FId.ToLower, ATopic);
    if ATopic.FFileName <> '' then
    begin
      ATopic.FFileName := TCWSHelpContentSource.NormalizePath(ATopic.FFileName);
      if not FByFile.ContainsKey(ATopic.FFileName.ToLower) then
        FByFile.Add(ATopic.FFileName.ToLower, ATopic);
    end;
    for LContext in ATopic.FHelpContexts do
      if not FByContext.ContainsKey(LContext) then
        FByContext.Add(LContext, ATopic);
    for LKeyword in ATopic.FKeywords do
    begin
      if LKeyword.Trim = '' then
        Continue;
      if not FByKeyword.TryGetValue(LKeyword.Trim.ToLower, LList) then
      begin
        LList := TList<TCWSHelpTopic>.Create;
        FByKeyword.Add(LKeyword.Trim.ToLower, LList);
      end;
      if not LList.Contains(ATopic) then
        LList.Add(ATopic);
    end;
    for LChild in ATopic.FChildren do
      Visit(LChild);
  end;

var
  LRoot: TCWSHelpTopic;
  LStale: TList<TCWSHelpTopic>;
  LTopic: TCWSHelpTopic;
begin
  Inc(FGeneration);
  FOrder.Clear;
  FById.Clear;
  FByFile.Clear;
  FByContext.Clear;
  FByKeyword.Clear;
  for LRoot in FRoots do
    Visit(LRoot);
  // drop cached documents of topics that no longer exist
  LStale := TList<TCWSHelpTopic>.Create;
  try
    for LTopic in FCache.Keys do
      if not FOrder.Contains(LTopic) then
        LStale.Add(LTopic);
    for LTopic in LStale do
    begin
      FCache[LTopic].Document.Free;
      FCache.Remove(LTopic);
    end;
  finally
    LStale.Free;
  end;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TCWSHelpProject.Load;
var
  LName, LText: string;
begin
  for LName in CWSHelpProjectFileNames do
    if FSource.TryReadText(LName, LText) then
    begin
      LoadFromJSON(LText);
      FProjectFile := LName;
      Exit;
    end;
  AutoBuild;
end;

function TCWSHelpProject.TitleFromFile(const AFileName: string): string;
var
  LText: string;
  LDocument: TCWSHelpDocument;
begin
  Result := '';
  if FSource.TryReadText(AFileName, LText) then
  begin
    LDocument := TCWSHelpMarkdownParser.ParseText(LText);
    try
      Result := LDocument.Title;
    finally
      LDocument.Free;
    end;
  end;
  if Result = '' then
    Result := ChangeFileExt(ExtractFileName(AFileName.Replace('/', PathDelim)), '');
end;

function IdFromFile(const AFileName: string): string;
begin
  Result := TCWSHelpContentSource.NormalizePath(AFileName);
  if SameText(ExtractFileExt(Result), '.md') or SameText(ExtractFileExt(Result), '.markdown') then
    Result := Copy(Result, 1, Length(Result) - Length(ExtractFileExt(Result)));
end;

procedure TCWSHelpProject.AutoBuild;
var
  LFiles: TArray<string>;
  LFile: string;
  LHomeIndex, LIndex: Integer;
  LTopic: TCWSHelpTopic;
begin
  ClearCache;
  FRoots.Clear;
  FreeAndNil(FExtra);
  FProjectFile := '';
  FTitle := '';
  FHomeId := '';
  LFiles := FSource.ListFiles('.md');
  // index.md (or README.md) first
  LHomeIndex := -1;
  for LIndex := 0 to High(LFiles) do
    if SameText(LFiles[LIndex], 'index.md') then
      LHomeIndex := LIndex;
  if LHomeIndex < 0 then
    for LIndex := 0 to High(LFiles) do
      if SameText(LFiles[LIndex], 'readme.md') then
        LHomeIndex := LIndex;
  if LHomeIndex > 0 then
  begin
    LFile := LFiles[LHomeIndex];
    Delete(LFiles, LHomeIndex, 1);
    Insert(LFile, LFiles, 0);
  end;
  for LFile in LFiles do
  begin
    LTopic := AddRoot(IdFromFile(LFile), LFile, '');
    LTopic.FTitle := TitleFromFile(LFile);
  end;
  if FRoots.Count > 0 then
  begin
    FHomeId := FRoots[0].Id;
    FTitle := FRoots[0].Title;
  end;
  Reindex;
end;

procedure TCWSHelpProject.LoadFromJSON(const AJSON: string);
var
  LValue: TJSONValue;
  LRoot: TJSONObject;

  function ReadString(AObject: TJSONObject; const AName: string; out AText: string): Boolean;
  var
    LItem: TJSONValue;
  begin
    LItem := AObject.GetValue(AName);
    Result := LItem <> nil;
    AText := '';
    if not Result or (LItem is TJSONNull) then
      Exit;
    if not (LItem is TJSONString) then
      raise ECWSHelpProjectError.CreateFmt('Help project: "%s" must be a string', [AName]);
    AText := TJSONString(LItem).Value;
  end;

  function ReadArray(AObject: TJSONObject; const AName: string): TJSONArray;
  var
    LItem: TJSONValue;
  begin
    LItem := AObject.GetValue(AName);
    if (LItem = nil) or (LItem is TJSONNull) then
      Exit(nil);
    if not (LItem is TJSONArray) then
      raise ECWSHelpProjectError.CreateFmt('Help project: "%s" must be an array', [AName]);
    Result := TJSONArray(LItem);
  end;

  procedure ReadTopics(AArray: TJSONArray; AParent: TCWSHelpTopic);
  var
    LItem, LEntry: TJSONValue;
    LObject: TJSONObject;
    LTopic: TCWSHelpTopic;
    LId, LFile, LTitle: string;
    LHasFile: Boolean;
    LList: TJSONArray;
    LContexts: TList<Integer>;
    LKeywords: TList<string>;
    LNumber: Integer;
  begin
    if AArray = nil then
      Exit;
    for LItem in AArray do
    begin
      if not (LItem is TJSONObject) then
        raise ECWSHelpProjectError.Create('Help project: topic entries must be objects');
      LObject := TJSONObject(LItem);
      ReadString(LObject, 'id', LId);
      LHasFile := ReadString(LObject, 'file', LFile);
      ReadString(LObject, 'title', LTitle);
      if (LId = '') and (LFile <> '') then
        LId := IdFromFile(LFile);
      if not LHasFile and (LId <> '') then
      begin
        // default file: <id>.md when it exists (otherwise a grouping node)
        if FSource.Exists(LId + '.md') then
          LFile := LId + '.md';
      end;
      if (LId = '') and (LTitle = '') then
        raise ECWSHelpProjectError.Create('Help project: a topic needs an "id", "file" or "title"');
      if AParent = nil then
        LTopic := AddRoot(LId, LFile, LTitle)
      else
        LTopic := AParent.AddChild(LId, LFile, LTitle);
      if (LTopic.FTitle = '') and (LFile <> '') then
        LTopic.FTitle := TitleFromFile(LFile);
      if LTopic.FTitle = '' then
        LTopic.FTitle := LId;
      LList := ReadArray(LObject, 'contexts');
      if LList <> nil then
      begin
        LContexts := TList<Integer>.Create;
        try
          for LEntry in LList do
          begin
            if LEntry is TJSONNumber then
              LContexts.Add(TJSONNumber(LEntry).AsInt)
            else if (LEntry is TJSONString) and TryStrToInt(LEntry.Value, LNumber) then
              LContexts.Add(LNumber)
            else
              raise ECWSHelpProjectError.Create('Help project: "contexts" must contain integers');
          end;
          LTopic.FHelpContexts := LContexts.ToArray;
        finally
          LContexts.Free;
        end;
      end;
      LList := ReadArray(LObject, 'keywords');
      if LList <> nil then
      begin
        LKeywords := TList<string>.Create;
        try
          for LEntry in LList do
          begin
            if not (LEntry is TJSONString) then
              raise ECWSHelpProjectError.Create('Help project: "keywords" must contain strings');
            if LEntry.Value.Trim <> '' then
              LKeywords.Add(LEntry.Value.Trim);
          end;
          LTopic.FKeywords := LKeywords.ToArray;
        finally
          LKeywords.Free;
        end;
      end;
      ReadTopics(ReadArray(LObject, 'children'), LTopic);
      LTopic.FExtra := UnknownProperties(LObject,
        ['id', 'file', 'title', 'contexts', 'keywords', 'children']);
    end;
  end;

begin
  LValue := TJSONObject.ParseJSONValue(AJSON);
  if not (LValue is TJSONObject) then
  begin
    LValue.Free;
    raise ECWSHelpProjectError.Create('Help project: invalid JSON');
  end;
  try
    LRoot := TJSONObject(LValue);
    ClearCache;
    FRoots.Clear;
    FreeAndNil(FExtra);
    FProjectFile := '';
    try
      ReadString(LRoot, 'title', FTitle);
      ReadString(LRoot, 'home', FHomeId);
      FExtra := UnknownProperties(LRoot, ['title', 'home', 'topics']);
      ReadTopics(ReadArray(LRoot, 'topics'), nil);
    except
      FRoots.Clear;
      FreeAndNil(FExtra);
      Reindex;
      raise;
    end;
    Reindex;
    if (FTitle = '') and (Home <> nil) then
      FTitle := Home.Title;
  finally
    LValue.Free;
  end;
end;

function TCWSHelpProject.GetRoot(AIndex: Integer): TCWSHelpTopic;
begin
  Result := FRoots[AIndex];
end;

function TCWSHelpProject.GetRootCount: Integer;
begin
  Result := FRoots.Count;
end;

function TCWSHelpProject.GetTopic(AIndex: Integer): TCWSHelpTopic;
begin
  Result := FOrder[AIndex];
end;

function TCWSHelpProject.GetTopicCount: Integer;
begin
  Result := FOrder.Count;
end;

function TCWSHelpProject.GetHome: TCWSHelpTopic;
var
  LTopic: TCWSHelpTopic;
begin
  Result := nil;
  if FHomeId <> '' then
    Result := ContentTopic(FindTopic(FHomeId));
  if Result = nil then
    for LTopic in FOrder do
      if LTopic.HasContent then
        Exit(LTopic);
end;

function TCWSHelpProject.FindByFile(const AFileName: string): TCWSHelpTopic;
begin
  if not FByFile.TryGetValue(TCWSHelpContentSource.NormalizePath(AFileName).ToLower, Result) then
    Result := nil;
end;

function TCWSHelpProject.FindTopic(const AId: string): TCWSHelpTopic;
var
  LId: string;
  LHash: Integer;
begin
  LId := AId.Trim;
  if LId.StartsWith('topic://', True) then
    LId := LId.Substring(8)
  else if LId.StartsWith('topic:', True) then
    LId := LId.Substring(6);
  LHash := LId.IndexOf('#');
  if LHash >= 0 then
    LId := LId.Substring(0, LHash);
  if LId = '' then
    Exit(nil);
  if FById.TryGetValue(LId.ToLower, Result) then
    Exit;
  Result := FindByFile(LId);
  if Result = nil then
    Result := FindByFile(LId + '.md');
end;

function TCWSHelpProject.FindByContext(AContext: Integer): TCWSHelpTopic;
begin
  if not FByContext.TryGetValue(AContext, Result) then
    Result := nil;
end;

function TCWSHelpProject.FindByKeyword(const AKeyword: string): TArray<TCWSHelpTopic>;
var
  LList: TList<TCWSHelpTopic>;
begin
  if FByKeyword.TryGetValue(AKeyword.Trim.ToLower, LList) then
    Result := LList.ToArray
  else
    Result := nil;
end;

function TCWSHelpProject.Keywords: TArray<string>;
var
  LSeen: TDictionary<string, string>;
  LTopic: TCWSHelpTopic;
  LKeyword: string;
begin
  LSeen := TDictionary<string, string>.Create;
  try
    for LTopic in FOrder do
      for LKeyword in LTopic.FKeywords do
        if not LSeen.ContainsKey(LKeyword.ToLower) then
          LSeen.Add(LKeyword.ToLower, LKeyword);
    Result := LSeen.Values.ToArray;
  finally
    LSeen.Free;
  end;
  TArray.Sort<string>(Result, TComparer<string>.Construct(
    function(const A, B: string): Integer
    begin
      Result := CompareText(A, B);
    end));
end;

function TCWSHelpProject.ResolveTopicRef(const ARef: string; out ATopic: TCWSHelpTopic;
  out AAnchor: string): Boolean;
var
  LRef: string;
  LHash: Integer;
begin
  LRef := ARef.Trim;
  AAnchor := '';
  LHash := LRef.IndexOf('#');
  if LHash >= 0 then
  begin
    AAnchor := LRef.Substring(LHash + 1);
    LRef := LRef.Substring(0, LHash);
  end;
  if LRef = '' then
    ATopic := Home
  else
    ATopic := FindTopic(LRef);
  ATopic := ContentTopic(ATopic);
  Result := ATopic <> nil;
end;

function TCWSHelpProject.ContentTopic(ATopic: TCWSHelpTopic): TCWSHelpTopic;
var
  LIndex: Integer;
begin
  if (ATopic = nil) or ATopic.HasContent then
    Exit(ATopic);
  Result := nil;
  if ATopic.FIndex < 0 then
    Exit;
  for LIndex := ATopic.FIndex + 1 to FOrder.Count - 1 do
  begin
    if not FOrder[LIndex].IsDescendantOf(ATopic) then
      Break;
    if FOrder[LIndex].HasContent then
      Exit(FOrder[LIndex]);
  end;
end;

function TCWSHelpProject.NextTopic(ATopic: TCWSHelpTopic): TCWSHelpTopic;
var
  LIndex: Integer;
begin
  Result := nil;
  if (ATopic = nil) or (ATopic.FIndex < 0) then
    Exit;
  for LIndex := ATopic.FIndex + 1 to FOrder.Count - 1 do
    if FOrder[LIndex].HasContent then
      Exit(FOrder[LIndex]);
end;

function TCWSHelpProject.PreviousTopic(ATopic: TCWSHelpTopic): TCWSHelpTopic;
var
  LIndex: Integer;
begin
  Result := nil;
  if (ATopic = nil) or (ATopic.FIndex < 0) then
    Exit;
  for LIndex := ATopic.FIndex - 1 downto 0 do
    if FOrder[LIndex].HasContent then
      Exit(FOrder[LIndex]);
end;

function TCWSHelpProject.Breadcrumbs(ATopic: TCWSHelpTopic): TArray<TCWSHelpTopic>;
begin
  if ATopic = nil then
    Result := nil
  else
    Result := ATopic.Path;
end;

function TCWSHelpProject.TopicText(ATopic: TCWSHelpTopic): string;
begin
  Result := '';
  if (ATopic <> nil) and ATopic.HasContent then
    FSource.TryReadText(ATopic.FileName, Result);
end;

function TCWSHelpProject.ParseTopic(ATopic: TCWSHelpTopic): TCWSHelpDocument;
var
  LText: string;
begin
  Result := nil;
  if (ATopic = nil) or not ATopic.HasContent then
    Exit;
  if not FSource.TryReadText(ATopic.FileName, LText) then
    Exit;
  Result := TCWSHelpMarkdownParser.ParseText(LText);
end;

function TCWSHelpProject.GetDocument(ATopic: TCWSHelpTopic): TCWSHelpDocument;
var
  LEntry: TCacheEntry;
begin
  Result := nil;
  if ATopic = nil then
    Exit;
  Inc(FStamp);
  if FCache.TryGetValue(ATopic, LEntry) then
  begin
    LEntry.Stamp := FStamp;
    FCache[ATopic] := LEntry;
    Exit(LEntry.Document);
  end;
  Result := ParseTopic(ATopic);
  if Result = nil then
    Exit;
  LEntry.Document := Result;
  LEntry.Stamp := FStamp;
  FCache.Add(ATopic, LEntry);
  TrimCache;
end;

procedure TCWSHelpProject.TrimCache;
var
  LPair: TPair<TCWSHelpTopic, TCacheEntry>;
  LOldest: TCWSHelpTopic;
  LOldestStamp: Int64;
begin
  if FCacheSize <= 0 then
    Exit;
  while FCache.Count > FCacheSize do
  begin
    LOldest := nil;
    LOldestStamp := High(Int64);
    for LPair in FCache do
      if LPair.Value.Stamp < LOldestStamp then
      begin
        LOldestStamp := LPair.Value.Stamp;
        LOldest := LPair.Key;
      end;
    if LOldest = nil then
      Break;
    FCache[LOldest].Document.Free;
    FCache.Remove(LOldest);
  end;
end;

procedure TCWSHelpProject.SetCacheSize(AValue: Integer);
begin
  if AValue < 0 then
    AValue := 0;
  FCacheSize := AValue;
  TrimCache;
end;

procedure TCWSHelpProject.ClearCache;
var
  LEntry: TCacheEntry;
begin
  for LEntry in FCache.Values do
    LEntry.Document.Free;
  FCache.Clear;
end;

function TCWSHelpProject.ResolveResource(ATopic: TCWSHelpTopic; const ASource: string): string;
begin
  if ATopic = nil then
    Result := TCWSHelpContentSource.ResolvePath('', ASource)
  else
    Result := TCWSHelpContentSource.ResolvePath(ATopic.FileName, ASource);
end;

function TCWSHelpProject.OpenResource(ATopic: TCWSHelpTopic; const ASource: string): TStream;
begin
  if not FSource.TryOpenStream(ResolveResource(ATopic, ASource), Result) then
    Result := nil;
end;

function TCWSHelpProject.InsertTopic(AParent: TCWSHelpTopic; AIndex: Integer;
  const AId, AFileName, ATitle: string): TCWSHelpTopic;
var
  LList: TObjectList<TCWSHelpTopic>;
begin
  if AParent = nil then
    LList := FRoots
  else if AParent.FProject = Self then
    LList := AParent.FChildren
  else
    raise ECWSHelpProjectError.Create('Help project: the parent belongs to another project');
  if (AIndex < 0) or (AIndex > LList.Count) then
    AIndex := LList.Count;
  Result := TCWSHelpTopic.Create(Self, AParent);
  LList.Insert(AIndex, Result);
  Result.FId := AId;
  Result.FFileName := AFileName;
  Result.FTitle := ATitle;
  Reindex;
end;

procedure TCWSHelpProject.MoveTopic(ATopic, ANewParent: TCWSHelpTopic; AIndex: Integer);
var
  LOld, LNew: TObjectList<TCWSHelpTopic>;
begin
  if (ATopic = nil) or (ATopic.FProject <> Self) or
    ((ANewParent <> nil) and (ANewParent.FProject <> Self)) then
    raise ECWSHelpProjectError.Create('Help project: the topic belongs to another project');
  if (ANewParent <> nil) and ANewParent.IsDescendantOf(ATopic) then
    raise ECWSHelpProjectError.Create('Help project: a topic cannot be moved into itself');
  if ATopic.FParent = nil then
    LOld := FRoots
  else
    LOld := ATopic.FParent.FChildren;
  if ANewParent = nil then
    LNew := FRoots
  else
    LNew := ANewParent.FChildren;
  LOld.Extract(ATopic);
  if (AIndex < 0) or (AIndex > LNew.Count) then
    AIndex := LNew.Count;
  LNew.Insert(AIndex, ATopic);
  ATopic.FParent := ANewParent;
  Reindex;
end;

procedure TCWSHelpProject.EvictCache(ATopic: TCWSHelpTopic);
var
  LEntry: TCacheEntry;
  LChild: TCWSHelpTopic;
begin
  if FCache.TryGetValue(ATopic, LEntry) then
  begin
    LEntry.Document.Free;
    FCache.Remove(ATopic);
  end;
  for LChild in ATopic.FChildren do
    EvictCache(LChild);
end;

procedure TCWSHelpProject.DeleteTopic(ATopic: TCWSHelpTopic);
begin
  if (ATopic = nil) or (ATopic.FProject <> Self) then
    raise ECWSHelpProjectError.Create('Help project: the topic belongs to another project');
  // before freeing: a new topic may get the address of a freed one
  EvictCache(ATopic);
  if ATopic.FParent = nil then
    FRoots.Remove(ATopic)
  else
    ATopic.FParent.FChildren.Remove(ATopic);
  Reindex;
end;

function TCWSHelpProject.SaveToJSON: string;

  function TopicArray(ATopics: TObjectList<TCWSHelpTopic>; AIndent: Integer): string;

    function Entry(ATopic: TCWSHelpTopic; AEntryIndent: Integer): string;
    var
      LMembers: TList<string>;
      LValues: TArray<string>;
      LIndex: Integer;
    begin
      if (ATopic.FId = '') and (ATopic.FFileName = '') and (ATopic.FTitle = '') then
        raise ECWSHelpProjectError.Create('Help project: a topic needs an "id", "file" or "title"');
      LMembers := TList<string>.Create;
      try
        if ATopic.FId <> '' then
          LMembers.Add('"id": ' + JsonQuote(ATopic.FId));
        // always written: without it loading would pick up <id>.md
        LMembers.Add('"file": ' + JsonQuote(ATopic.FFileName));
        LMembers.Add('"title": ' + JsonQuote(ATopic.FTitle));
        if Length(ATopic.FHelpContexts) > 0 then
        begin
          SetLength(LValues, Length(ATopic.FHelpContexts));
          for LIndex := 0 to High(LValues) do
            LValues[LIndex] := IntToStr(ATopic.FHelpContexts[LIndex]);
          LMembers.Add('"contexts": ' + JsonLine(LValues));
        end;
        if Length(ATopic.FKeywords) > 0 then
        begin
          SetLength(LValues, Length(ATopic.FKeywords));
          for LIndex := 0 to High(LValues) do
            LValues[LIndex] := JsonQuote(ATopic.FKeywords[LIndex]);
          LMembers.Add('"keywords": ' + JsonLine(LValues));
        end;
        AddExtra(LMembers, ATopic.FExtra, AEntryIndent + 2);
        if ATopic.FChildren.Count > 0 then
          LMembers.Add('"children": ' + TopicArray(ATopic.FChildren, AEntryIndent + 2));
        Result := JsonBlock('{', '}', LMembers.ToArray, AEntryIndent);
      finally
        LMembers.Free;
      end;
    end;

  var
    LItems: TArray<string>;
    LIndex: Integer;
  begin
    SetLength(LItems, ATopics.Count);
    for LIndex := 0 to ATopics.Count - 1 do
      LItems[LIndex] := Entry(ATopics[LIndex], AIndent + 2);
    Result := JsonBlock('[', ']', LItems, AIndent);
  end;

var
  LMembers: TList<string>;
begin
  LMembers := TList<string>.Create;
  try
    if FTitle <> '' then
      LMembers.Add('"title": ' + JsonQuote(FTitle));
    if FHomeId <> '' then
      LMembers.Add('"home": ' + JsonQuote(FHomeId));
    AddExtra(LMembers, FExtra, 2);
    LMembers.Add('"topics": ' + TopicArray(FRoots, 2));
    Result := JsonBlock('{', '}', LMembers.ToArray, 0) + #10;
  finally
    LMembers.Free;
  end;
end;

procedure TCWSHelpProject.SaveToFile(const AFileName: string);
var
  LBytes: TBytes;
  LTemp: string;
  LStream: TFileStream;
begin
  LBytes := TEncoding.UTF8.GetBytes(SaveToJSON);
  LTemp := CWSHelpTempFileName(AFileName);
  try
    LStream := TFileStream.Create(LTemp, fmCreate);
    try
      LStream.WriteBuffer(LBytes[0], Length(LBytes));
    finally
      LStream.Free;
    end;
    CWSHelpReplaceFile(LTemp, AFileName);
  finally
    System.SysUtils.DeleteFile(LTemp); // only left after a failure
  end;
end;

end.
