program CWSHelpEditorTests;

{ Console test of the help editor without its UI: texts and encodings, Markdown
  commands, the project model, the settings and the sources of the built-in help.
  Usage: CWSHelpEditorTests <folder of the sample content> <folder of the help
  of the editor>. It works on copies in the temporary folder and never writes to
  the samples. Exit code = number of failed checks. }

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
  CWS.HelpEditor.History in 'CWS.HelpEditor.History.pas',
  CWS.HelpEditor.Search in 'CWS.HelpEditor.Search.pas',
  CWS.HelpEditor.Links in 'CWS.HelpEditor.Links.pas',
  CWS.HelpEditor.Model in 'CWS.HelpEditor.Model.pas',
  CWS.HelpEditor.Settings in 'CWS.HelpEditor.Settings.pas';

var
  GChecks, GFailed: Integer;
  GSamples, GHelp, GRoot: string;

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

{ Undo steps }

function Typed(AHistory: TCWSHelpTextHistory; const AOld, ANew: string; AKey: Integer;
  ATime: UInt64): string;
var
  LStep: TCWSHelpTextStep;
begin
  LStep := TCWSHelpTextStep.Between(AOld, ANew);
  LStep.Key := AKey;
  LStep.Time := ATime;
  LStep.IsTyping := (LStep.NewText.Length <= 1) and (LStep.OldText.Length <= 1) and
    (LStep.NewText <> #10);
  LStep.NewSelStart := LStep.Start + LStep.NewText.Length;
  AHistory.AddInput(AOld, LStep);
  Result := ANew;
end;

function UndoText(AHistory: TCWSHelpTextHistory; const AText: string): string;
var
  LStep: TCWSHelpTextStep;
begin
  LStep := AHistory.TakeUndo;
  Result := AText.Remove(LStep.Start, LStep.NewText.Length).Insert(LStep.Start, LStep.OldText);
end;

function RedoText(AHistory: TCWSHelpTextHistory; const AText: string): string;
var
  LStep: TCWSHelpTextStep;
begin
  LStep := AHistory.TakeRedo;
  Result := AText.Remove(LStep.Start, LStep.OldText.Length).Insert(LStep.Start, LStep.NewText);
end;

procedure TestHistory;
var
  LHistory: TCWSHelpTextHistory;
  LStep: TCWSHelpTextStep;
  LText: string;
  LIndex: Integer;
begin
  LHistory := TCWSHelpTextHistory.Create;
  try
    LText := '';
    LText := Typed(LHistory, LText, 'a', 1, 0);
    LText := Typed(LHistory, LText, 'ab', 2, 100);
    LText := Typed(LHistory, LText, 'ab ', 3, 200);
    LText := Typed(LHistory, LText, 'ab c', 4, 300);
    Check(LHistory.UndoCount = 2, 'a new word is a new step');
    LText := Typed(LHistory, LText, 'ab cd', 5, 5000);
    Check(LHistory.UndoCount = 3, 'a pause is a new step');
    LText := UndoText(LHistory, LText);
    CheckText(LText, 'ab c', 'undo 1');
    LText := UndoText(LHistory, LText);
    LText := UndoText(LHistory, LText);
    CheckText(LText, '', 'undo all');
    Check(not LHistory.CanUndo and LHistory.CanRedo, 'nothing left to undo');
    LText := RedoText(LHistory, LText);
    CheckText(LText, 'ab ', 'redo');
    LText := Typed(LHistory, LText, 'ab x', 6, 5100);
    Check(not LHistory.CanRedo and (LHistory.UndoCount = 2), 'input forgets redo');

    LHistory.Clear;
    LText := Typed(LHistory, 'abcd', 'abc', 1, 0); // Backspace
    LText := Typed(LHistory, LText, 'ab', 2, 100);
    LText := Typed(LHistory, LText, 'b', 3, 200); // Delete at the start
    LText := Typed(LHistory, LText, '', 4, 300);
    Check(LHistory.UndoCount = 2, 'Backspace and Delete');
    LText := UndoText(LHistory, LText);
    CheckText(LText, 'ab', 'undo Delete');
    CheckText(UndoText(LHistory, LText), 'abcd', 'undo Backspace');

    LStep := TCWSHelpTextStep.Between('one trl', 'one ttrl');
    LStep.MoveTo(4, 'one trl', 'one ttrl');
    Check((LStep.Start = 4) and (LStep.NewText = 't'), 'the first of two equal letters');
    LStep := TCWSHelpTextStep.Between('ababab', 'abab');
    LStep.MoveTo(1, 'ababab', 'abab');
    Check((LStep.Start = 1) and (LStep.OldText = 'ba'), 'equal pairs');
    LStep := TCWSHelpTextStep.Between('abc', 'abxc');
    LStep.MoveTo(0, 'abc', 'abxc');
    Check((LStep.Start = 2) and (LStep.NewText = 'x'), 'only one place');

    LHistory.Clear;
    LText := Typed(LHistory, 'one two', 'one ', 7, 0); // typing over a selection
    LText := Typed(LHistory, LText, 'one x', 7, 1);
    Check(LHistory.UndoCount = 1, 'one key is one step');
    CheckText(UndoText(LHistory, LText), 'one two', 'undo one key');

    LHistory.Clear;
    LHistory.MaxSize := 1000;
    for LIndex := 1 to 50 do
      Typed(LHistory, '', StringOfChar('x', 100), LIndex, LIndex * 10000);
    Check((LHistory.Size <= 1000) and (LHistory.UndoCount = 10), 'bounded memory');
    Typed(LHistory, '', StringOfChar('x', 5000), 51, 0);
    Check(LHistory.UndoCount = 1, 'the last step is kept');
    LHistory.Clear;
    Check(LHistory.Size = 0, 'size after Clear');
  finally
    LHistory.Free;
  end;
end;

{ Search }

procedure TestSearch;
const
  // zolc / ZOLC with Polish letters
  Lower = #$017C#$00F3#$0142#$0107;
  Upper = #$017B#$00D3#$0141#$0106;
var
  LMatches: TArray<Integer>;
  LOptions: TCWSHelpSearchOptions;

  function Count(const AText: string): Integer;
  begin
    LMatches := TCWSHelpSearch.FindAll(AText, LOptions);
    Result := Length(LMatches);
  end;

  function Replaced(const AText, ANewText: string): string;
  begin
    Result := TCWSHelpMarkdown.Apply(AText, TCWSHelpMarkdown.Merge(AText,
      TCWSHelpSearch.ReplaceAll(AText, LOptions, ANewText), 0, 0));
  end;

var
  LEdit: TCWSHelpTextEdit;
begin
  LOptions := TCWSHelpSearchOptions.Create(Lower);
  Check(Count(Upper + ' ' + Lower + ' x') = 2, 'Polish letters without case');
  Check(LMatches[1] = 5, 'position');
  CheckText(Replaced('a' + Upper + 'b', '-'), 'a-b', 'replace Polish');
  LOptions.MatchCase := True;
  Check(Count(Upper + ' ' + Lower) = 1, 'match case');
  LOptions := TCWSHelpSearchOptions.Create('kot', False, True);
  Check(Count('kot kotek '#$0142'kot, Kot_ (KOT)') = 2, 'whole word');
  LOptions := TCWSHelpSearchOptions.Create('**', False, True);
  Check(Count('a**b**') = 2, 'whole word without letters');
  LOptions := TCWSHelpSearchOptions.Create('aa');
  Check(Count('aaaaa') = 2, 'no overlap');
  CheckText(Replaced('aaaaa', 'aaa'), 'aaaaaaa', 'the new text has the old one');
  CheckText(Replaced('bbb', 'x'), 'bbb', 'nothing to replace');
  LOptions := TCWSHelpSearchOptions.Create('');
  Check(Count('abc') = 0, 'empty search');

  LOptions := TCWSHelpSearchOptions.Create('ab');
  Check(Count('ab ab ab') = 3, 'three');
  Check(TCWSHelpSearch.IndexOf(LMatches, LOptions, 3, 2) = 1, 'selected match');
  Check(TCWSHelpSearch.IndexOf(LMatches, LOptions, 3, 1) = -1, 'no selected match');
  Check(TCWSHelpSearch.Next(LMatches, LOptions, 0, 2, False) = 1, 'next');
  Check(TCWSHelpSearch.Next(LMatches, LOptions, 6, 2, False) = -1, 'next at the end');
  Check(TCWSHelpSearch.Next(LMatches, LOptions, 3, 2, True) = 0, 'previous');
  Check(TCWSHelpSearch.Next(LMatches, LOptions, 0, 0, True) = -1, 'previous at the start');
  Check(TCWSHelpSearch.Next(nil, LOptions, 0, 0, False) = -1, 'next of nothing');

  LEdit := TCWSHelpMarkdown.Merge('ab-ab-ab', TCWSHelpSearch.ReplaceAll('ab-ab-ab', LOptions,
    'xyz'), 3, 2);
  Check((LEdit.SelStart = 4) and (LEdit.SelLength = 3), 'the selection moves');
  CheckText(LEdit.NewText, 'xyz-xyz-xyz', 'one edit');
end;

procedure TestSearchTopics;
var
  LModel: TCWSHelpEditorModel;
  LFolder: string;
  LResult: TCWSHelpSearchResult;
  LOptions: TCWSHelpSearchOptions;
  LTopic: TCWSHelpTopic;
  LBuffer: TCWSHelpTextBuffer;
begin
  LFolder := NewFolder('search');
  WriteText(LFolder, 'help.json', '{"title":"T","home":"a","topics":[' +
    '{"id":"a","title":"A","file":"a.md"},{"id":"b","title":"B","file":"b.md","children":[' +
    '{"id":"b2","title":"B again","file":"b.md"}]},{"id":"c","title":"C","file":"c.md"}]}');
  WriteText(LFolder, 'a.md', '# A'#13#10#13#10'  one Cat'#13#10'cat cat'#13#10);
  WriteText(LFolder, 'b.md', 'no');
  TFile.WriteAllBytes(TPath.Combine(LFolder, 'c.md'), [Ord('c'), Ord('a'), Ord('t'), 0]);
  LModel := TCWSHelpEditorModel.Create;
  try
    LModel.Open(LFolder);
    LOptions := TCWSHelpSearchOptions.Create('CAT');
    LResult := LModel.SearchTopics(LOptions);
    Check((LResult.HitCount = 4) and (LResult.TopicCount = 2), 'hits');
    Check((LResult.EditableHitCount = 3) and (LResult.EditableTopicCount = 1) and
      (Length(LResult.ReadOnlyFiles) = 1), 'read-only hits');
    Check((LResult.Hits[0].Line = 3) and (LResult.Hits[0].Start = 11), 'line of a hit');
    CheckText(LResult.Hits[0].LineText, 'one Cat', 'text of a hit');
    Check(LResult.Hits[2].Line = 4, 'line of the third hit');
    LResult := LModel.SearchTopics(LOptions, 2);
    Check((LResult.HitCount = 4) and (Length(LResult.Hits) = 2), 'limited list');
    LTopic := LModel.Project.FindTopic('a');
    Check(LModel.NextTopicWith(LTopic, LOptions, False).Id = 'c', 'next topic');
    Check(LModel.NextTopicWith(LModel.Project.FindTopic('c'), LOptions, False) = LTopic,
      'next topic goes round');
    Check(LModel.NextTopicWith(LModel.Project.FindTopic('b2'), LOptions, True) = LTopic,
      'previous topic');
    Check(LModel.NextTopicWith(LTopic, TCWSHelpSearchOptions.Create('zzz'), False) = nil,
      'no topic');

    Check(LModel.ReplaceInTopics(LOptions, 'cat+cat') = 3, 'replace in all topics');
    LBuffer := LModel.Buffer(LTopic);
    Check(LModel.TopicModified(LTopic) and (LBuffer.History.UndoCount = 1),
      'marked as modified, one step');
    Check(FileText(LFolder, 'a.md').Contains('one Cat'), 'the file waits for Save');
    LModel.Save;
    CheckText(FileText(LFolder, 'a.md'),
      '# A'#13#10#13#10'  one cat+cat'#13#10'cat+cat cat+cat'#13#10, 'saved');
    LBuffer.Text := UndoText(LBuffer.History, LBuffer.Text);
    Check(LModel.TopicModified(LTopic), 'undo behind the last save');
    LBuffer.Text := RedoText(LBuffer.History, LBuffer.Text);
    Check(not LModel.TopicModified(LTopic), 'back to the saved text');
    WriteText(LFolder, 'a.md', 'new');
    Check((LModel.Buffer(LTopic) = LBuffer) and not LBuffer.History.CanUndo,
      'reloading forgets the steps');
  finally
    LModel.Free;
  end;
end;

{ Links }

procedure CheckLinks(const AText, AExpected: string; ACount: Integer; const AName: string;
  AState: TCWSHelpLinkState = hlsChanged);
var
  LItems: TArray<TCWSHelpReplacement>;
  LCount: Integer;
  LState: TCWSHelpLinkState;
begin
  LState := TCWSHelpLinks.Update(AText,
    function(const AUrl: string; AIsImage: Boolean; out AChange: TCWSHelpReplacement): Boolean
    var
      LTarget: TCWSHelpLinkTarget;
    begin
      LTarget := TCWSHelpLinkTarget.Parse(AUrl);
      Result := not AIsImage and SameText(LTarget.Topic, 'old');
      if Result then
        AChange := TCWSHelpReplacement.Create(AUrl.ToLower.IndexOf('old'), 3, 'new-(1)');
    end, LItems, LCount);
  Check(LState = AState, AName + ' state');
  if LState = hlsChanged then
    Check(LCount = ACount, AName + ' count ' + LCount.ToString);
  CheckText(TCWSHelpMarkdown.Apply(AText, TCWSHelpMarkdown.Merge(AText, LItems, 0, 0)),
    AExpected, AName);
end;

procedure TestLinks;
const
  N = 'new-\(1\)';
begin
  CheckLinks('[a](topic:old) [b](topic://old#x "t")', '[a](topic:' + N + ') [b](topic://' + N +
    '#x "t")', 2, 'inline');
  CheckLinks('[a](<topic:old#A b>) [c]( TOPIC:Old )', '[a](<topic:' + N + '#A b>) [c]( TOPIC:' +
    N + ' )', 2, 'angle brackets and case');
  CheckLinks('**[a [b] c][R]** ![i][r]'#10#10'[r]:'#10'  topic:old "T"',
    '**[a [b] c][R]** ![i][r]'#10#10'[r]:'#10'  topic:old "T"', 0,
    'definition of a link and an image', hlsFailed);
  CheckLinks('[a][R] [r]'#10#10'[r]:'#10'  topic:old#q ''T''',
    '[a][R] [r]'#10#10'[r]:'#10'  topic:' + N + '#q ''T''', 2, 'reference');
  CheckLinks('text'#10#10'[unused]: topic:old', 'text'#10#10'[unused]: topic:' + N, 1,
    'definition without a link');
  CheckLinks('`[a](topic:old)` \[a](topic:old) ![a](topic:old)'#10#10'    [a](topic:old)'#10 +
    #10'```'#10'[a](topic:old)'#10'[r]: topic:old'#10'```'#10,
    '`[a](topic:old)` \[a](topic:old) ![a](topic:old)'#10#10'    [a](topic:old)'#10 +
    #10'```'#10'[a](topic:old)'#10'[r]: topic:old'#10'```'#10, 0, 'code and images', hlsNone);
  CheckLinks('`[a](topic:old)` [topic:old](topic:old) topic:old [x](topic:older) ' +
    '[y](topic:old.md)', '`[a](topic:old)` [topic:old](topic:' + N + ') topic:old ' +
    '[x](topic:older) [y](topic:old.md)', 1, 'only the link');
  CheckLinks('> - [a](topic:old)'#10'>   [b]('#10'> topic:old)'#10#10'| x | y |'#10 +
    '|---|---|'#10'| [c](topic:old) | `topic:old` |'#10, '> - [a](topic:' + N +
    ')'#10'>   [b]('#10'> topic:' + N + ')'#10#10'| x | y |'#10'|---|---|'#10'| [c](topic:' + N +
    ') | `topic:old` |'#10, 3, 'quote, list and table');
  CheckLinks('[a](topic:o&#108;d) [b](to\pic:old) [![i](x.png)](topic:old)',
    '[a](topic:' + N + ') [b](to\pic:old) [![i](x.png)](topic:' + N + ')', 2, 'entity');
  CheckLinks('# See <topic:old>', '# See <topic:old>', 0, 'heading id would change',
    hlsFailed);
  CheckLinks('see <topic:old#a>.', 'see <topic:new-(1)#a>.', 1, 'autolink');
  CheckLinks('', '', 0, 'empty', hlsNone);
  CheckText(TCWSHelpLinks.RelativePath('', 'a/b.md'), 'a/b.md', 'relative 1');
  CheckText(TCWSHelpLinks.RelativePath('a/c', 'a/b.md'), '../b.md', 'relative 2');
  CheckText(TCWSHelpLinks.RelativePath('a', 'a/b.md'), 'b.md', 'relative 3');
end;

/// <summary>Applies new properties and the links; returns the number of links.</summary>
function ApplyWithLinks(AModel: TCWSHelpEditorModel; ATopic: TCWSHelpTopic; const AId,
  AFile: string; ATopics: Integer; const AName: string): Integer;
var
  LData: TCWSHelpTopicData;
  LPlan: TCWSHelpLinkPlan;
begin
  LData := AModel.ReadTopic(ATopic);
  LData.Id := AId;
  LData.FileName := AFile;
  LPlan := AModel.PlanLinks(ATopic, LData);
  AModel.Apply(ATopic, LData);
  Check(AModel.ApplyLinks(LPlan) = nil, AName + ' applied');
  Check(Length(LPlan.Edits) = ATopics, AName + ' topics ' + Length(LPlan.Edits).ToString);
  Result := LPlan.LinkCount;
end;

procedure TestLinkedTopics;
const
  TextA = '# A {#q}'#13#10 +
    '[b](topic:b#x) [b](topic:B.md) [b](topic:sub/b) [b](sub/b.md#x) [b](./sub/b.md)'#13#10 +
    '![i](img/p.png) `topic:b`'#13#10;
  TextB = '# B {#x}'#10'[me](topic:b) [me](b.md) [c](c.md) [a](../a.md#q) [root](/a.md)'#10 +
    '![i](../img/p.png){width=20} [web](https://x.y/b.md) [#](#x)'#10;
var
  LModel: TCWSHelpEditorModel;
  LFolder, LFile: string;
  LTopic: TCWSHelpTopic;
  LData: TCWSHelpTopicData;
  LCount: Integer;
  LBytes: TBytes;
begin
  LFolder := NewFolder('links');
  TDirectory.CreateDirectory(TPath.Combine(LFolder, 'sub'));
  TDirectory.CreateDirectory(TPath.Combine(LFolder, 'img'));
  WriteText(LFolder, 'help.json', '{"title":"T","home":"b","topics":[' +
    '{"id":"a","title":"A","file":"a.md"},{"id":"b","title":"B","file":"sub/b.md"},' +
    '{"id":"c","title":"C","file":"sub/c.md"},{"id":"d","title":"D","file":"d.md"}]}');
  WriteText(LFolder, 'a.md', TextA.Replace('topic:B.md', 'topic:SUB/b.md'));
  WriteText(LFolder, 'sub\b.md', TextB);
  WriteText(LFolder, 'sub\c.md', '[b][r]'#10#10'[r]: b.md'#10);
  WriteText(LFolder, 'd.md', 'nothing about b'#10);
  WriteText(LFolder, 'img\p.png', 'x');
  LModel := TCWSHelpEditorModel.Create;
  try
    LModel.Open(LFolder);
    Check(LModel.Check = nil, 'the links are fine before');
    LTopic := LModel.Project.FindTopic('b');
    Check(ApplyWithLinks(LModel, LTopic, 'B', 'sub/b.md', 0, 'same id') = 0, 'no question');
    Check(ApplyWithLinks(LModel, LTopic, 'be', 'sub/b.md', 2, 'id') = 2, 'links of the id');
    CheckText(LModel.Project.HomeId, 'be', 'home follows');
    CheckText(LModel.Buffer(LModel.Project.FindTopic('a')).Text,
      TextA.Replace('topic:B.md', 'topic:SUB/b.md').Replace(#13, '')
      .Replace('](topic:b#x)', '](topic:be#x)'), 'only the id');
    Check(not LModel.TopicModified(LModel.Project.FindTopic('d')), 'other topics stay');
    LModel.Save;
    Check(LModel.Check = nil, 'the links are fine after the id');

    // to another folder, with a name that needs brackets
    LCount := ApplyWithLinks(LModel, LTopic, 'be', 'x y/new (b).md', 3, 'file');
    Check(LCount = 7, 'links of the file ' + LCount.ToString);
    CheckText(LModel.Buffer(LTopic).Text, TextB.Replace('topic:b', 'topic:be')
      .Replace('(b.md)', '(<new \(b\).md>)').Replace('(c.md)', '(../sub/c.md)'),
      'own links in another folder');
    LModel.Save;
    Check(LModel.Check = nil, 'the links are fine after the file');
    Check(not Exists(LFolder, 'sub\b.md'), 'renamed on disk');
    CheckText(FileText(LFolder, 'sub\c.md'), '[b][r]'#10#10'[r]: <../x y/new \(b\).md>'#10,
      'definition');
    LFile := FileText(LFolder, 'a.md');
    Check(LFile.Contains('[b](topic:<') = False, 'no brackets in the middle');
    Check(LFile.EndsWith('![i](img/p.png) `topic:b`'#13#10), 'the rest stays');

    // back: every link has a name again
    ApplyWithLinks(LModel, LTopic, 'b', 'sub/b2.md', 3, 'back');
    LModel.Save;
    Check(LModel.Check = nil, 'the links are fine after the way back');

    // read-only texts are named
    LBytes := TEncoding.UTF8.GetBytes('[b](topic:b)'#10) + [0];
    TFile.WriteAllBytes(TPath.Combine(LFolder, 'd.md'), LBytes);
    LData := LModel.ReadTopic(LTopic);
    LData.Id := 'z';
    Check(Length(LModel.PlanLinks(LTopic, LData).SkippedFiles) = 1, 'read-only file is named');
  finally
    LModel.Free;
  end;
end;

/// <summary>Every topic of the samples gets another id and another folder.</summary>
procedure TestSampleLinks;
var
  LModel: TCWSHelpEditorModel;
  LFolder, LFile: string;
  LIndex, LIssues, LLinks: Integer;
  LData: TCWSHelpTopicData;
  LPlan: TCWSHelpLinkPlan;
  LTopic: TCWSHelpTopic;
begin
  LFolder := CopySamples('samplelinks');
  LModel := TCWSHelpEditorModel.Create;
  try
    LModel.Open(LFolder);
    LIssues := Length(LModel.Check);
    LLinks := 0;
    for LIndex := 0 to LModel.Project.TopicCount - 1 do
    begin
      LTopic := LModel.Project[LIndex];
      LData := LModel.ReadTopic(LTopic);
      LData.Id := 'renamed-' + LIndex.ToString;
      if LTopic.HasContent then
      begin
        LFile := LTopic.FileName;
        LData.FileName := Format('dir%d/%s', [LIndex mod 3,
          LFile.Substring(LFile.LastIndexOf('/') + 1).Replace('.md', '-2.md')]);
      end;
      LPlan := LModel.PlanLinks(LTopic, LData);
      Check(LPlan.SkippedFiles = nil, 'no skipped sample: ' +
        string.Join(', ', LPlan.SkippedFiles));
      LModel.Apply(LTopic, LData);
      Check(LModel.ApplyLinks(LPlan) = nil, 'sample links applied');
      Inc(LLinks, LPlan.LinkCount);
    end;
    LModel.Save;
    Check(LLinks > 10, 'sample links ' + LLinks.ToString);
    Check(Length(LModel.Check) = LIssues, 'no new issues in the samples: ' +
      Length(LModel.Check).ToString);
  finally
    LModel.Free;
  end;
end;

{ Settings and the built-in help }

procedure TestSettingsLanguage;
var
  LFile: string;

  procedure CheckLanguage(const ASaved, ALoaded: string);
  var
    LSettings: TCWSHelpEditorSettings;
  begin
    LSettings := TCWSHelpEditorSettings.Create(LFile);
    try
      LSettings.Language := ASaved;
      LSettings.Save;
      LSettings.Language := '?';
      LSettings.Load;
      CheckText(LSettings.Language, ALoaded, 'language "' + ASaved + '"');
    finally
      LSettings.Free;
    end;
  end;

begin
  LFile := TPath.Combine(NewFolder('settings'), 'settings.ini');
  CheckLanguage('pl', 'pl');
  CheckLanguage('en', 'en');
  CheckLanguage('', '');
  CheckLanguage('PL', 'pl');
  CheckLanguage('de', '');
end;

/// <summary>Ids of the topics in reading order, each with its anchors.</summary>
function HelpOutline(const ALanguage: string): string;
const
  // those F1 asks for (TMainForm.HelpTopic)
  F1Topics: array[0..6] of string = ('index', 'editor-topics', 'editor-properties',
    'editor-text', 'editor-find', 'editor-check', 'editor-preview');
var
  LProject: TCWSHelpProject;
  LDocument: TCWSHelpDocument;
  LIssue: TCWSHelpIssue;
  LId, LAnchors: string;
  LIndex: Integer;
begin
  Result := '';
  LProject := TCWSHelpProject.CreateFromPath(TPath.Combine(GHelp, ALanguage));
  try
    for LIssue in TCWSHelpProjectChecker.Check(LProject) do
      Check(False, 'help ' + ALanguage + ': ' + LIssue.Message);
    for LId in F1Topics do
      Check(LProject.FindTopic(LId) <> nil, 'help ' + ALanguage + ' has the topic ' + LId);
    for LIndex := 0 to LProject.TopicCount - 1 do
    begin
      LAnchors := '';
      LDocument := LProject.ParseTopic(LProject[LIndex]);
      if LDocument <> nil then
        try
          LDocument.Walk(
            procedure(const ANode: TCWSHelpNode; var AContinue: Boolean)
            begin
              if ANode is TCWSHelpHeading then
                // the title has another anchor in every language
                if TCWSHelpHeading(ANode).Level > 1 then
                  LAnchors := LAnchors + '#' + TCWSHelpHeading(ANode).AnchorId;
            end);
        finally
          LDocument.Free;
        end;
      Result := Result + LProject[LIndex].Id + LAnchors + ' ';
    end;
  finally
    LProject.Free;
  end;
end;

procedure TestHelp;
begin
  CheckText(HelpOutline('pl'), HelpOutline('en'), 'same topics and anchors in both languages');
end;

procedure RunAll;
begin
  TestBuffers;
  TestMarkdown;
  TestOpenEditSave;
  TestTree;
  TestProperties;
  TestProjects;
  TestHistory;
  TestSearch;
  TestSearchTopics;
  TestLinks;
  TestLinkedTopics;
  TestSampleLinks;
  TestSettingsLanguage;
  TestHelp;
end;

begin
  ReportMemoryLeaksOnShutdown := True;
  if ParamCount <> 2 then
  begin
    Writeln('Usage: CWSHelpEditorTests <folder of the sample content> <folder of the help>');
    Halt(255);
  end;
  GSamples := TPath.GetFullPath(ParamStr(1));
  GHelp := TPath.GetFullPath(ParamStr(2));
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
