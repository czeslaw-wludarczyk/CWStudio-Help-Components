unit CWS.Help.Test.Project;

{ Content sources (folder, zip in memory, sample zip) and help projects
  (JSON parsing, lookup, navigation, auto-build, document cache). }

interface

uses
  CWS.Help.Test.Framework;

procedure RegisterProjectTests(ARunner: TTestRunner);

/// <summary>Creates a zip source in memory from name/content pairs.</summary>
function CreateMemoryZipSource(const AFiles: array of string): TObject;
/// <summary>Samples\Content folder relative to the test executable.</summary>
function SampleContentDir: string;

implementation

uses
  System.SysUtils, System.Classes, System.Zip, System.IOUtils,
  CWS.Help.Core.Document, CWS.Help.Core.Content, CWS.Help.Core.Project;

function SampleContentDir: string;
begin
  Result := TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)),
    '..' + PathDelim + '..' + PathDelim + 'Samples' + PathDelim + 'Content'));
end;

function SamplePackFile: string;
begin
  Result := TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)),
    '..' + PathDelim + '..' + PathDelim + 'Samples' + PathDelim + 'HelpPack.zip'));
end;

function CreateMemoryZipSource(const AFiles: array of string): TObject;
var
  LStream: TMemoryStream;
  LZip: TZipFile;
  LIndex: Integer;
begin
  LStream := TMemoryStream.Create;
  try
    LZip := TZipFile.Create;
    try
      LZip.Open(LStream, zmWrite);
      LIndex := 0;
      while LIndex < High(AFiles) do
      begin
        LZip.Add(TEncoding.UTF8.GetBytes(AFiles[LIndex + 1]), AFiles[LIndex]);
        Inc(LIndex, 2);
      end;
      LZip.Close;
    finally
      LZip.Free;
    end;
    LStream.Position := 0;
    Result := TCWSHelpZipSource.Create(LStream, True);
  except
    LStream.Free;
    raise;
  end;
end;

function ZipSource(const AFiles: array of string): TCWSHelpContentSource;
begin
  Result := TCWSHelpContentSource(CreateMemoryZipSource(AFiles));
end;

procedure TestNormalizePath;
begin
  CheckEquals('a/b.md', TCWSHelpContentSource.NormalizePath('a\b.md'), 'backslash');
  CheckEquals('a/b.md', TCWSHelpContentSource.NormalizePath('/./a//b.md'), 'dots');
  CheckEquals('b.md', TCWSHelpContentSource.NormalizePath('a/../b.md'), 'parent');
  CheckEquals('b.md', TCWSHelpContentSource.NormalizePath('../../b.md'), 'never above root');
  CheckEquals('img/a.png', TCWSHelpContentSource.ResolvePath('guide/setup.md', '../img/a.png'),
    'resolve parent');
  CheckEquals('guide/img/a.png', TCWSHelpContentSource.ResolvePath('guide/setup.md', 'img/a.png?x=1'),
    'resolve relative');
  CheckEquals('img/a.png', TCWSHelpContentSource.ResolvePath('guide/setup.md', '/img/a.png'),
    'resolve rooted');
  CheckEquals('https://x.org/a.png', TCWSHelpContentSource.ResolvePath('a.md', 'https://x.org/a.png'),
    'absolute URL kept');
  CheckEquals('guide', TCWSHelpContentSource.ExtractDir('guide\setup.md'), 'ExtractDir');
end;

procedure TestZipSource;
var
  LSource: TCWSHelpContentSource;
  LStream: TStream;
  LFiles: TArray<string>;
begin
  LSource := ZipSource(['Index.md', '# Start'#10'G'#$0119#$015B'l',
    'img\Logo.PNG', 'PNGDATA', 'docs/', '', 'docs/Guide.md', '# Guide']);
  try
    Check(LSource.Exists('index.md'), 'case-insensitive');
    Check(LSource.Exists('IMG/logo.png'), 'backslash entry, case-insensitive');
    Check(LSource.Exists('img\logo.png'), 'backslash lookup');
    Check(LSource.Exists('./docs/../docs/guide.md'), 'normalised lookup');
    Check(not LSource.Exists('missing.md'), 'missing');
    Check(not LSource.Exists('docs'), 'directory entry is not a file');
    CheckEquals('# Start'#10'G'#$0119#$015B'l', LSource.ReadText('INDEX.MD'), 'UTF-8 text');
    LStream := LSource.OpenStream('img/logo.png');
    try
      CheckEquals(7, Integer(LStream.Size), 'stream size');
    finally
      LStream.Free;
    end;
    Check(not LSource.TryOpenStream('nope.png', LStream) and (LStream = nil), 'TryOpenStream');
    LFiles := LSource.ListFiles('.md');
    CheckEquals(2, Length(LFiles), 'md files');
    CheckEquals('docs/Guide.md', LFiles[0], 'sorted, original case');
    CheckEquals('Index.md', LFiles[1], 'second');
    CheckEquals(3, Length(LSource.ListFiles), 'all files');
  finally
    LSource.Free;
  end;
end;

procedure TestMissingFileRaises;
var
  LSource: TCWSHelpContentSource;
  LRaised: Boolean;
begin
  LSource := ZipSource(['a.md', 'x']);
  try
    LRaised := False;
    try
      LSource.ReadText('b.md');
    except
      on ECWSHelpContentError do
        LRaised := True;
    end;
    Check(LRaised, 'ECWSHelpContentError expected');
  finally
    LSource.Free;
  end;
end;

procedure TestInvalidZip;
var
  LStream: TMemoryStream;
  LRaised: Boolean;
begin
  LStream := TMemoryStream.Create;
  LStream.WriteBuffer(PAnsiChar('not a zip file at all')^, 21);
  LStream.Position := 0;
  LRaised := False;
  try
    TCWSHelpZipSource.Create(LStream, True).Free;
  except
    on ECWSHelpContentError do
      LRaised := True;
  end;
  Check(LRaised, 'invalid archive raises');
end;

procedure TestResourceMissing;
var
  LRaised: Boolean;
begin
  Check(not TCWSHelpResourceSource.ResourceExists('CWSHELP_NO_SUCH_RESOURCE'), 'no resource');
  LRaised := False;
  try
    TCWSHelpResourceSource.Create('CWSHELP_NO_SUCH_RESOURCE').Free;
  except
    on ECWSHelpContentError do
      LRaised := True;
  end;
  Check(LRaised, 'missing resource raises');
end;

procedure TestFolderSource;
var
  LSource: TCWSHelpFolderSource;
  LFiles: TArray<string>;
begin
  LSource := TCWSHelpFolderSource.Create(SampleContentDir);
  try
    Check(LSource.Exists('index.md'), 'index.md');
    Check(LSource.Exists('IMG\LOGO.PNG'), 'case-insensitive image');
    Check(not LSource.Exists('../README.md'), 'cannot escape the root');
    LFiles := LSource.ListFiles('.md');
    Check(Length(LFiles) >= 5, 'md files');
    Check(LSource.ReadText('install.md').StartsWith('# Installation guide'), 'text');
  finally
    LSource.Free;
  end;
end;

const
  ProjectJson =
    '{"title": "Manual", "home": "start", "topics": [' +
    ' {"id": "start", "file": "index.md", "title": "Welcome", "contexts": [100, "101"],' +
    '  "keywords": ["Intro", "welcome"], "children": [' +
    '    {"id": "setup", "contexts": [200], "keywords": ["install", "intro"]},' +
    '    {"file": "docs/guide.md", "keywords": ["Guide"]}' +
    ' ]},' +
    ' {"id": "group", "title": "Reference", "children": [' +
    '    {"id": "api", "file": "api.md", "title": "API", "contexts": [300]}' +
    ' ]}' +
    ']}';

function CreateTestProject: TCWSHelpProject;
begin
  Result := TCWSHelpProject.Create(ZipSource([
    'index.md', '# Index title'#10'Hello',
    'setup.md', '# Setup'#10'Install it.',
    'docs/guide.md', '# User guide'#10'![pic](../img/p.png)',
    'api.md', '# API'#10'Functions.',
    'img/p.png', 'PNG',
    'help.json', ProjectJson]), True);
  try
    Result.Load;
  except
    Result.Free;
    raise;
  end;
end;

procedure TestProjectJson;
var
  LProject: TCWSHelpProject;
  LTopic: TCWSHelpTopic;
begin
  LProject := CreateTestProject;
  try
    CheckEquals('help.json', LProject.ProjectFile, 'project file');
    CheckEquals('Manual', LProject.Title, 'title');
    CheckEquals(2, LProject.RootCount, 'roots');
    CheckEquals(5, LProject.TopicCount, 'all topics');
    LTopic := LProject.Roots[0];
    CheckEquals('start', LTopic.Id, 'id');
    CheckEquals('index.md', LTopic.FileName, 'file');
    CheckEquals('Welcome', LTopic.Title, 'explicit title');
    CheckEquals(2, LTopic.ChildCount, 'children');
    CheckEquals('setup.md', LTopic[0].FileName, 'default file = id.md');
    CheckEquals('Setup', LTopic[0].Title, 'title from H1');
    CheckEquals('docs/guide', LTopic[1].Id, 'id from file');
    CheckEquals('User guide', LTopic[1].Title, 'title from H1 (sub folder)');
    Check(LTopic[1].Parent = LTopic, 'parent');
    CheckEquals(1, LTopic[1].Level, 'level');
    Check(not LProject.Roots[1].HasContent, 'grouping node');
    CheckEquals('Reference', LProject.Roots[1].Title, 'group title');
    CheckEquals(2, Length(LTopic.HelpContexts), 'contexts');
    CheckEquals(101, LTopic.HelpContexts[1], 'string context');
    Check(LProject.Home = LTopic, 'home');
  finally
    LProject.Free;
  end;
end;

procedure TestProjectLookup;
var
  LProject: TCWSHelpProject;
  LTopics: TArray<TCWSHelpTopic>;
  LTopic: TCWSHelpTopic;
  LAnchor: string;
  LPath: TArray<TCWSHelpTopic>;
begin
  LProject := CreateTestProject;
  try
    CheckEquals('setup', LProject.FindTopic('SETUP').Id, 'id case-insensitive');
    CheckEquals('setup', LProject.FindTopic('topic:setup#x').Id, 'topic: prefix + anchor');
    CheckEquals('start', LProject.FindTopic('index.md').Id, 'by file name');
    CheckEquals('start', LProject.FindTopic('index').Id, 'by file name without .md');
    CheckEquals('docs/guide', LProject.FindTopic('docs\guide.md').Id, 'by file with backslash');
    Check(LProject.FindTopic('nothing') = nil, 'unknown');
    CheckEquals('start', LProject.FindByContext(101).Id, 'context 101');
    CheckEquals('api', LProject.FindByContext(300).Id, 'context 300');
    Check(LProject.FindByContext(999) = nil, 'unknown context');
    LTopics := LProject.FindByKeyword('INTRO');
    CheckEquals(2, Length(LTopics), 'keyword intro');
    CheckEquals('start', LTopics[0].Id, 'reading order');
    CheckEquals('setup', LTopics[1].Id, 'second');
    CheckEquals(0, Length(LProject.FindByKeyword('none')), 'unknown keyword');
    CheckEquals('Guide,install,Intro,welcome', string.Join(',', LProject.Keywords), 'keyword list');
    Check(LProject.ResolveTopicRef('setup#steps', LTopic, LAnchor), 'ref');
    CheckEquals('setup', LTopic.Id, 'ref topic');
    CheckEquals('steps', LAnchor, 'ref anchor');
    Check(LProject.ResolveTopicRef('group', LTopic, LAnchor), 'group ref');
    CheckEquals('api', LTopic.Id, 'group resolves to first content child');
    LPath := LProject.Breadcrumbs(LProject.FindTopic('docs/guide'));
    CheckEquals(2, Length(LPath), 'breadcrumbs');
    CheckEquals('start', LPath[0].Id, 'crumb 0');
  finally
    LProject.Free;
  end;
end;

procedure TestProjectNavigation;
var
  LProject: TCWSHelpProject;
  LTopic: TCWSHelpTopic;
  LIds: string;
begin
  LProject := CreateTestProject;
  try
    LIds := '';
    LTopic := LProject.Home;
    while LTopic <> nil do
    begin
      LIds := LIds + LTopic.Id + ' ';
      LTopic := LProject.NextTopic(LTopic);
    end;
    CheckEquals('start setup docs/guide api ', LIds, 'next skips grouping nodes');
    CheckEquals('docs/guide', LProject.PreviousTopic(LProject.FindTopic('api')).Id, 'previous');
    Check(LProject.PreviousTopic(LProject.Home) = nil, 'no previous of first');
  finally
    LProject.Free;
  end;
end;

procedure TestProjectDocumentCache;
var
  LProject: TCWSHelpProject;
  LDoc1, LDoc2: TCWSHelpDocument;
  LStream: TStream;
  LGuide: TCWSHelpTopic;
begin
  LProject := CreateTestProject;
  try
    LDoc1 := LProject.GetDocument(LProject.Home);
    Check(LDoc1 <> nil, 'document');
    CheckEquals('Index title', LDoc1.Title, 'parsed');
    Check(LProject.GetDocument(LProject.Home) = LDoc1, 'cached');
    Check(LProject.GetDocument(LProject.Roots[1]) = nil, 'group has no document');
    LProject.CacheSize := 1;
    LDoc2 := LProject.GetDocument(LProject.FindTopic('setup'));
    Check(LDoc2 <> nil, 'second document');
    Check(LProject.GetDocument(LProject.FindTopic('setup')) = LDoc2, 'still cached');
    LDoc1 := LProject.ParseTopic(LProject.Home);
    try
      CheckEquals('Index title', LDoc1.Title, 'ParseTopic (caller owned)');
    finally
      LDoc1.Free;
    end;
    LGuide := LProject.FindTopic('docs/guide');
    CheckEquals('img/p.png', LProject.ResolveResource(LGuide, '../img/p.png'), 'resource path');
    LStream := LProject.OpenResource(LGuide, '../img/p.png');
    try
      Check(LStream <> nil, 'resource stream');
      CheckEquals(3, Integer(LStream.Size), 'resource size');
    finally
      LStream.Free;
    end;
    Check(LProject.OpenResource(LGuide, 'missing.png') = nil, 'missing resource');
  finally
    LProject.Free;
  end;
end;

procedure TestProjectAutoBuild;
var
  LProject: TCWSHelpProject;
begin
  LProject := TCWSHelpProject.Create(ZipSource([
    'b.md', 'No heading here',
    'index.md', '# Home page',
    'a.md', '## Not H1'#10'# Alpha',
    'img/x.png', 'PNG']), True);
  try
    LProject.Load;
    CheckEquals('', LProject.ProjectFile, 'no project file');
    CheckEquals(3, LProject.TopicCount, 'md files only');
    CheckEquals('index', LProject.Topics[0].Id, 'index first');
    CheckEquals('Home page', LProject.Topics[0].Title, 'title from H1');
    CheckEquals('Alpha', LProject.Topics[1].Title, 'first H1, not H2');
    CheckEquals('b', LProject.Topics[2].Title, 'file name fallback');
    Check(LProject.Home = LProject.Topics[0], 'home');
    CheckEquals('Home page', LProject.Title, 'project title');
  finally
    LProject.Free;
  end;
end;

procedure TestProjectInvalidJson;
var
  LProject: TCWSHelpProject;

  procedure ExpectError(const AJson: string);
  var
    LRaised: Boolean;
  begin
    LRaised := False;
    try
      LProject.LoadFromJSON(AJson);
    except
      on ECWSHelpProjectError do
        LRaised := True;
    end;
    Check(LRaised, 'ECWSHelpProjectError expected for ' + AJson);
    CheckEquals(0, LProject.TopicCount, 'cleared after error');
  end;

begin
  LProject := TCWSHelpProject.Create(ZipSource(['a.md', '# A']), True);
  try
    ExpectError('nonsense');
    ExpectError('{"topics": 5}');
    ExpectError('{"topics": [5]}');
    ExpectError('{"topics": [{"id": "a", "contexts": ["x"]}]}');
    ExpectError('{"topics": [{"contexts": [1]}]}');
  finally
    LProject.Free;
  end;
end;

procedure TestSampleProject;
var
  LProject: TCWSHelpProject;
  LPack: string;
begin
  LProject := TCWSHelpProject.CreateFromPath(SampleContentDir);
  try
    CheckEquals('help.json', LProject.ProjectFile, 'sample help.json');
    CheckEquals('install', LProject.FindByContext(200).Id, 'context 200');
    CheckEquals('fmx-second', LProject.FindByContext(401).Id, 'context 401');
    CheckEquals('Second topic', LProject.FindTopic('fmx-second').Title, 'title from H1');
    Check(LProject.GetDocument(LProject.FindTopic('example')) <> nil, 'example parses');
  finally
    LProject.Free;
  end;
  LPack := SamplePackFile;
  if not FileExists(LPack) then
    Exit; // built by build.bat
  LProject := TCWSHelpProject.CreateFromPath(LPack);
  try
    CheckEquals('help.json', LProject.ProjectFile, 'zip help.json');
    CheckEquals(6, LProject.TopicCount, 'zip topics');
    Check(LProject.Source.Exists('img/logo.png'), 'zip image (backslash entries)');
    CheckEquals('fmx-index', LProject.FindByKeyword('firemonkey')[0].Id, 'zip keyword');
  finally
    LProject.Free;
  end;
end;

function DesignFolder: string;
begin
  Result := SampleContentDir;
end;

function NoDesignFolder: string;
begin
  Result := '';
end;

procedure TestResolvePath;
var
  LFull: string;
begin
  LFull := TPath.Combine(SampleContentDir, 'index.md');
  CheckEquals('index.md', CWSHelpResolvePath('index.md', True), 'not registered');
  CWSHelpRegisterDesignFolder(NoDesignFolder);
  try
    CheckEquals('index.md', CWSHelpResolvePath('index.md', True), 'no project');
  finally
    CWSHelpUnregisterDesignFolder(NoDesignFolder);
  end;
  CWSHelpRegisterDesignFolder(DesignFolder);
  CWSHelpRegisterDesignFolder(NoDesignFolder);
  try
    CheckEquals(LFull, CWSHelpResolvePath('index.md', True), 'relative to the project');
    CheckEquals(LFull, CWSHelpResolvePath('img\..\index.md', True), 'with ..');
    CheckEquals(LFull, CWSHelpResolvePath(LFull, True), 'absolute');
    CheckEquals('', CWSHelpResolvePath('', True), 'empty');
    CheckEquals('index.md', CWSHelpResolvePath('index.md', False), 'run time');
  finally
    CWSHelpUnregisterDesignFolder(DesignFolder);
    CWSHelpUnregisterDesignFolder(NoDesignFolder);
  end;
  CheckEquals('index.md', CWSHelpResolvePath('index.md', True), 'unregistered');
end;

procedure TestLoadTextFile;
var
  LFile, LText: string;
  LLock: TFileStream;
begin
  LFile := TPath.Combine(TPath.GetTempPath, 'cwshelp-' + TPath.GetGUIDFileName + '.md');
  Check(not CWSHelpLoadTextFile(LFile, LText), 'missing');
  Check(LText.StartsWith('# Help file not found') and LText.Contains(LFile), 'missing: page');
  Check(not CWSHelpLoadTextFile(TPath.GetTempPath, LText), 'a folder');
  Check(LText.StartsWith('# '), 'a folder: page');
  try
    TFile.WriteAllBytes(LFile, TEncoding.UTF8.GetBytes('# Za'#$017C#$00F3#$0142#$0107));
    Check(CWSHelpLoadTextFile(LFile, LText), 'UTF-8');
    CheckEquals('# Za'#$017C#$00F3#$0142#$0107, LText, 'UTF-8 text');
    TFile.WriteAllText(LFile, 'x'#$00F3, TEncoding.UTF8);
    Check(CWSHelpLoadTextFile(LFile, LText), 'BOM');
    CheckEquals('x'#$00F3, LText, 'BOM is not text');
    TFile.WriteAllBytes(LFile, nil);
    Check(CWSHelpLoadTextFile(LFile, LText), 'empty');
    CheckEquals('', LText, 'empty text');
    // open for writing in another program that allows reading
    LLock := TFileStream.Create(LFile, fmOpenReadWrite or fmShareDenyNone);
    try
      Check(CWSHelpLoadTextFile(LFile, LText), 'open elsewhere');
    finally
      LLock.Free;
    end;
    LLock := TFileStream.Create(LFile, fmOpenReadWrite or fmShareExclusive);
    try
      Check(not CWSHelpLoadTextFile(LFile, LText), 'locked');
      Check(LText.StartsWith('# Help file cannot be loaded'), 'locked: page');
    finally
      LLock.Free;
    end;
  finally
    TFile.Delete(LFile);
  end;
end;

procedure TestZipInMemory;
var
  LZip: TZipFile;
  LFile: string;
  LProject: TCWSHelpProject;
  LFailed: Boolean;
begin
  LFile := TPath.Combine(TPath.GetTempPath, 'cwshelp-' + TPath.GetGUIDFileName + '.zip');
  LZip := TZipFile.Create;
  try
    LZip.Open(LFile, zmWrite);
    LZip.Add(TEncoding.UTF8.GetBytes('# One'), 'one.md');
    LZip.Close;
  finally
    LZip.Free;
  end;
  LProject := TCWSHelpProject.CreateFromPath(LFile, True);
  try
    TFile.WriteAllText(LFile, 'no zip'); // fails when the project keeps the file open
    CheckEquals('# One', LProject.TopicText(LProject.FindTopic('one')), 'text');
    CheckEquals(LFile, LProject.Source.DisplayName, 'name');
    LFailed := False;
    try
      TCWSHelpProject.CreateFromPath(LFile, True).Free;
    except
      on E: ECWSHelpContentError do
        LFailed := E.Message.Contains(LFile);
    end;
    Check(LFailed, 'an invalid archive is reported with its name');
  finally
    LProject.Free;
    TFile.Delete(LFile);
  end;
end;

procedure RegisterProjectTests(ARunner: TTestRunner);
begin
  ARunner.Add('Content.ResolvePath', TestResolvePath);
  ARunner.Add('Content.LoadTextFile', TestLoadTextFile);
  ARunner.Add('Content.ZipInMemory', TestZipInMemory);
  ARunner.Add('Content.NormalizePath', TestNormalizePath);
  ARunner.Add('Content.ZipSource', TestZipSource);
  ARunner.Add('Content.MissingFileRaises', TestMissingFileRaises);
  ARunner.Add('Content.InvalidZip', TestInvalidZip);
  ARunner.Add('Content.ResourceMissing', TestResourceMissing);
  ARunner.Add('Content.FolderSource', TestFolderSource);
  ARunner.Add('Project.Json', TestProjectJson);
  ARunner.Add('Project.Lookup', TestProjectLookup);
  ARunner.Add('Project.Navigation', TestProjectNavigation);
  ARunner.Add('Project.DocumentCache', TestProjectDocumentCache);
  ARunner.Add('Project.AutoBuild', TestProjectAutoBuild);
  ARunner.Add('Project.InvalidJson', TestProjectInvalidJson);
  ARunner.Add('Project.Samples', TestSampleProject);
end;

end.
