unit CWS.HelpEditor.Model;

{ The open help project of the editor: the table of contents, the texts of the
  topic files in memory, what is unsaved and how it is saved. Questions to the
  user are answered through a callback, so there is no UI in this unit.

  Texts are kept per file (TCWSHelpTextBuffer). Files are only written by Save
  (and by NewProject and ImportImage, which never replace a file). Removing a
  topic never deletes its file. A file is only deleted by Save after Apply moved
  its text to a new file name. }

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections,
  CWS.Help.Core.Document, CWS.Help.Core.Content, CWS.Help.Core.Project,
  CWS.Help.Core.Check, CWS.HelpEditor.Buffer;

type
  TCWSHelpTopicField = (htfTitle, htfId, htfFile, htfContexts, htfKeywords);

  /// <summary>Topic properties as the user types them.</summary>
  TCWSHelpTopicData = record
    Title: string;
    Id: string;
    /// '' = a group without text.
    FileName: string;
    /// Integers separated by commas or spaces.
    Contexts: string;
    /// One keyword per line.
    Keywords: string;
    IsHome: Boolean;
  end;

  /// <summary>What another file name of a topic means for its text.</summary>
  TCWSHelpFileChange = (
    hfcNone,
    hfcToGroup,     // no file any more; the old one stays on disk
    hfcExisting,    // the new file exists: its text is used
    hfcNew,         // the topic had no file: a new one is created
    hfcMove,        // the text goes to the new name (nothing on disk yet)
    hfcMoveOnDisk); // the same, but the old file on disk would be renamed

  TCWSHelpDropMode = (hdmBefore, hdmAfter, hdmInto);
  TCWSHelpConflictAnswer = (hcaOverwrite, hcaSkip, hcaCancel);
  /// <summary>Asked for a file that was changed by another program.</summary>
  TCWSHelpConflictFunc = reference to function(const AFileName: string): TCWSHelpConflictAnswer;

  TCWSHelpEditorModel = class
  private
    FProject: TCWSHelpProject;
    FFolder: string;
    FProjectFile: string;
    FProjectBytes: TBytes;
    FProjectExists: Boolean;
    FSavedJson: string;
    FStructureModified: Boolean;
    /// lower-case file name -> text
    FBuffers: TObjectDictionary<string, TCWSHelpTextBuffer>;
    function GetIsOpen: Boolean;
    procedure RequireProject;
    procedure StructureChanged;
    procedure RememberProjectFile;
    function ProjectFileToWrite: string;
    function ProjectFileChangedOnDisk: Boolean;
    function IsFileUsed(const AFileName: string; AExcept: TCWSHelpTopic): Boolean;
    function FindBuffer(const AFileName: string): TCWSHelpTextBuffer;
    function NewBuffer(const AFileName: string): TCWSHelpTextBuffer;
    procedure RenameBuffer(ABuffer: TCWSHelpTextBuffer; const ANewFileName: string);
    procedure PruneBuffers;
    procedure MoveText(ATopic: TCWSHelpTopic; const ANewFileName, ANewText: string;
      AKeepText: Boolean);
    procedure RemoveMovedFiles;
    function UnsavedBuffers: TArray<TCWSHelpTextBuffer>;
    function SiblingCount(ATopic: TCWSHelpTopic): Integer;
    function ValidateId(ATopic: TCWSHelpTopic; const AData: TCWSHelpTopicData;
      out AMessage: string): Boolean;
    function ValidateFile(ATopic: TCWSHelpTopic; const AFileName: string;
      out AMessage: string): Boolean;
  public
    constructor Create;
    destructor Destroy; override;

    { Project }
    /// <summary>Opens a folder, or the folder of a help.json / toc.json file. An
    /// exception leaves the project that is open now untouched.</summary>
    procedure Open(const APath: string);
    /// <summary>Creates help.json and index.md in AFolder (created when needed)
    /// and opens it. Existing files are never changed; a folder that already has
    /// a project file raises ECWSHelpEditorError.</summary>
    procedure NewProject(const AFolder, ATitle: string);
    procedure Close;
    /// <summary>Writes the changed texts and the project file. AOnConflict (nil =
    /// overwrite) is asked before anything is written. False = cancelled.</summary>
    function Save(const AOnConflict: TCWSHelpConflictFunc = nil): Boolean;
    function Modified: Boolean;
    /// <summary>Issues of the files on disk: call Save first.</summary>
    function Check: TArray<TCWSHelpIssue>;
    procedure ExportZip(const AZipFile: string);

    { Tree }
    /// <summary>Id that is free as an id and as a file name in AFolder (a source
    /// path).</summary>
    function UniqueId(const ATitle: string; const AFolder: string = ''): string;
    /// <summary>The file of the new topic goes to the folder of its parent; it is
    /// created by Save.</summary>
    function AddTopic(AParent: TCWSHelpTopic; AIndex: Integer; const ATitle: string;
      AIsGroup: Boolean = False): TCWSHelpTopic;
    /// <summary>Takes the topic and its children out of the contents.</summary>
    procedure RemoveTopic(ATopic: TCWSHelpTopic);
    function CanMove(ATopic: TCWSHelpTopic; ADelta: Integer): Boolean;
    procedure Move(ATopic: TCWSHelpTopic; ADelta: Integer);
    function CanIndent(ATopic: TCWSHelpTopic): Boolean;
    procedure Indent(ATopic: TCWSHelpTopic);
    function CanOutdent(ATopic: TCWSHelpTopic): Boolean;
    procedure Outdent(ATopic: TCWSHelpTopic);
    function CanDrop(ATopic, ATarget: TCWSHelpTopic): Boolean;
    /// <summary>ATarget = nil: to the end of the contents.</summary>
    procedure Drop(ATopic, ATarget: TCWSHelpTopic; AMode: TCWSHelpDropMode);
    /// <summary>True while ATopic is part of the open project.</summary>
    function HasTopic(ATopic: TCWSHelpTopic): Boolean;
    function IsHome(ATopic: TCWSHelpTopic): Boolean;
    procedure SetTitle(const ATitle: string);

    { Properties }
    function ReadTopic(ATopic: TCWSHelpTopic): TCWSHelpTopicData;
    function Validate(ATopic: TCWSHelpTopic; const AData: TCWSHelpTopicData;
      out AField: TCWSHelpTopicField; out AMessage: string): Boolean;
    function FileChange(ATopic: TCWSHelpTopic; const AFileName: string): TCWSHelpFileChange;
    /// <summary>Stores valid properties. AMoveText: the text (and with the next
    /// Save the file on disk) goes to a new file name; otherwise the topic starts
    /// with a new text.</summary>
    procedure Apply(ATopic: TCWSHelpTopic; const AData: TCWSHelpTopicData;
      AMoveText: Boolean = True);

    { Texts }
    /// <summary>Text of the topic, loaded when needed; nil for a group. A text
    /// without changes is read again when the file on disk is newer.</summary>
    function Buffer(ATopic: TCWSHelpTopic): TCWSHelpTextBuffer;
    function TopicModified(ATopic: TCWSHelpTopic): Boolean;
    /// <summary>The caller owns the stream; nil when there is no such file.</summary>
    function OpenImage(ATopic: TCWSHelpTopic; const ASource: string): TStream;
    /// <summary>Topic of a link in ATopic ("topic:id#a", "file.md#a").</summary>
    function ResolveLink(ATopic: TCWSHelpTopic; const ATarget: TCWSHelpLinkTarget;
      out ALinked: TCWSHelpTopic; out AAnchor: string): Boolean;
    /// <summary>Headings of the text in memory as "id=title".</summary>
    procedure ListHeadings(ATopic: TCWSHelpTopic; AList: TStrings);

    { Files }
    /// <summary>File on disk of a source path. Raises ECWSHelpEditorError for a
    /// path outside of the help folder.</summary>
    function PhysicalName(const AFileName: string): string;
    function IsInFolder(const AFile: string): Boolean;
    /// <summary>Link target of a file in the help folder for ATopic.</summary>
    function RelativeLink(ATopic: TCWSHelpTopic; const AFile: string): string;
    /// <summary>Copies a file to the folder "img" under a free name and returns the
    /// new file.</summary>
    function ImportImage(const AFile: string): string;

    property IsOpen: Boolean read GetIsOpen;
    property Project: TCWSHelpProject read FProject;
    /// <summary>Help folder without a trailing backslash.</summary>
    property Folder: string read FFolder;
    /// <summary>"help.json" or "toc.json"; '' before the first Save of a folder
    /// without a project file.</summary>
    property ProjectFile: string read FProjectFile;
    /// <summary>The table of contents differs from the project file.</summary>
    property StructureModified: Boolean read FStructureModified;
  end;

/// <summary>Lower-case name made of letters, digits and '-' for ids and files.</summary>
function CWSHelpSlug(const ATitle: string): string;
function CWSHelpParseContexts(const AText: string; out AContexts: TArray<Integer>;
  out AMessage: string): Boolean;

implementation

uses
  Winapi.Windows, System.IOUtils, System.Character, System.Generics.Defaults,
  CWS.Help.Core.Parser, CWS.Help.Core.Pack;

const
  DefaultProjectFile = 'help.json';
  IndexFile = 'index.md';
  ImageFolder = 'img';
  MaxSlugLength = 60;

{ Names }

/// <summary>Splits accents off (a + ogonek), so that they can be dropped.</summary>
function DecomposeAccents(const AText: string): string;
var
  LLength: Integer;
begin
  Result := AText;
  if AText = '' then
    Exit;
  LLength := NormalizeString(NormalizationD, PChar(AText), Length(AText), nil, 0);
  if LLength <= 0 then
    Exit;
  SetLength(Result, LLength);
  LLength := NormalizeString(NormalizationD, PChar(AText), Length(AText), PChar(Result),
    LLength);
  if LLength > 0 then
    SetLength(Result, LLength)
  else
    Result := AText;
end;

/// <summary>Device names such as CON, with or without an extension.</summary>
function IsReservedName(const AName: string): Boolean;
var
  LName: string;
begin
  LName := AName.ToUpper;
  if LName.IndexOf('.') >= 0 then
    LName := LName.Substring(0, LName.IndexOf('.'));
  Result := (LName = 'CON') or (LName = 'PRN') or (LName = 'AUX') or (LName = 'NUL') or
    ((Length(LName) = 4) and (LName.StartsWith('COM') or LName.StartsWith('LPT')) and
    CharInSet(LName[4], ['0'..'9']));
end;

function CWSHelpSlug(const ATitle: string): string;
var
  LChar: Char;
begin
  Result := '';
  // l with stroke and sharp s have no decomposition
  for LChar in DecomposeAccents(ATitle.ToLower.Replace(#$0142, 'l').Replace(#$00DF, 'ss')) do
    if LChar.IsLetterOrDigit then
      Result := Result + LChar
    else if (LChar.GetUnicodeCategory <> TUnicodeCategory.ucNonSpacingMark) and
      (Result <> '') and not Result.EndsWith('-') then
      Result := Result + '-';
  Result := Copy(Result, 1, MaxSlugLength).TrimRight(['-']);
  if Result = '' then
    Result := 'topic'
  else if IsReservedName(Result) then
    Result := 'topic-' + Result;
end;

function CWSHelpParseContexts(const AText: string; out AContexts: TArray<Integer>;
  out AMessage: string): Boolean;
var
  LPart: string;
  LNumber: Integer;
  LList: TList<Integer>;
begin
  AContexts := nil;
  AMessage := '';
  LList := TList<Integer>.Create;
  try
    for LPart in AText.Split([',', ';', ' ', #9, #13, #10], TStringSplitOptions.ExcludeEmpty) do
    begin
      // TryStrToInt accepts hexadecimal numbers too
      if not TryStrToInt(LPart, LNumber) or (LPart.IndexOfAny(['$', 'x', 'X']) >= 0) then
        AMessage := Format('"%s" is not a whole number.', [LPart])
      else if LList.Contains(LNumber) then
        AMessage := Format('The help context %d is listed twice.', [LNumber]);
      if AMessage <> '' then
        Exit(False);
      LList.Add(LNumber);
    end;
    AContexts := LList.ToArray;
    Result := True;
  finally
    LList.Free;
  end;
end;

function ParseKeywords(const AText: string): TArray<string>;
var
  LLine: string;
begin
  Result := nil;
  for LLine in CWSHelpNormalizeText(AText).Split([#10]) do
    if LLine.Trim <> '' then
      Result := Result + [LLine.Trim];
end;

/// <summary>'' or why AFileName cannot be a topic file.</summary>
function FileNameProblem(const AFileName: string): string;
var
  LPart, LExt: string;
begin
  if AFileName.IndexOfAny([':', '*', '?', '"', '<', '>', '|', '#']) >= 0 then
    Exit('The file must be a path in the help folder, without : * ? " < > | #');
  if AFileName.StartsWith('/') then
    Exit('The file name must be relative to the help folder.');
  for LPart in AFileName.Split(['/']) do
    if LPart = '..' then
      Exit('The file must be in the help folder.')
    else if (LPart = '') or LPart.EndsWith('.') or (LPart <> LPart.Trim) or
      IsReservedName(LPart) then
      Exit(Format('"%s" is not a valid file name.', [AFileName]));
  LExt := ExtractFileExt(AFileName);
  if not SameText(LExt, '.md') and not SameText(LExt, '.markdown') then
    Exit('The file name must end with .md');
  Result := '';
end;

function CleanFileName(const AText: string): string;
begin
  Result := AText.Trim.Replace('\', '/');
end;

function NewTopicText(const ATitle: string): string;
begin
  Result := '# ' + ATitle + #10#10;
end;

{ TCWSHelpEditorModel }

constructor TCWSHelpEditorModel.Create;
begin
  inherited Create;
  FBuffers := TObjectDictionary<string, TCWSHelpTextBuffer>.Create([doOwnsValues]);
end;

destructor TCWSHelpEditorModel.Destroy;
begin
  FProject.Free;
  FBuffers.Free;
  inherited;
end;

function TCWSHelpEditorModel.GetIsOpen: Boolean;
begin
  Result := FProject <> nil;
end;

procedure TCWSHelpEditorModel.RequireProject;
begin
  if FProject = nil then
    raise ECWSHelpEditorError.Create('No help project is open.');
end;

procedure TCWSHelpEditorModel.Close;
begin
  FBuffers.Clear;
  FreeAndNil(FProject);
  FFolder := '';
  FProjectFile := '';
  FProjectBytes := nil;
  FProjectExists := False;
  FSavedJson := '';
  FStructureModified := False;
end;

procedure TCWSHelpEditorModel.Open(const APath: string);
var
  LFolder: string;
  LProject: TCWSHelpProject;
begin
  LFolder := TPath.GetFullPath(APath);
  if FileExists(LFolder) then
  begin
    if SameText(ExtractFileExt(LFolder), '.zip') then
      raise ECWSHelpEditorError.Create('Help archives (.zip) cannot be edited. Extract the ' +
        'archive and open the folder; "Export as zip" packs it again.');
    LFolder := ExtractFilePath(LFolder);
  end;
  if not TDirectory.Exists(LFolder) then
    raise ECWSHelpEditorError.CreateFmt('The folder "%s" does not exist.', [APath]);
  LFolder := ExcludeTrailingPathDelimiter(LFolder);
  LProject := TCWSHelpProject.CreateFromPath(LFolder);
  Close;
  FProject := LProject;
  FFolder := LFolder;
  FProjectFile := FProject.ProjectFile;
  FSavedJson := FProject.SaveToJSON;
  RememberProjectFile;
end;

procedure TCWSHelpEditorModel.NewProject(const AFolder, ATitle: string);
var
  LFolder, LName, LTitle: string;
  LFormat: TCWSHelpTextFormat;
begin
  LFolder := ExcludeTrailingPathDelimiter(TPath.GetFullPath(AFolder));
  for LName in CWSHelpProjectFileNames do
    if FileExists(TPath.Combine(LFolder, LName)) then
      raise ECWSHelpEditorError.CreateFmt('"%s" already has a help project (%s). Open it ' +
        'instead.', [LFolder, LName]);
  LTitle := ATitle.Trim;
  if LTitle = '' then
    LTitle := ExtractFileName(LFolder);
  if not FileExists(TPath.Combine(LFolder, IndexFile)) then
  begin
    LFormat := TCWSHelpTextFormat.CreateDefault;
    CWSHelpWriteFile(TPath.Combine(LFolder, IndexFile),
      CWSHelpEncodeText(NewTopicText(LTitle), '', LFormat), False);
  end;
  Open(LFolder);
  FProject.Title := LTitle;
  StructureChanged;
  Save;
end;

procedure TCWSHelpEditorModel.RememberProjectFile;
begin
  FProjectBytes := nil;
  FProjectExists := (FProjectFile <> '') and
    CWSHelpReadFile(TPath.Combine(FFolder, FProjectFile), FProjectBytes);
end;

function TCWSHelpEditorModel.ProjectFileToWrite: string;
begin
  Result := FProjectFile;
  if Result = '' then
    Result := DefaultProjectFile;
end;

function TCWSHelpEditorModel.ProjectFileChangedOnDisk: Boolean;
var
  LBytes: TBytes;
  LExists: Boolean;
begin
  LExists := CWSHelpReadFile(TPath.Combine(FFolder, ProjectFileToWrite), LBytes);
  Result := (LExists <> FProjectExists) or not CWSHelpSameBytes(LBytes, FProjectBytes);
end;

procedure TCWSHelpEditorModel.StructureChanged;
begin
  FProject.Reindex;
  FStructureModified := FProject.SaveToJSON <> FSavedJson;
end;

function TCWSHelpEditorModel.Modified: Boolean;
begin
  Result := IsOpen and (FStructureModified or (Length(UnsavedBuffers) > 0));
end;

function TCWSHelpEditorModel.UnsavedBuffers: TArray<TCWSHelpTextBuffer>;
var
  LBuffer: TCWSHelpTextBuffer;
begin
  Result := nil;
  for LBuffer in FBuffers.Values do
    if LBuffer.NeedsSave then
      Result := Result + [LBuffer];
  TArray.Sort<TCWSHelpTextBuffer>(Result, TComparer<TCWSHelpTextBuffer>.Construct(
    function(const A, B: TCWSHelpTextBuffer): Integer
    begin
      Result := CompareText(A.FileName, B.FileName);
    end));
end;

function TCWSHelpEditorModel.Save(const AOnConflict: TCWSHelpConflictFunc): Boolean;
var
  LBuffer: TCWSHelpTextBuffer;
  LWrite: TArray<TCWSHelpTextBuffer>;
  LSaveProject: Boolean;

  /// <summary>Asks when AChanged; False only for Cancel.</summary>
  function Ask(AChanged: Boolean; const AFileName: string; out AWrite: Boolean): Boolean;
  var
    LAnswer: TCWSHelpConflictAnswer;
  begin
    LAnswer := hcaOverwrite;
    if AChanged and Assigned(AOnConflict) then
      LAnswer := AOnConflict(AFileName);
    AWrite := LAnswer = hcaOverwrite;
    Result := LAnswer <> hcaCancel;
  end;

var
  LYes: Boolean;
begin
  RequireProject;
  // all questions first, so that Cancel leaves the disk as it is
  LWrite := nil;
  for LBuffer in UnsavedBuffers do
  begin
    if not Ask(LBuffer.ChangedOnDisk(PhysicalName(LBuffer.FileName)), LBuffer.FileName, LYes) then
      Exit(False);
    if LYes then
      LWrite := LWrite + [LBuffer];
  end;
  LSaveProject := FStructureModified or (FProjectFile = '');
  if LSaveProject and not Ask(ProjectFileChangedOnDisk, ProjectFileToWrite, LSaveProject) then
    Exit(False);

  for LBuffer in LWrite do
    LBuffer.Save(PhysicalName(LBuffer.FileName));
  if LSaveProject then
  begin
    FProject.SaveToFile(TPath.Combine(FFolder, ProjectFileToWrite));
    FProjectFile := ProjectFileToWrite;
    FSavedJson := FProject.SaveToJSON;
    FStructureModified := False;
    RememberProjectFile;
  end;
  // the project file on disk does not name the old files any more
  if not FStructureModified then
    RemoveMovedFiles;
  FProject.ClearCache;
  if FProject.Source is TCWSHelpFolderSource then
    TCWSHelpFolderSource(FProject.Source).Refresh;
  Result := True;
end;

procedure TCWSHelpEditorModel.RemoveMovedFiles;
var
  LBuffer: TCWSHelpTextBuffer;
  LName: string;
  LBytes: TBytes;
begin
  for LBuffer in FBuffers.Values do
    if (LBuffer.MovedFrom <> '') and LBuffer.DiskExists then
    begin
      LName := PhysicalName(LBuffer.MovedFrom);
      // a file that is in use or was changed in the meantime stays
      if not IsFileUsed(LBuffer.MovedFrom, nil) and CWSHelpReadFile(LName, LBytes) and
        CWSHelpSameBytes(LBytes, LBuffer.MovedBytes) then
        System.SysUtils.DeleteFile(LName);
      LBuffer.ForgetMove;
    end;
end;

function TCWSHelpEditorModel.Check: TArray<TCWSHelpIssue>;
begin
  RequireProject;
  FProject.Reindex;
  Result := TCWSHelpProjectChecker.Check(FProject);
end;

procedure TCWSHelpEditorModel.ExportZip(const AZipFile: string);
begin
  RequireProject;
  if IsInFolder(AZipFile) then
    raise ECWSHelpEditorError.Create('Choose a target outside of the help folder; the ' +
      'archive would become part of the help.');
  TCWSHelpPacker.PackFolder(FFolder, AZipFile);
end;

{ Buffers }

function TCWSHelpEditorModel.FindBuffer(const AFileName: string): TCWSHelpTextBuffer;
begin
  if not FBuffers.TryGetValue(AFileName.ToLower, Result) then
    Result := nil;
end;

function TCWSHelpEditorModel.NewBuffer(const AFileName: string): TCWSHelpTextBuffer;
begin
  Result := TCWSHelpTextBuffer.Create(AFileName);
  FBuffers.Add(AFileName.ToLower, Result);
end;

procedure TCWSHelpEditorModel.RenameBuffer(ABuffer: TCWSHelpTextBuffer;
  const ANewFileName: string);
begin
  FBuffers.ExtractPair(ABuffer.FileName.ToLower);
  ABuffer.Rename(ANewFileName);
  FBuffers.Add(ANewFileName.ToLower, ABuffer);
end;

function TCWSHelpEditorModel.Buffer(ATopic: TCWSHelpTopic): TCWSHelpTextBuffer;
var
  LName: string;
begin
  if (ATopic = nil) or not ATopic.HasContent then
    Exit(nil);
  LName := PhysicalName(ATopic.FileName);
  Result := FindBuffer(ATopic.FileName);
  if Result = nil then
  begin
    Result := NewBuffer(ATopic.FileName);
    try
      Result.Load(LName);
    except
      FBuffers.Remove(ATopic.FileName.ToLower);
      raise;
    end;
  end
  else if not Result.NeedsSave and Result.ChangedOnDisk(LName) then
    Result.Load(LName);
end;

function TCWSHelpEditorModel.TopicModified(ATopic: TCWSHelpTopic): Boolean;
var
  LBuffer: TCWSHelpTextBuffer;
begin
  LBuffer := FindBuffer(ATopic.FileName);
  Result := (LBuffer <> nil) and LBuffer.NeedsSave;
end;

function TCWSHelpEditorModel.IsFileUsed(const AFileName: string;
  AExcept: TCWSHelpTopic): Boolean;
var
  LIndex: Integer;
begin
  Result := False;
  for LIndex := 0 to FProject.TopicCount - 1 do
    if (FProject[LIndex] <> AExcept) and SameText(FProject[LIndex].FileName, AFileName) then
      Exit(True);
end;

/// <summary>Forgets the texts of topics that are not in the contents any more,
/// except changes of files on disk: those are still saved.</summary>
procedure TCWSHelpEditorModel.PruneBuffers;
var
  LBuffer: TCWSHelpTextBuffer;
begin
  for LBuffer in FBuffers.Values.ToArray do
    if not IsFileUsed(LBuffer.FileName, nil) then
    begin
      // the topic was removed before its new file name was saved
      if (LBuffer.MovedFrom <> '') and (FindBuffer(LBuffer.MovedFrom) = nil) then
        RenameBuffer(LBuffer, LBuffer.MovedFrom);
      if not LBuffer.DiskExists or not LBuffer.NeedsSave then
        FBuffers.Remove(LBuffer.FileName.ToLower);
    end;
end;

/// <summary>Gives ATopic a text under a file name that is not in use yet: its own
/// one (AKeepText) or ANewText.</summary>
procedure TCWSHelpEditorModel.MoveText(ATopic: TCWSHelpTopic;
  const ANewFileName, ANewText: string; AKeepText: Boolean);
var
  LOld, LNew: TCWSHelpTextBuffer;
begin
  LOld := Buffer(ATopic);
  if (LOld <> nil) and AKeepText and not IsFileUsed(ATopic.FileName, ATopic) then
  begin
    RenameBuffer(LOld, ANewFileName);
    Exit;
  end;
  LNew := NewBuffer(ANewFileName);
  if (LOld <> nil) and AKeepText then
    LNew.CopyTextFrom(LOld) // another topic still shows the old file
  else
    LNew.Text := ANewText;
  LNew.CreateOnSave := True;
end;

{ Tree }

function TCWSHelpEditorModel.UniqueId(const ATitle, AFolder: string): string;
var
  LBase, LFile: string;
  LNumber: Integer;
begin
  RequireProject;
  LBase := CWSHelpSlug(ATitle);
  LNumber := 1;
  Result := LBase;
  repeat
    LFile := Result + '.md';
    if AFolder <> '' then
      LFile := AFolder + '/' + LFile;
    if (FProject.FindTopic(Result) = nil) and not IsFileUsed(LFile, nil) and
      (FindBuffer(LFile) = nil) and not FileExists(PhysicalName(LFile)) then
      Exit;
    Inc(LNumber);
    Result := LBase + '-' + LNumber.ToString;
  until False;
end;

function TCWSHelpEditorModel.AddTopic(AParent: TCWSHelpTopic; AIndex: Integer;
  const ATitle: string; AIsGroup: Boolean): TCWSHelpTopic;
var
  LId, LFolder, LFile: string;
  LBuffer: TCWSHelpTextBuffer;
begin
  RequireProject;
  LFolder := '';
  if AParent <> nil then
    LFolder := TCWSHelpContentSource.ExtractDir(AParent.FileName);
  LId := UniqueId(ATitle, LFolder);
  LFile := '';
  if not AIsGroup then
  begin
    LFile := LId + '.md';
    if LFolder <> '' then
      LFile := LFolder + '/' + LFile;
  end;
  Result := FProject.InsertTopic(AParent, AIndex, LId, LFile, ATitle);
  if not AIsGroup then
  begin
    LBuffer := NewBuffer(LFile);
    LBuffer.CreateOnSave := True;
    LBuffer.Text := NewTopicText(ATitle);
  end;
  StructureChanged;
end;

procedure TCWSHelpEditorModel.RemoveTopic(ATopic: TCWSHelpTopic);
begin
  RequireProject;
  FProject.DeleteTopic(ATopic);
  // the home page was removed: the first topic takes its place
  if (FProject.HomeId <> '') and (FProject.FindTopic(FProject.HomeId) = nil) then
    FProject.HomeId := '';
  PruneBuffers;
  StructureChanged;
end;

/// <summary>Number of topics on the level of ATopic.</summary>
function TCWSHelpEditorModel.SiblingCount(ATopic: TCWSHelpTopic): Integer;
begin
  if ATopic.Parent = nil then
    Result := FProject.RootCount
  else
    Result := ATopic.Parent.ChildCount;
end;

function TCWSHelpEditorModel.CanMove(ATopic: TCWSHelpTopic; ADelta: Integer): Boolean;
var
  LIndex: Integer;
begin
  if ATopic = nil then
    Exit(False);
  LIndex := ATopic.IndexInParent + ADelta;
  Result := (LIndex >= 0) and (LIndex < SiblingCount(ATopic));
end;

procedure TCWSHelpEditorModel.Move(ATopic: TCWSHelpTopic; ADelta: Integer);
begin
  if not CanMove(ATopic, ADelta) then
    Exit;
  FProject.MoveTopic(ATopic, ATopic.Parent, ATopic.IndexInParent + ADelta);
  StructureChanged;
end;

function TCWSHelpEditorModel.CanIndent(ATopic: TCWSHelpTopic): Boolean;
begin
  Result := (ATopic <> nil) and (ATopic.IndexInParent > 0);
end;

procedure TCWSHelpEditorModel.Indent(ATopic: TCWSHelpTopic);
var
  LPrevious: TCWSHelpTopic;
begin
  if not CanIndent(ATopic) then
    Exit;
  if ATopic.Parent = nil then
    LPrevious := FProject.Roots[ATopic.IndexInParent - 1]
  else
    LPrevious := ATopic.Parent[ATopic.IndexInParent - 1];
  FProject.MoveTopic(ATopic, LPrevious, -1);
  StructureChanged;
end;

function TCWSHelpEditorModel.CanOutdent(ATopic: TCWSHelpTopic): Boolean;
begin
  Result := (ATopic <> nil) and (ATopic.Parent <> nil);
end;

procedure TCWSHelpEditorModel.Outdent(ATopic: TCWSHelpTopic);
begin
  if not CanOutdent(ATopic) then
    Exit;
  FProject.MoveTopic(ATopic, ATopic.Parent.Parent, ATopic.Parent.IndexInParent + 1);
  StructureChanged;
end;

function TCWSHelpEditorModel.CanDrop(ATopic, ATarget: TCWSHelpTopic): Boolean;
begin
  Result := (ATopic <> nil) and ((ATarget = nil) or not ATarget.IsDescendantOf(ATopic));
end;

procedure TCWSHelpEditorModel.Drop(ATopic, ATarget: TCWSHelpTopic; AMode: TCWSHelpDropMode);
var
  LIndex: Integer;
begin
  if not CanDrop(ATopic, ATarget) then
    Exit;
  if ATarget = nil then
    FProject.MoveTopic(ATopic, nil, -1)
  else if AMode = hdmInto then
    FProject.MoveTopic(ATopic, ATarget, -1)
  else
  begin
    LIndex := ATarget.IndexInParent;
    // the index counts without the moved topic
    if (ATopic.Parent = ATarget.Parent) and (ATopic.IndexInParent < LIndex) then
      Dec(LIndex);
    if AMode = hdmAfter then
      Inc(LIndex);
    FProject.MoveTopic(ATopic, ATarget.Parent, LIndex);
  end;
  StructureChanged;
end;

function TCWSHelpEditorModel.HasTopic(ATopic: TCWSHelpTopic): Boolean;
var
  LIndex: Integer;
begin
  Result := False;
  if (ATopic <> nil) and IsOpen then
    for LIndex := 0 to FProject.TopicCount - 1 do
      if FProject[LIndex] = ATopic then
        Exit(True);
end;

function TCWSHelpEditorModel.IsHome(ATopic: TCWSHelpTopic): Boolean;
begin
  Result := (ATopic <> nil) and ATopic.HasContent and (FProject.Home = ATopic);
end;

procedure TCWSHelpEditorModel.SetTitle(const ATitle: string);
begin
  RequireProject;
  FProject.Title := ATitle.Trim;
  StructureChanged;
end;

{ Properties }

function TCWSHelpEditorModel.ReadTopic(ATopic: TCWSHelpTopic): TCWSHelpTopicData;
var
  LContext: Integer;
begin
  Result.Title := ATopic.Title;
  Result.Id := ATopic.Id;
  Result.FileName := ATopic.FileName;
  Result.Contexts := '';
  for LContext in ATopic.HelpContexts do
  begin
    if Result.Contexts <> '' then
      Result.Contexts := Result.Contexts + ', ';
    Result.Contexts := Result.Contexts + LContext.ToString;
  end;
  Result.Keywords := string.Join(#13#10, ATopic.Keywords);
  Result.IsHome := IsHome(ATopic);
end;

function TCWSHelpEditorModel.ValidateId(ATopic: TCWSHelpTopic; const AData: TCWSHelpTopicData;
  out AMessage: string): Boolean;
var
  LId: string;
  LIndex: Integer;
begin
  AMessage := '';
  LId := AData.Id.Trim;
  if LId = '' then
  begin
    if AData.FileName.Trim <> '' then
      AMessage := 'A topic with a file needs an id.';
  end
  else
  begin
    // ids that the project already had are not judged
    if (LId <> ATopic.Id) and
      (LId.IndexOfAny([' ', #9, '#', '?', ':', '\', '(', ')', '<', '>', '"']) >= 0) then
      AMessage := 'The id must not contain spaces or any of # ? : \ ( ) < > "';
    for LIndex := 0 to FProject.TopicCount - 1 do
      if (FProject[LIndex] <> ATopic) and SameText(FProject[LIndex].Id, LId) and
        not SameText(LId, ATopic.Id) then
        AMessage := Format('The id "%s" is used by the topic "%s".',
          [LId, FProject[LIndex].Title]);
  end;
  Result := AMessage = '';
end;

function TCWSHelpEditorModel.ValidateFile(ATopic: TCWSHelpTopic; const AFileName: string;
  out AMessage: string): Boolean;
var
  LIndex: Integer;
begin
  AMessage := '';
  if (AFileName <> '') and (AFileName <> ATopic.FileName) then
  begin
    AMessage := FileNameProblem(AFileName);
    if AMessage = '' then
      for LIndex := 0 to FProject.TopicCount - 1 do
        if (FProject[LIndex] <> ATopic) and SameText(FProject[LIndex].FileName, AFileName) then
          AMessage := Format('The file "%s" is used by the topic "%s".',
            [AFileName, FProject[LIndex].Title]);
  end;
  Result := AMessage = '';
end;

function TCWSHelpEditorModel.Validate(ATopic: TCWSHelpTopic; const AData: TCWSHelpTopicData;
  out AField: TCWSHelpTopicField; out AMessage: string): Boolean;
var
  LContexts: TArray<Integer>;
begin
  Result := False;
  AMessage := '';
  AField := htfTitle;
  if AData.Title.Trim = '' then
  begin
    AMessage := 'The topic needs a title.';
    Exit;
  end;
  AField := htfId;
  if not ValidateId(ATopic, AData, AMessage) then
    Exit;
  AField := htfFile;
  if not ValidateFile(ATopic, CleanFileName(AData.FileName), AMessage) then
    Exit;
  AField := htfContexts;
  Result := CWSHelpParseContexts(AData.Contexts, LContexts, AMessage);
end;

function TCWSHelpEditorModel.FileChange(ATopic: TCWSHelpTopic;
  const AFileName: string): TCWSHelpFileChange;
var
  LFile: string;
  LBuffer: TCWSHelpTextBuffer;
begin
  LFile := CleanFileName(AFileName);
  LBuffer := FindBuffer(ATopic.FileName);
  if SameText(LFile, ATopic.FileName) then
    Result := hfcNone
  else if LFile = '' then
    Result := hfcToGroup
  else if (LBuffer <> nil) and SameText(LBuffer.MovedFrom, LFile) then
    Result := hfcMove // back to the name on disk
  else if (FindBuffer(LFile) <> nil) or FileExists(PhysicalName(LFile)) then
    Result := hfcExisting
  else if not ATopic.HasContent then
    Result := hfcNew
  else if FileExists(PhysicalName(ATopic.FileName)) then
    Result := hfcMoveOnDisk
  else
    Result := hfcMove;
end;

procedure TCWSHelpEditorModel.Apply(ATopic: TCWSHelpTopic; const AData: TCWSHelpTopicData;
  AMoveText: Boolean);
var
  LField: TCWSHelpTopicField;
  LMessage, LFile: string;
  LContexts: TArray<Integer>;
  LWasHome: Boolean;
begin
  RequireProject;
  if not Validate(ATopic, AData, LField, LMessage) then
    raise ECWSHelpEditorError.Create(LMessage);
  LFile := CleanFileName(AData.FileName);
  LWasHome := (FProject.HomeId <> '') and (FProject.FindTopic(FProject.HomeId) = ATopic);
  if FileChange(ATopic, LFile) in [hfcNew, hfcMove, hfcMoveOnDisk] then
    MoveText(ATopic, LFile, NewTopicText(AData.Title.Trim), AMoveText);
  ATopic.Title := AData.Title.Trim;
  ATopic.Id := AData.Id.Trim;
  ATopic.FileName := LFile;
  CWSHelpParseContexts(AData.Contexts, LContexts, LMessage);
  ATopic.HelpContexts := LContexts;
  ATopic.Keywords := ParseKeywords(AData.Keywords);
  FProject.Reindex;
  if LWasHome or (AData.IsHome and not IsHome(ATopic)) then
    FProject.HomeId := ATopic.Id;
  PruneBuffers;
  StructureChanged;
end;

{ Texts }

function TCWSHelpEditorModel.OpenImage(ATopic: TCWSHelpTopic; const ASource: string): TStream;
begin
  Result := FProject.OpenResource(ATopic, ASource);
end;

function TCWSHelpEditorModel.ResolveLink(ATopic: TCWSHelpTopic;
  const ATarget: TCWSHelpLinkTarget; out ALinked: TCWSHelpTopic; out AAnchor: string): Boolean;
var
  LUrl: string;
  LHash: Integer;
begin
  ALinked := nil;
  AAnchor := ATarget.Anchor;
  if ATarget.Kind = hlkInternalTopic then
    ALinked := FProject.ContentTopic(FProject.FindTopic(ATarget.Topic))
  else if (ATarget.Kind = hlkOther) and (ATarget.Scheme = '') and (ATopic <> nil) then
  begin
    LUrl := ATarget.Url;
    LHash := LUrl.IndexOf('#');
    if LHash >= 0 then
    begin
      AAnchor := LUrl.Substring(LHash + 1);
      LUrl := LUrl.Substring(0, LHash);
    end;
    if LUrl <> '' then
      ALinked := FProject.FindByFile(
        TCWSHelpContentSource.ResolvePath(ATopic.FileName, LUrl));
  end;
  Result := ALinked <> nil;
end;

procedure TCWSHelpEditorModel.ListHeadings(ATopic: TCWSHelpTopic; AList: TStrings);
var
  LBuffer: TCWSHelpTextBuffer;
  LDocument: TCWSHelpDocument;
  LIndex: Integer;
  LHeading: TCWSHelpHeading;
begin
  AList.Clear;
  LBuffer := Buffer(ATopic);
  if LBuffer = nil then
    Exit;
  LDocument := TCWSHelpMarkdownParser.ParseText(LBuffer.Text);
  try
    for LIndex := 0 to LDocument.ChildCount - 1 do
      if LDocument.Children[LIndex] is TCWSHelpHeading then
      begin
        LHeading := TCWSHelpHeading(LDocument.Children[LIndex]);
        if LHeading.AnchorId <> '' then
          AList.Add(LHeading.AnchorId + '=' + LHeading.PlainText);
      end;
  finally
    LDocument.Free;
  end;
end;

{ Files }

function TCWSHelpEditorModel.IsInFolder(const AFile: string): Boolean;
begin
  Result := TPath.GetFullPath(AFile).StartsWith(IncludeTrailingPathDelimiter(FFolder), True);
end;

function TCWSHelpEditorModel.PhysicalName(const AFileName: string): string;
begin
  if AFileName.IndexOfAny([':', '*', '?', '"', '<', '>', '|']) < 0 then
  begin
    Result := TPath.GetFullPath(TPath.Combine(FFolder, AFileName.Replace('/', PathDelim)));
    if IsInFolder(Result) then
      Exit;
  end;
  raise ECWSHelpEditorError.CreateFmt('"%s" is not a file in the help folder.', [AFileName]);
end;

function TCWSHelpEditorModel.RelativeLink(ATopic: TCWSHelpTopic; const AFile: string): string;
var
  LBase: string;
begin
  LBase := FFolder;
  if (ATopic <> nil) and ATopic.HasContent then
    LBase := ExtractFileDir(PhysicalName(ATopic.FileName));
  Result := ExtractRelativePath(IncludeTrailingPathDelimiter(LBase),
    TPath.GetFullPath(AFile)).Replace(PathDelim, '/');
end;

function TCWSHelpEditorModel.ImportImage(const AFile: string): string;
var
  LName, LExt: string;
  LNumber: Integer;
  LBytes: TBytes;
begin
  RequireProject;
  if not CWSHelpReadFile(AFile, LBytes) then
    raise ECWSHelpEditorError.CreateFmt('The file "%s" does not exist.', [AFile]);
  LExt := ExtractFileExt(AFile).ToLower;
  LName := CWSHelpSlug(ChangeFileExt(ExtractFileName(AFile), ''));
  Result := PhysicalName(ImageFolder + '/' + LName + LExt);
  LNumber := 1;
  while FileExists(Result) do
  begin
    Inc(LNumber);
    Result := PhysicalName(Format('%s/%s-%d%s', [ImageFolder, LName, LNumber, LExt]));
  end;
  CWSHelpWriteFile(Result, LBytes, False);
end;

end.
