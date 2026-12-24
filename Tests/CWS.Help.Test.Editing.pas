unit CWS.Help.Test.Editing;

{ What a help editor needs: changing the table of contents, saving help.json,
  checking a project and packing a content folder. }

interface

uses
  CWS.Help.Test.Framework;

procedure RegisterEditingTests(ARunner: TTestRunner);

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Generics.Collections,
  CWS.Help.Core.Document, CWS.Help.Core.Content, CWS.Help.Core.Project,
  CWS.Help.Core.Check, CWS.Help.Core.Pack,
  CWS.Help.Test.Project;

const
  CPolish = 'Za'#$017C#$00F3#$0142#$0107' g'#$0119#$015B'l'#$0105' ja'#$017A#$0144;

function TempFolder: string;
var
  LGuid: TGUID;
begin
  CreateGUID(LGuid);
  Result := TPath.Combine(TPath.GetTempPath, 'cwshelp-' + Copy(GUIDToString(LGuid), 2, 8));
  TDirectory.CreateDirectory(Result);
end;

procedure WriteText(const AFolder, AName, AText: string);
var
  LFile: string;
begin
  LFile := TPath.Combine(AFolder, AName.Replace('/', PathDelim));
  TDirectory.CreateDirectory(ExtractFilePath(LFile));
  TFile.WriteAllBytes(LFile, TEncoding.UTF8.GetBytes(AText));
end;

function NewProject(const AFiles: array of string): TCWSHelpProject;
begin
  Result := TCWSHelpProject.Create(
    TCWSHelpContentSource(CreateMemoryZipSource(AFiles)), True);
  try
    Result.Load;
  except
    Result.Free;
    raise;
  end;
end;

/// <summary>Everything help.json stores, one line per topic.</summary>
function Describe(AProject: TCWSHelpProject): string;
var
  LIndex, LContext: Integer;
  LTopic: TCWSHelpTopic;
begin
  Result := AProject.Title + '|' + AProject.HomeId + #10;
  for LIndex := 0 to AProject.TopicCount - 1 do
  begin
    LTopic := AProject.Topics[LIndex];
    Result := Result + Format('%d|%s|%s|%s|', [LTopic.Level, LTopic.Id, LTopic.FileName,
      LTopic.Title]);
    for LContext in LTopic.HelpContexts do
      Result := Result + IntToStr(LContext) + ',';
    Result := Result + '|' + string.Join(',', LTopic.Keywords) + #10;
  end;
end;

function Ids(AProject: TCWSHelpProject): string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := 0 to AProject.TopicCount - 1 do
    Result := Result + StringOfChar('.', AProject.Topics[LIndex].Level) +
      AProject.Topics[LIndex].Id + ' ';
  Result := Result.Trim;
end;

procedure TestRoundTripSample;
var
  LProject, LCopy: TCWSHelpProject;
  LJson: string;
begin
  LProject := TCWSHelpProject.CreateFromPath(SampleContentDir);
  try
    LJson := LProject.SaveToJSON;
    LCopy := TCWSHelpProject.Create(TCWSHelpFolderSource.Create(SampleContentDir), True);
    try
      LCopy.LoadFromJSON(LJson);
      CheckEquals(Describe(LProject), Describe(LCopy), 'same structure');
      CheckEquals(LJson, LCopy.SaveToJSON, 'stable text');
    finally
      LCopy.Free;
    end;
    Check(LJson.Contains('"keywords": ["welcome", "navigation", "start"]'), 'one line array');
    Check(not LJson.Contains(#13), 'LF only');
  finally
    LProject.Free;
  end;
end;

procedure TestSaveFormat;
var
  LProject: TCWSHelpProject;
  LExpected: string;
begin
  LProject := NewProject(['help.json',
    '{"version": 1.50, "title": "' + CPolish + '", "home": "a",' +
    ' "theme": {"dark": true, "list": [1, "x"], "none": null, "empty": {}},' +
    ' "topics": [{"icon": "book \"1\"", "id": "a", "title": "A", "extra": [{"k": []}],' +
    '   "contexts": [1, 2], "keywords": ["' + CPolish + '"],' +
    '   "children": [{"id": "g", "title": "Group", "file": ""}]}]}',
    'a.md', '# A', 'g.md', '# must not be picked up']);
  try
    LExpected := Lines([
      '{',
      '  "title": "' + CPolish + '",',
      '  "home": "a",',
      '  "version": 1.50,',
      '  "theme": {',
      '    "dark": true,',
      '    "list": [1, "x"],',
      '    "none": null,',
      '    "empty": {}',
      '  },',
      '  "topics": [',
      '    {',
      '      "id": "a",',
      '      "file": "a.md",',
      '      "title": "A",',
      '      "contexts": [1, 2],',
      '      "keywords": ["' + CPolish + '"],',
      '      "icon": "book \"1\"",',
      '      "extra": [',
      '        {',
      '          "k": []',
      '        }',
      '      ],',
      '      "children": [',
      '        {',
      '          "id": "g",',
      '          "file": "",',
      '          "title": "Group"',
      '        }',
      '      ]',
      '    }',
      '  ]',
      '}']);
    CheckEquals(LExpected, LProject.SaveToJSON, 'text');
    LProject.LoadFromJSON(LExpected);
    CheckEquals(LExpected, LProject.SaveToJSON, 'reloaded');
    LProject.LoadFromJSON('{"topics": []}');
    CheckEquals(Lines(['{', '  "topics": []', '}']), LProject.SaveToJSON, 'extras forgotten');
  finally
    LProject.Free;
  end;
end;

procedure TestSaveToFile;
var
  LFolder, LFile: string;
  LProject: TCWSHelpProject;
  LBytes: TBytes;
  LRaised: Boolean;
begin
  LFolder := TempFolder;
  try
    LFile := TPath.Combine(LFolder, 'help.json');
    TFile.WriteAllText(LFile, 'old');
    LProject := NewProject(['a.md', '# ' + CPolish]);
    try
      LProject.SaveToFile(LFile);
      LBytes := TFile.ReadAllBytes(LFile);
      Check((Length(LBytes) > 3) and (LBytes[0] = Ord('{')), 'no BOM');
      CheckEquals(LProject.SaveToJSON, TEncoding.UTF8.GetString(LBytes), 'content');
      LProject.InsertTopic(nil, -1, '', '', '');
      LRaised := False;
      try
        LProject.SaveToFile(LFile);
      except
        on ECWSHelpProjectError do
          LRaised := True;
      end;
      Check(LRaised, 'unloadable topic raises');
      CheckEquals(Length(LBytes), Length(TFile.ReadAllBytes(LFile)), 'old file kept');
      LProject.DeleteTopic(LProject.Roots[LProject.RootCount - 1]);
      // the target is a folder: the replace step fails
      LRaised := False;
      try
        TDirectory.CreateDirectory(TPath.Combine(LFolder, 'dir'));
        LProject.SaveToFile(TPath.Combine(LFolder, 'dir'));
      except
        on ECWSHelpContentError do
          LRaised := True;
      end;
      Check(LRaised, 'failed replace raises');
      CheckEquals(1, Length(TDirectory.GetFiles(LFolder)), 'no temporary files');
    finally
      LProject.Free;
    end;
  finally
    TDirectory.Delete(LFolder, True);
  end;
end;

function EditProject: TCWSHelpProject;
begin
  Result := NewProject(['help.json',
    '{"topics": [{"id": "a", "children": [{"id": "a1"}, {"id": "a2",' +
    ' "children": [{"id": "a21"}]}]}, {"id": "b"}]}',
    'a.md', '# A', 'a1.md', '# A1', 'a2.md', '# A2', 'a21.md', '# A21', 'b.md', '# B',
    'c.md', '# C']);
end;

procedure TestInsertMoveDelete;
var
  LProject: TCWSHelpProject;
  LA, LA2, LNew: TCWSHelpTopic;
  LDocument: TCWSHelpDocument;
  LData: TObject;
  LRaised: Boolean;
  LGeneration: Integer;
begin
  LProject := EditProject;
  LData := TObject.Create;
  try
    LA := LProject.FindTopic('a');
    LA2 := LProject.FindTopic('a2');
    CheckEquals(0, LA.IndexInParent, 'root index');
    CheckEquals(1, LProject.FindTopic('b').IndexInParent, 'second root');
    CheckEquals(1, LA2.IndexInParent, 'child index');

    LA2.Data := LData;
    LDocument := LProject.GetDocument(LA2);
    LGeneration := LProject.Generation;
    LProject.MoveTopic(LA2, nil, 0);
    CheckEquals('a2 .a21 a .a1 b', Ids(LProject), 'to the root');
    Check((LProject.FindTopic('a2') = LA2) and (LA2.Parent = nil), 'same object');
    Check((LA2.Data = LData) and (LProject.GetDocument(LA2) = LDocument), 'data and cache kept');
    Check(LProject.Generation > LGeneration, 'reindexed');
    LProject.MoveTopic(LA2, nil, 1);
    CheckEquals('a .a1 a2 .a21 b', Ids(LProject), 'index after taking out');
    LProject.MoveTopic(LA2, nil, -1);
    CheckEquals('a .a1 b a2 .a21', Ids(LProject), 'to the end');
    LProject.MoveTopic(LA2, LA, 99);
    CheckEquals('a .a1 .a2 ..a21 b', Ids(LProject), 'back');

    LRaised := False;
    try
      LProject.MoveTopic(LA, LProject.FindTopic('a21'), 0);
    except
      on ECWSHelpProjectError do
        LRaised := True;
    end;
    Check(LRaised, 'into a descendant');
    LRaised := False;
    try
      LProject.MoveTopic(LA, LA, 0);
    except
      on ECWSHelpProjectError do
        LRaised := True;
    end;
    Check(LRaised, 'into itself');
    CheckEquals('a .a1 .a2 ..a21 b', Ids(LProject), 'unchanged');

    LNew := LProject.InsertTopic(LA, 1, 'c', 'c.md', 'C');
    CheckEquals('a .a1 .c .a2 ..a21 b', Ids(LProject), 'inserted');
    Check((LProject.FindTopic('c') = LNew) and (LNew.Parent = LA), 'found');
    LProject.InsertTopic(nil, 0, 'first', '', 'First');
    LProject.InsertTopic(nil, -1, 'last', '', 'Last');
    LProject.InsertTopic(LNew, 7, 'deep', '', 'Deep');
    CheckEquals('first a .a1 .c ..deep .a2 ..a21 b last', Ids(LProject), 'positions');

    LProject.GetDocument(LProject.FindTopic('a21'));
    LProject.DeleteTopic(LA2);
    CheckEquals('first a .a1 .c ..deep b last', Ids(LProject), 'deleted');
    Check((LProject.FindTopic('a2') = nil) and (LProject.FindTopic('a21') = nil), 'gone');
    Check(LProject.FindByFile('a21.md') = nil, 'file lookup rebuilt');
    Check(LProject.Source.Exists('a21.md'), 'files are not touched');
    // may reuse the memory of a deleted topic: the cache must not be stale
    LNew := LProject.InsertTopic(nil, -1, 'new', 'c.md', 'New');
    CheckEquals('C', LProject.GetDocument(LNew).Title, 'no stale document');
    LProject.DeleteTopic(LA);
    CheckEquals('first b last new', Ids(LProject), 'subtree deleted');
  finally
    LData.Free;
    LProject.Free;
  end;
end;

const
  CKindNames: array[TCWSHelpIssueKind] of string = ('MissingFile', 'DuplicateId',
    'DuplicateFile', 'DuplicateContext', 'MissingHome', 'BrokenTopicLink', 'BrokenAnchor',
    'MissingImage', 'UnusedFile');

function IssueText(const AIssues: TArray<TCWSHelpIssue>): string;
var
  LIssue: TCWSHelpIssue;
  LTopic: string;
begin
  Result := '';
  for LIssue in AIssues do
  begin
    if LIssue.Topic = nil then
      LTopic := '-'
    else
      LTopic := LIssue.Topic.Title;
    Check(LIssue.Message <> '', 'message');
    Check(LIssue.IsError = not (LIssue.Kind in
      [hikDuplicateFile, hikDuplicateContext, hikUnusedFile]), 'severity');
    Result := Result + CKindNames[LIssue.Kind] + ' ' + LTopic + ' ' + LIssue.Target + #10;
  end;
end;

procedure TestCheck;
var
  LProject: TCWSHelpProject;
begin
  LProject := NewProject(['help.json',
    '{"home": "nowhere", "topics": [' +
    ' {"id": "a", "title": "A", "contexts": [1, 1]},' +
    ' {"id": "A", "file": "b.md", "title": "Dup", "contexts": [1]},' +
    ' {"id": "c", "file": "B.md", "title": "Same"},' +
    ' {"id": "gone", "file": "gone.md", "title": "Gone"},' +
    ' {"id": "empty", "file": "", "title": "Empty"},' +
    ' {"id": "group", "title": "Group", "file": "",' +
    '   "children": [{"id": "sub", "file": "dir/sub.md", "title": "Sub"}]}]}',
    'a.md', Lines(['# Top', '## Second part {#part}',
      '[ok](#top) [ok](#PART) [ok](##part) [bad](#nope) [bad](#nope) [ok](#)',
      '[ok](topic:sub#sub-title) [ok](topic:#part) [ok](topic:group#sub-title)',
      '[ok](topic:dir/sub.md) [bad](topic:sub#nope) [bad](topic:missing) [bad](topic:empty)',
      '[ok](dir/sub.md) [ok](dir/sub.md?x#sub-title) [bad](dir/sub.md#nope)',
      '[bad](other.md) [ok](notes.txt) [ok](http://x.org/y.md#z) [ok](mailto:a@b.c)',
      '[ok](app:open?file=x.md) [ok](gone.md#any)',
      '![ok](img/p.png) ![ok](IMG/P.PNG) ![bad](img/no.png) ![ok](http://x.org/a.png)']),
    'b.md', '# B',
    'dir/sub.md', '# Sub title'#10'[ok](../a.md#part) ![ok](../img/p.png) [bad](a.md)',
    'img/p.png', 'PNG',
    'unused.md', '# Unused',
    '.git/x.md', 'x',
    '__history/a.md', 'x']);
  try
    CheckEquals(Lines([
      'BrokenAnchor A #nope',
      'BrokenAnchor A topic:sub#nope',
      'BrokenTopicLink A topic:missing',
      'BrokenTopicLink A topic:empty',
      'BrokenAnchor A dir/sub.md#nope',
      'BrokenTopicLink A other.md',
      'MissingImage A img/no.png',
      'DuplicateId Dup A',
      'DuplicateContext Dup 1',
      'DuplicateFile Same B.md',
      'MissingFile Gone gone.md',
      'BrokenTopicLink Sub a.md',
      'MissingHome - nowhere',
      'UnusedFile - unused.md']), IssueText(TCWSHelpProjectChecker.Check(LProject)), 'issues');
  finally
    LProject.Free;
  end;
end;

procedure TestCheckReadsCurrentFiles;
var
  LFolder: string;
  LProject: TCWSHelpProject;
begin
  LFolder := TempFolder;
  try
    WriteText(LFolder, 'index.md', '# Home'#10'![pic](img/a.png)');
    WriteText(LFolder, 'img/a.png', 'PNG');
    LProject := TCWSHelpProject.CreateFromPath(LFolder);
    try
      CheckEquals('', IssueText(TCWSHelpProjectChecker.Check(LProject)), 'clean');
      LProject.GetDocument(LProject.Home);
      WriteText(LFolder, 'index.md', '# Home'#10'[x](#nope) ![pic](img/a.png)');
      TFile.Delete(TPath.Combine(LFolder, 'img' + PathDelim + 'a.png'));
      WriteText(LFolder, 'new.md', '# New');
      CheckEquals(Lines(['BrokenAnchor Home #nope', 'MissingImage Home img/a.png',
        'UnusedFile - new.md']), IssueText(TCWSHelpProjectChecker.Check(LProject)), 'changed');
    finally
      LProject.Free;
    end;
  finally
    TDirectory.Delete(LFolder, True);
  end;
end;

procedure TestCheckSample;
var
  LProject: TCWSHelpProject;
begin
  LProject := TCWSHelpProject.CreateFromPath(SampleContentDir);
  try
    // vcl-code.md is no topic on purpose: a demo loads the file directly
    CheckEquals(Lines(['UnusedFile - vcl-code.md']),
      IssueText(TCWSHelpProjectChecker.Check(LProject)), 'sample');
  finally
    LProject.Free;
  end;
end;

procedure TestPack;
var
  LFolder, LZip: string;
  LSource: TCWSHelpContentSource;
  LRaised: Boolean;
  LPass: Integer;
begin
  LFolder := TempFolder;
  try
    WriteText(LFolder, 'help.json', '{"topics": [{"id": "a", "file": "dir/' + CPolish + '.md"}]}');
    WriteText(LFolder, 'dir/' + CPolish + '.md', '# ' + CPolish);
    WriteText(LFolder, 'dir/deeper/i.png', 'PNG');
    WriteText(LFolder, '.hidden', 'x');
    WriteText(LFolder, '.git/config', 'x');
    WriteText(LFolder, '__history/a.md', 'x');
    WriteText(LFolder, 'dir/__recovery/a.md', 'x');
    WriteText(LFolder, 'a.md.bak', 'x');
    WriteText(LFolder, 'a.TMP', 'x');
    LZip := TPath.Combine(LFolder, 'pack.zip');
    for LPass := 1 to 2 do // the second pass replaces the archive inside the folder
    begin
      TCWSHelpPacker.PackFolder(LFolder, LZip);
      LSource := TCWSHelpZipSource.Create(LZip);
      try
        CheckEquals('dir/deeper/i.png,dir/' + CPolish + '.md,help.json',
          string.Join(',', LSource.ListFiles), 'entries');
      finally
        LSource.Free;
      end;
    end;
    CheckEquals(0, Length(TDirectory.GetFiles(LFolder, '*.tmp')) - 1, 'no temporary files');
    with TCWSHelpProject.CreateFromPath(LZip) do
    try
      CheckEquals(CPolish, Topics[0].Title, 'project from the archive');
    finally
      Free;
    end;
    LRaised := False;
    try
      TCWSHelpPacker.PackFolder(TPath.Combine(LFolder, 'nope'), LZip);
    except
      on ECWSHelpContentError do
        LRaised := True;
    end;
    Check(LRaised and TFile.Exists(LZip), 'missing folder raises, archive kept');
  finally
    TDirectory.Delete(LFolder, True);
  end;
end;

procedure RegisterEditingTests(ARunner: TTestRunner);
begin
  ARunner.Add('Editing.RoundTripSample', TestRoundTripSample);
  ARunner.Add('Editing.SaveFormat', TestSaveFormat);
  ARunner.Add('Editing.SaveToFile', TestSaveToFile);
  ARunner.Add('Editing.InsertMoveDelete', TestInsertMoveDelete);
  ARunner.Add('Editing.Check', TestCheck);
  ARunner.Add('Editing.CheckReadsCurrentFiles', TestCheckReadsCurrentFiles);
  ARunner.Add('Editing.CheckSample', TestCheckSample);
  ARunner.Add('Editing.Pack', TestPack);
end;

end.
