program CWSHelpEditorTests;

{ Console test of the help editor without its UI: texts and encodings, Markdown
  commands, the project model. Usage: CWSHelpEditorTests <folder of the sample
  content> . It works on copies in the temporary folder and never writes to the
  samples. Exit code = number of failed checks. }

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  CWS.Help.Core.Document in '..\..\Source\Core\CWS.Help.Core.Document.pas',
  CWS.Help.Core.Content in '..\..\Source\Core\CWS.Help.Core.Content.pas',
  CWS.Help.Core.Project in '..\..\Source\Core\CWS.Help.Core.Project.pas',
  CWS.Help.Core.Check in '..\..\Source\Core\CWS.Help.Core.Check.pas',
  CWS.HelpEditor.Buffer in 'CWS.HelpEditor.Buffer.pas',
  CWS.HelpEditor.Markdown in 'CWS.HelpEditor.Markdown.pas',
  CWS.HelpEditor.Model in 'CWS.HelpEditor.Model.pas';

var
  GChecks, GFailed: Integer;
  GSamples, GRoot: string;

procedure Check(ACondition: Boolean; const AName: string);
begin
  Inc(GChecks);
  if ACondition then
    Exit;
  Inc(GFailed);
  Writeln('FAILED: ', AName);
end;

procedure CheckText(const AActual, AExpected, AName: string);
begin
  Check(AActual = AExpected, AName + ': "' + AActual.Replace(#10, '\n').Replace(#13, '\r') +
    '" instead of "' + AExpected.Replace(#10, '\n').Replace(#13, '\r') + '"');
end;

function NewFolder(const AName: string): string;
begin
  Result := TPath.Combine(GRoot, AName);
  TDirectory.CreateDirectory(Result);
end;

function CopySamples(const AName: string): string;
begin
  Result := TPath.Combine(GRoot, AName);
  TDirectory.Copy(GSamples, Result);
end;

function FileText(const AFolder, AName: string): string;
begin
  Result := TFile.ReadAllText(TPath.Combine(AFolder, AName), TEncoding.UTF8);
end;

procedure WriteText(const AFolder, AName, AText: string);
begin
  TFile.WriteAllBytes(TPath.Combine(AFolder, AName), TEncoding.UTF8.GetBytes(AText));
end;

function Exists(const AFolder, AName: string): Boolean;
begin
  Result := FileExists(TPath.Combine(AFolder, AName));
end;

{ Texts }

procedure CheckRoundTrip(const ABytes: TBytes; AEncoding: TCWSHelpTextEncoding;
  const AName: string);
var
  LFormat: TCWSHelpTextFormat;
  LText: string;
begin
  LText := CWSHelpDecodeText(ABytes, LFormat);
  Check(LFormat.Encoding = AEncoding, AName + ' encoding');
  Check(Pos(#13, LText) = 0, AName + ' has LF only');
  Check(CWSHelpSameBytes(CWSHelpEncodeText(LText, LText, LFormat), ABytes), AName + ' bytes');
end;

procedure TestBuffers;
const
  Polish = 'Za'#$017C#$00F3#$0142#$0107;
var
  LFormat: TCWSHelpTextFormat;
  LText, LFolder, LFile: string;
  LBuffer: TCWSHelpTextBuffer;
begin
  CheckRoundTrip(nil, hteUtf8, 'empty');
  CheckRoundTrip(TEncoding.UTF8.GetBytes(Polish + #13#10'b'#13#10), hteUtf8, 'crlf');
  CheckRoundTrip(TEncoding.UTF8.GetBytes(#10'a'#10#13#13#10'b'#13'c'), hteUtf8, 'mixed');
  CheckRoundTrip(TEncoding.UTF8.GetPreamble + TEncoding.UTF8.GetBytes(Polish), hteUtf8Bom,
    'bom');
  CheckRoundTrip(TEncoding.Unicode.GetPreamble + TEncoding.Unicode.GetBytes(Polish),
    hteUtf16LE, 'utf-16');
  CheckRoundTrip(TEncoding.BigEndianUnicode.GetPreamble +
    TEncoding.BigEndianUnicode.GetBytes(Polish + #10), hteUtf16BE, 'utf-16 be');
  CheckRoundTrip([$41, $E9, $0D, $0A], hteAnsi, 'ansi');

  // the lines that stay keep their line ends, new ones get the usual end
  LText := CWSHelpDecodeText(TEncoding.UTF8.GetBytes('a'#10'b'#13#10'c'#13#10'd'#10'e'),
    LFormat);
  CheckText(TEncoding.UTF8.GetString(CWSHelpEncodeText('a'#10'x'#10'y'#10'c'#10'd'#10'e',
    LText, LFormat)), 'a'#10'x'#13#10'y'#13#10'c'#13#10'd'#10'e', 'mixed ends after an edit');

  // text that ANSI cannot hold
  LText := CWSHelpDecodeText([$41, $E9], LFormat);
  CheckText(TEncoding.UTF8.GetString(CWSHelpEncodeText(LText + #$4E2D, LText, LFormat)),
    LText + #$4E2D, 'ansi becomes utf-8');
  Check(LFormat.Encoding = hteUtf8, 'ansi becomes utf-8 (format)');

  LFolder := NewFolder('buffers');
  LFile := TPath.Combine(LFolder, 'a.md');
  WriteText(LFolder, 'a.md', 'one'#10'two'#10);
  LBuffer := TCWSHelpTextBuffer.Create('a.md');
  try
    LBuffer.Load(LFile);
    Check(not LBuffer.NeedsSave and not LBuffer.ReadOnly, 'loaded buffer is clean');
    LBuffer.Text := 'one'#13#10'two'#13#10;
    Check(not LBuffer.NeedsSave, 'other line ends are no change');
    LBuffer.Text := 'one'#10'three'#10;
    Check(LBuffer.NeedsSave and not LBuffer.ChangedOnDisk(LFile), 'changed buffer');
    LBuffer.Save(LFile);
    CheckText(FileText(LFolder, 'a.md'), 'one'#10'three'#10, 'LF file');
    Check(Length(TDirectory.GetFiles(LFolder)) = 1, 'no temporary file is left');
    WriteText(LFolder, 'a.md', 'one'#10'THREE'#10);
    Check(LBuffer.ChangedOnDisk(LFile), 'same size, other text');
    TFile.WriteAllBytes(LFile, [$41, 0, $42]);
    LBuffer.Load(LFile);
    Check(LBuffer.ReadOnly, 'binary file is read-only');
  finally
    LBuffer.Free;
  end;
  try
    CWSHelpWriteFile(LFile, [1], False);
    Check(False, 'existing file must not be replaced');
  except
    on ECWSHelpEditorError do
      Check(TFile.GetSize(LFile) = 3, 'existing file is untouched');
  end;
end;

{ Markdown commands. "|" marks the selection in texts. }

procedure Parse(const AMarked: string; out AText: string; out AStart, ALength: Integer);
begin
  AStart := AMarked.IndexOf('|');
  AText := AMarked.Remove(AStart, 1);
  ALength := 0;
  if AText.IndexOf('|') >= 0 then
  begin
    ALength := AText.IndexOf('|') - AStart;
    AText := AText.Remove(AStart + ALength, 1);
  end;
end;

type
  TCommand = reference to function(const AText: string; AStart, ALength: Integer):
    TCWSHelpTextEdit;

procedure CheckCommand(const ABefore, AAfter: string; const ACommand: TCommand);
var
  LText, LResult: string;
  LStart, LLength: Integer;
  LEdit: TCWSHelpTextEdit;
begin
  Parse(ABefore, LText, LStart, LLength);
  LEdit := ACommand(LText, LStart, LLength);
  LResult := TCWSHelpMarkdown.Apply(LText, LEdit);
  if LEdit.SelLength > 0 then
    LResult := LResult.Insert(LEdit.SelStart + LEdit.SelLength, '|');
  CheckText(LResult.Insert(LEdit.SelStart, '|'), AAfter, 'command on "' + ABefore + '"');
end;

procedure TestMarkdown;
var
  LBold, LItalic, LCode, LHeading, LBullets, LNumbers, LIndent, LUnindent, LLink: TCommand;
  LEdit: TCWSHelpTextEdit;
begin
  LBold := function(const AText: string; AStart, ALength: Integer): TCWSHelpTextEdit
    begin
      Result := TCWSHelpMarkdown.ToggleMark(AText, AStart, ALength, '**');
    end;
  LItalic := function(const AText: string; AStart, ALength: Integer): TCWSHelpTextEdit
    begin
      Result := TCWSHelpMarkdown.ToggleMark(AText, AStart, ALength, '*');
    end;
  LCode := function(const AText: string; AStart, ALength: Integer): TCWSHelpTextEdit
    begin
      Result := TCWSHelpMarkdown.ToggleCode(AText, AStart, ALength);
    end;
  LHeading := function(const AText: string; AStart, ALength: Integer): TCWSHelpTextEdit
    begin
      Result := TCWSHelpMarkdown.ToggleHeading(AText, AStart, ALength, 2);
    end;
  LBullets := function(const AText: string; AStart, ALength: Integer): TCWSHelpTextEdit
    begin
      Result := TCWSHelpMarkdown.ToggleList(AText, AStart, ALength, hlkBullets);
    end;
  LNumbers := function(const AText: string; AStart, ALength: Integer): TCWSHelpTextEdit
    begin
      Result := TCWSHelpMarkdown.ToggleList(AText, AStart, ALength, hlkNumbers);
    end;
  LIndent := function(const AText: string; AStart, ALength: Integer): TCWSHelpTextEdit
    begin
      Result := TCWSHelpMarkdown.Indent(AText, AStart, ALength);
    end;
  LUnindent := function(const AText: string; AStart, ALength: Integer): TCWSHelpTextEdit
    begin
      Result := TCWSHelpMarkdown.Unindent(AText, AStart, ALength);
    end;
  LLink := function(const AText: string; AStart, ALength: Integer): TCWSHelpTextEdit
    begin
      Result := TCWSHelpMarkdown.InsertLink(AText, AStart, ALength, 'T [1]', 'topic:a');
    end;
  CheckCommand('a |bc| d', 'a **|bc|** d', LBold);
  CheckCommand('a **|bc|** d', 'a |bc| d', LBold);
  CheckCommand('a |**bc**| d', 'a |bc| d', LBold);
  CheckCommand('a | bc | d', 'a  **|bc|**  d', LBold);
  CheckCommand('ab b|c d', 'ab **|bc|** d', LBold);
  CheckCommand('a | d', 'a **|** d', LBold);
  CheckCommand('a **|** d', 'a | d', LBold);
  CheckCommand('|', '**|**', LBold);
  CheckCommand('**|bc|**', '***|bc|***', LItalic);
  CheckCommand('***|bc|***', '**|bc|**', LItalic);
  CheckCommand('***|bc|***', '*|bc|*', LBold);
  CheckCommand('|x|', '`|x|`', LCode);
  CheckCommand('|x'#10'y|', '|```'#10'x'#10'y'#10'```|', LCode);
  CheckCommand('|```'#10'x'#10'y'#10'```|', '|x'#10'y|', LCode);
  CheckCommand('a'#10'b|c'#10'd', 'a'#10'## bc|'#10'd', LHeading);
  CheckCommand('## b|c', 'bc|', LHeading);
  CheckCommand('# b|c', '## bc|', LHeading);
  CheckCommand('|', '## |', LHeading);
  CheckCommand('#tag|', '## #tag|', LHeading);
  CheckCommand('|a'#10#10'b'#10'|c', '|- a'#10#10'- b|'#10'c', LBullets);
  CheckCommand('|- a'#10'- b|', '|a'#10'b|', LBullets);
  CheckCommand('|- a'#10'  - b|', '|1. a'#10'  2. b|', LNumbers);
  CheckCommand('|', '- |', LBullets);
  CheckCommand('a|b', 'a  |b', LIndent);
  CheckCommand('|a'#10'b|', '|  a'#10'  b|', LIndent);
  CheckCommand('  a|b', 'a|b', LUnindent);
  CheckCommand('|   a'#10'b|', '| a'#10'b|', LUnindent);
  CheckCommand('a | b', 'a [|T \[1\]|](topic:a) b', LLink);
  CheckCommand('a |x| b', 'a [|x|](topic:a) b', LLink);
  CheckText(TCWSHelpMarkdown.EscapeTarget('img/a b.png'), '<img/a b.png>', 'target');
  LEdit := TCWSHelpMarkdown.InsertTable('abc'#10'def', 1, 0, 2, 1);
  CheckText(TCWSHelpMarkdown.Apply('abc'#10'def', LEdit), 'abc'#10#10'| Column 1 | Column 2 |' +
    #10'|----------|----------|'#10'|          |          |'#10#10'def', 'table');
  LEdit := TCWSHelpMarkdown.InsertTable('', 0, 0, 1, 1);
  CheckText(TCWSHelpMarkdown.Apply('', LEdit),
    '| Column 1 |'#10'|----------|'#10'|          |'#10, 'table in an empty text');
end;

{ Model }

function Overwrite(const AFileName: string): TCWSHelpConflictAnswer;
begin
  Result := hcaOverwrite;
end;

procedure TestOpenEditSave;
var
  LModel: TCWSHelpEditorModel;
  LFolder, LJson, LInstall: string;
  LAsked: Integer;
  LAnswer: TCWSHelpConflictAnswer;
  LAsk: TCWSHelpConflictFunc;
begin
  LFolder := CopySamples('edit');
  LJson := FileText(LFolder, 'help.json');
  LInstall := FileText(LFolder, 'install.md');
  LModel := TCWSHelpEditorModel.Create;
  try
    LModel.Open(TPath.Combine(LFolder, 'help.json'));
    Check(LModel.Folder = LFolder, 'open by project file');
    Check(not LModel.Modified, 'opened project is clean');
    LModel.Buffer(LModel.Project.FindTopic('install'));
    LModel.Buffer(LModel.Project.FindTopic('index'));
    Check(not LModel.Modified, 'loading texts changes nothing');
    Check(LModel.Buffer(LModel.Project.FindTopic('fmx')) = nil, 'group has no text');
    LModel.Save;
    CheckText(FileText(LFolder, 'help.json'), LJson, 'save without changes');

    // texts of two topics are kept while switching
    LModel.Buffer(LModel.Project.FindTopic('install')).Text :=
      CWSHelpNormalizeText(LInstall) + 'New line'#10;
    LModel.Buffer(LModel.Project.FindTopic('index')).Text := '# Index'#10;
    Check(LModel.TopicModified(LModel.Project.FindTopic('install')), 'topic is marked');
    Check(not LModel.TopicModified(LModel.Project.FindTopic('example')), 'other is not');
    CheckText(FileText(LFolder, 'install.md'), LInstall, 'nothing written before Save');
    Check(LModel.Save and not LModel.Modified, 'saved');
    Check(FileText(LFolder, 'install.md').StartsWith(LInstall), 'line ends of the file');
    CheckText(FileText(LFolder, 'help.json'), LJson, 'project file is not rewritten');

    // another program changes a file
    LAsked := 0;
    LAnswer := hcaCancel;
    LAsk := function(const AFileName: string): TCWSHelpConflictAnswer
      begin
        Inc(LAsked);
        Result := LAnswer;
      end;
    LModel.Buffer(LModel.Project.FindTopic('index')).Text := 'mine'#10;
    LModel.Buffer(LModel.Project.FindTopic('example')).Text := 'example'#10;
    WriteText(LFolder, 'index.md', 'theirs');
    Check(not LModel.Save(LAsk) and (LAsked = 1), 'conflict is asked');
    CheckText(FileText(LFolder, 'index.md'), 'theirs', 'cancel keeps the file');
    Check(FileText(LFolder, 'example.md') <> 'example'#13#10, 'cancel writes nothing');
    LAnswer := hcaSkip;
    Check(LModel.Save(LAsk) and LModel.Modified, 'skipped file stays unsaved');
    CheckText(FileText(LFolder, 'index.md'), 'theirs', 'skip keeps the file');
    LAnswer := hcaOverwrite;
    Check(LModel.Save(LAsk) and not LModel.Modified, 'overwritten');
    Check(FileText(LFolder, 'index.md').StartsWith('mine'), 'my text');
    WriteText(LFolder, 'index.md', 'newer');
    CheckText(LModel.Buffer(LModel.Project.FindTopic('index')).Text, 'newer',
      'clean text is read again');
    WriteText(LFolder, 'help.json', LJson + ' ');
    LModel.SetTitle('New title');
    LAsked := 0;
    LAnswer := hcaCancel;
    Check(not LModel.Save(LAsk) and (LAsked = 1), 'conflict of the project file');
    CheckText(FileText(LFolder, 'help.json'), LJson + ' ', 'project file is kept');
    LModel.Save(Overwrite);

    LModel.Open(LFolder);
    CheckText(LModel.Project.Title, 'New title', 'title after reopening');
    CheckText(LModel.Buffer(LModel.Project.FindTopic('example')).Text, 'example'#10, 'reopen');
  finally
    LModel.Free;
  end;
end;

procedure TestTree;
var
  LModel: TCWSHelpEditorModel;
  LFolder: string;
  LIndex, LTopic, LChild, LGroup: TCWSHelpTopic;
begin
  LFolder := CopySamples('tree');
  LModel := TCWSHelpEditorModel.Create;
  try
    LModel.Open(LFolder);
    LIndex := LModel.Project.FindTopic('index');
    CheckText(CWSHelpSlug('Zapis plik'#$00F3'w: '#$0141#$00F3'd'#$017A'!'), 'zapis-plikow-lodz',
      'slug');
    CheckText(CWSHelpSlug('...'), 'topic', 'slug of nothing');
    CheckText(CWSHelpSlug('Con'), 'topic-con', 'reserved name');
    CheckText(LModel.UniqueId('Install'), 'install-2', 'id in use');
    CheckText(LModel.UniqueId('VCL code'), 'vcl-code-2', 'unlisted file on disk');

    LTopic := LModel.AddTopic(LIndex, 0, 'First steps');
    CheckText(LTopic.FileName, 'first-steps.md', 'file of a new topic');
    LChild := LModel.AddTopic(LTopic, -1, 'First steps');
    CheckText(LChild.Id, 'first-steps-2', 'second id');
    Check(not Exists(LFolder, 'first-steps.md'), 'not created before Save');
    LGroup := LModel.AddTopic(nil, -1, 'Install', True);
    Check((LGroup.Id = 'install-2') and not LGroup.HasContent, 'group');
    LModel.RemoveTopic(LChild);
    LModel.Save;
    Check(Exists(LFolder, 'first-steps.md') and not Exists(LFolder, 'first-steps-2.md'),
      'only listed topics are created');
    CheckText(FileText(LFolder, 'first-steps.md'), '# First steps'#13#10#13#10, 'new text');

    LModel.Drop(LTopic, LGroup, hdmInto);
    Check(LTopic.Parent = LGroup, 'drop into');
    LModel.Drop(LTopic, LIndex, hdmBefore);
    Check((LTopic.Parent = nil) and (LTopic.IndexInParent = 0), 'drop before');
    LModel.Drop(LTopic, LGroup, hdmAfter);
    Check(LTopic.IndexInParent = LModel.Project.RootCount - 1, 'drop after');
    LModel.Move(LTopic, -1);
    Check(LGroup.IndexInParent = LTopic.IndexInParent + 1, 'move up');
    LModel.Drop(LTopic, LGroup, hdmBefore);
    Check(LGroup.IndexInParent = LTopic.IndexInParent + 1, 'drop where it is');
    Check(LModel.CanIndent(LTopic) and not LModel.CanOutdent(LTopic), 'indent possible');
    LModel.Indent(LTopic);
    Check(LTopic.Parent <> nil, 'indent');
    LModel.Outdent(LTopic);
    Check((LTopic.Parent = nil) and (LGroup.IndexInParent = LTopic.IndexInParent + 1),
      'outdent');
    Check(not LModel.CanDrop(LIndex, LIndex[0]), 'no drop into itself');

    // removing keeps the file, also with unsaved changes, which are still saved
    LModel.Buffer(LModel.Project.FindTopic('install')).Text := 'changed'#10;
    LModel.RemoveTopic(LModel.Project.FindTopic('install'));
    LModel.Save;
    Check(FileText(LFolder, 'install.md').StartsWith('changed'), 'removed topic is saved');
    LModel.RemoveTopic(LIndex);
    Check((LModel.Project.HomeId = '') and (LModel.Project.Home <> nil), 'home was removed');
    LModel.Save;
    Check(Exists(LFolder, 'index.md'), 'file of a removed topic stays');
    LModel.Open(LFolder);
    LGroup := LModel.Project.FindTopic('install-2');
    Check((LGroup <> nil) and not LGroup.HasContent, 'group after reopening');
  finally
    LModel.Free;
  end;
end;

procedure TestProperties;
var
  LModel: TCWSHelpEditorModel;
  LFolder, LMessage, LInstall: string;
  LTopic: TCWSHelpTopic;
  LData, LChanged: TCWSHelpTopicData;
  LField: TCWSHelpTopicField;

  procedure CheckInvalid(const AData: TCWSHelpTopicData; AField: TCWSHelpTopicField;
    const AName: string);
  begin
    Check(not LModel.Validate(LTopic, AData, LField, LMessage) and (LField = AField) and
      (LMessage <> ''), 'invalid ' + AName);
  end;

begin
  LFolder := CopySamples('properties');
  LInstall := FileText(LFolder, 'install.md');
  LModel := TCWSHelpEditorModel.Create;
  try
    LModel.Open(LFolder);
    LTopic := LModel.Project.FindTopic('install');
    LData := LModel.ReadTopic(LTopic);
    CheckText(LData.Contexts, '200, 201', 'contexts');
    Check(LModel.Validate(LTopic, LData, LField, LMessage), 'own data is valid');
    LModel.Apply(LTopic, LData);
    Check(not LModel.Modified, 'applying the same data');
    LChanged := LData;
    LChanged.Title := ' ';
    CheckInvalid(LChanged, htfTitle, 'title');
    LChanged := LData;
    LChanged.Id := 'INDEX';
    CheckInvalid(LChanged, htfId, 'id in use');
    LChanged.Id := 'a b';
    CheckInvalid(LChanged, htfId, 'id with a space');
    LChanged := LData;
    LChanged.Contexts := '1, x2';
    CheckInvalid(LChanged, htfContexts, 'context');
    LChanged.Contexts := '99999999999';
    CheckInvalid(LChanged, htfContexts, 'big context');
    LChanged := LData;
    for LMessage in TArray<string>.Create('..\x.md', 'C:\x.md', '/x.md', 'a/../../x.md', 'x.txt',
      'index.md', 'a//b.md', 'nul.md') do
    begin
      LChanged.FileName := LMessage;
      CheckInvalid(LChanged, htfFile, 'file ' + LChanged.FileName);
    end;
    try
      LModel.PhysicalName('C:/x.md');
      Check(False, 'path outside of the folder');
    except
      on ECWSHelpEditorError do
        Check(True, '');
    end;

    // the file moves with Save, not before
    LChanged := LData;
    LChanged.FileName := 'guide\setup.md';
    LChanged.Id := 'setup';
    LChanged.Contexts := '5 6;7';
    LChanged.Keywords := 'one'#13#10#13#10' two ';
    LChanged.IsHome := True;
    Check(LModel.FileChange(LTopic, LChanged.FileName) = hfcMoveOnDisk, 'move on disk');
    LModel.Apply(LTopic, LChanged);
    Check(LModel.IsHome(LTopic) and (Length(LTopic.HelpContexts) = 3) and
      (LTopic.FileName = 'guide/setup.md') and (string.Join('|', LTopic.Keywords) = 'one|two'),
      'applied');
    Check(Exists(LFolder, 'install.md') and not Exists(LFolder, 'guide\setup.md'),
      'nothing moved before Save');
    Check(LModel.FileChange(LTopic, 'install.md') = hfcMove, 'way back');
    LModel.Save;
    Check(not Exists(LFolder, 'install.md') and not LModel.Modified, 'moved');
    CheckText(FileText(LFolder, 'guide\setup.md'), LInstall, 'text of the moved file');

    // a changed id of the home topic keeps it home
    LData := LModel.ReadTopic(LTopic);
    LData.Id := 'setup-guide';
    LModel.Apply(LTopic, LData);
    CheckText(LModel.Project.HomeId, 'setup-guide', 'home id follows');

    // an old file that was changed meanwhile is not deleted
    LData.FileName := 'setup.md';
    LModel.Apply(LTopic, LData);
    WriteText(LFolder, 'guide\setup.md', 'theirs');
    LModel.Save;
    Check(Exists(LFolder, 'setup.md') and Exists(LFolder, 'guide\setup.md'),
      'changed old file stays');

    // an existing file is used, not overwritten
    LData.FileName := 'vcl-code.md';
    Check(LModel.FileChange(LTopic, LData.FileName) = hfcExisting, 'existing file');
    LMessage := FileText(LFolder, 'vcl-code.md');
    LModel.Apply(LTopic, LData);
    LModel.Save;
    CheckText(FileText(LFolder, 'vcl-code.md'), LMessage, 'existing file is unchanged');
    Check(Exists(LFolder, 'setup.md'), 'its old file stays');

    // group and back
    LData.FileName := '';
    LModel.Apply(LTopic, LData);
    Check(LModel.Buffer(LTopic) = nil, 'group');
    LData.FileName := 'fresh.md';
    Check(LModel.FileChange(LTopic, LData.FileName) = hfcNew, 'new file');
    LModel.Apply(LTopic, LData);
    CheckText(LModel.Buffer(LTopic).Text, '# Installation guide'#10#10, 'new text');
  finally
    LModel.Free;
  end;
end;

procedure TestProjects;
var
  LModel: TCWSHelpEditorModel;
  LFolder, LText: string;
  LName: string;
  LTarget: TCWSHelpLinkTarget;
  LLinked: TCWSHelpTopic;
  LAnchor, LZip: string;
  LList: TStringList;
begin
  LModel := TCWSHelpEditorModel.Create;
  try
    LFolder := TPath.Combine(GRoot, 'new\My help');
    LModel.NewProject(LFolder, 'My help');
    Check(Exists(LFolder, 'help.json') and not LModel.Modified, 'new project');
    CheckText(FileText(LFolder, 'index.md'), '# My help'#13#10#13#10, 'new index');
    Check(LModel.IsHome(LModel.Project.FindTopic('index')), 'index is home');
    Check(Length(LModel.Check) = 0, 'no issues');
    try
      LModel.NewProject(LFolder, 'Again');
      Check(False, 'existing project');
    except
      on ECWSHelpEditorError do
        CheckText(LModel.Project.Title, 'My help', 'still open');
    end;

    // existing texts are taken over
    LFolder := NewFolder('new texts');
    WriteText(LFolder, 'index.md', 'mine');
    WriteText(LFolder, 'other.md', '# Other');
    LModel.NewProject(LFolder, '');
    CheckText(FileText(LFolder, 'index.md'), 'mine', 'index.md is kept');
    Check(LModel.Project.TopicCount = 2, 'other files are listed');

    // a folder without a project file
    LFolder := NewFolder('auto');
    WriteText(LFolder, 'readme.md', '# Read me');
    LModel.Open(LFolder);
    Check((LModel.ProjectFile = '') and not LModel.Modified, 'auto-built project');
    LModel.Save;
    Check(Exists(LFolder, 'help.json'), 'help.json is created by Save');

    // toc.json stays toc.json
    LFolder := CopySamples('toc');
    TFile.Move(TPath.Combine(LFolder, 'help.json'), TPath.Combine(LFolder, 'toc.json'));
    LModel.Open(LFolder);
    LModel.SetTitle('Toc');
    LModel.Save;
    Check(FileText(LFolder, 'toc.json').Contains('"Toc"') and not Exists(LFolder, 'help.json'),
      'toc.json');

    LName := TPath.Combine(LFolder, 'x.zip');
    TFile.WriteAllBytes(LName, [1]);
    try
      LModel.Open(LName);
      Check(False, 'zip');
    except
      on E: ECWSHelpEditorError do
        Check(E.Message.Contains('zip') and LModel.IsOpen, 'zip is refused');
    end;
    TFile.Delete(LName);
    WriteText(NewFolder('broken'), 'help.json', '{ "topics": [');
    try
      LModel.Open(TPath.Combine(GRoot, 'broken'));
      Check(False, 'broken json');
    except
      on ECWSHelpProjectError do
        CheckText(LModel.Project.Title, 'Toc', 'open project survives a broken one');
    end;

    // links, images, zip
    LTarget := TCWSHelpLinkTarget.Parse('topic:install#x');
    Check(LModel.ResolveLink(nil, LTarget, LLinked, LAnchor) and (LLinked.Id = 'install') and
      (LAnchor = 'x'), 'topic link');
    LTarget := TCWSHelpLinkTarget.Parse('install.md#y');
    Check(LModel.ResolveLink(LModel.Project.FindTopic('index'), LTarget, LLinked, LAnchor) and
      (LLinked.Id = 'install') and (LAnchor = 'y'), 'file link');
    LText := LModel.ImportImage(TPath.Combine(LFolder, 'toc.json'));
    CheckText(LModel.RelativeLink(LModel.Project.FindTopic('index'), LText), 'img/toc.json',
      'relative link');
    LText := LModel.ImportImage(TPath.Combine(LFolder, 'toc.json'));
    CheckText(ExtractFileName(LText), 'toc-2.json', 'import never replaces');
    LList := TStringList.Create;
    try
      LModel.ListHeadings(LModel.Project.FindTopic('install'), LList);
      Check(LList.Count > 1, 'headings');
    finally
      LList.Free;
    end;
    LZip := TPath.Combine(GRoot, 'out.zip');
    LModel.ExportZip(LZip);
    Check(FileExists(LZip), 'zip export');
    try
      LModel.ExportZip(TPath.Combine(LFolder, 'in.zip'));
      Check(False, 'zip inside');
    except
      on ECWSHelpEditorError do
        Check(True, '');
    end;
  finally
    LModel.Free;
  end;
end;

procedure RunAll;
begin
  TestBuffers;
  TestMarkdown;
  TestOpenEditSave;
  TestTree;
  TestProperties;
  TestProjects;
end;

begin
  ReportMemoryLeaksOnShutdown := True;
  if ParamCount <> 1 then
  begin
    Writeln('Usage: CWSHelpEditorTests <folder of the sample content>');
    Halt(255);
  end;
  GSamples := TPath.GetFullPath(ParamStr(1));
  GRoot := TPath.Combine(TPath.GetTempPath, 'CWSHelpEditorTests-' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(GRoot);
  try
    try
      RunAll;
    except
      on E: Exception do
      begin
        Inc(GFailed);
        Writeln('FAILED: ', E.ClassName, ': ', E.Message);
      end;
    end;
  finally
    TDirectory.Delete(GRoot, True);
  end;
  Writeln(GChecks, ' checks, ', GFailed, ' failed');
  ExitCode := GFailed;
end.
