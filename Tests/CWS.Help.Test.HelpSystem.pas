unit CWS.Help.Test.HelpSystem;

{ System.HelpIntfs integration: viewer mapping (methods called directly)
  and registration through the RTL help manager without leaks. }

interface

uses
  CWS.Help.Test.Framework;

procedure RegisterHelpSystemTests(ARunner: TTestRunner);

implementation

uses
  System.SysUtils, System.Classes, System.HelpIntfs,
  CWS.Help.Core.Content, CWS.Help.Core.Project, CWS.Help.Core.HelpSystem,
  CWS.Help.Test.Project;

type
  /// Records OnShowTopic calls as "id#anchor;".
  TRecorder = class
  private
    FLog: string;
  public
    procedure Show(ATopic: TCWSHelpTopic; const AAnchor: string);
    property Log: string read FLog write FLog;
  end;

procedure TRecorder.Show(ATopic: TCWSHelpTopic; const AAnchor: string);
begin
  FLog := FLog + ATopic.Id + '#' + AAnchor + ';';
end;

function CreateHelpProject: TCWSHelpProject;
begin
  Result := TCWSHelpProject.Create(TCWSHelpContentSource(CreateMemoryZipSource([
    'index.md', '# Home',
    'options.md', '# Options'#10'## General {#general}',
    'grid.md', '# Grid',
    'help.json',
      '{"home": "index", "topics": [' +
      ' {"id": "index", "contexts": [1]},' +
      ' {"id": "options", "contexts": [100, 101], "keywords": ["settings"]},' +
      ' {"id": "grid", "contexts": [200], "keywords": ["settings", "grid"]}]}'])), True);
  try
    Result.Load;
  except
    Result.Free;
    raise;
  end;
end;

procedure TestViewerMapping;
var
  LProject: TCWSHelpProject;
  LRecorder: TRecorder;
  LViewerObj: TCWSHelpSystemViewer;
  LViewer: IExtendedHelpViewer2;
  LStrings: TStringList;
begin
  LProject := CreateHelpProject;
  LRecorder := TRecorder.Create;
  try
    LViewerObj := TCWSHelpSystemViewer.Create(LProject);
    LViewer := LViewerObj;
    LViewerObj.OnShowTopic := LRecorder.Show;
    CheckEquals('CWSHelp', LViewer.GetViewerName, 'name');
    Check(LViewer.UnderstandsContext(101, ''), 'context 101');
    Check(LViewer.UnderstandsContext(200, 'C:\App\Whatever.chm'), 'any help file');
    Check(not LViewer.UnderstandsContext(5, ''), 'unknown context');
    LViewer.DisplayHelpByContext(101, '');
    CheckEquals('options#;', LRecorder.Log, 'context -> topic');

    LViewerObj.HelpFile := 'MyApp.help';
    Check(not LViewer.UnderstandsContext(101, 'Other.chm'), 'help file filter');
    Check(LViewer.UnderstandsContext(101, 'C:\x\myapp.HELP'), 'help file filter match');
    LViewerObj.HelpFile := '';

    CheckEquals(2, LViewer.UnderstandsKeyword('Settings'), 'keyword count');
    CheckEquals(1, LViewer.UnderstandsKeyword('options#general'), 'topic ref as keyword');
    CheckEquals(0, LViewer.UnderstandsKeyword('nothing'), 'unknown keyword');
    LStrings := LViewer.GetHelpStrings('grid');
    try
      CheckEquals(1, LStrings.Count, 'help strings');
    finally
      LStrings.Free;
    end;
    LRecorder.Log := '';
    LViewer.ShowHelp('settings');
    CheckEquals('options#;', LRecorder.Log, 'first keyword topic by default');
    LViewerObj.OnSelectTopic :=
      function(const AKeyword: string; const ATopics: TArray<TCWSHelpTopic>): TCWSHelpTopic
      begin
        Result := ATopics[High(ATopics)];
      end;
    LRecorder.Log := '';
    LViewer.ShowHelp('settings');
    LViewer.ShowHelp('options#general');
    CheckEquals('grid#;options#general;', LRecorder.Log, 'selector and topic#anchor');

    Check(LViewer.UnderstandsTopic('topic:options#general'), 'topic');
    Check(not LViewer.UnderstandsTopic('missing'), 'missing topic');
    LRecorder.Log := '';
    LViewer.DisplayTopic('options');
    LViewer.DisplayTopic('options', 'general');
    CheckEquals('options#;options#general;', LRecorder.Log, 'DisplayTopic');

    Check(LViewer.CanShowTableOfContents, 'TOC');
    LRecorder.Log := '';
    LViewer.ShowTableOfContents;
    LViewer.DisplaySearch('x');
    CheckEquals('index#;index#;', LRecorder.Log, 'TOC / search default to home');
    LViewerObj.OnShowSearch :=
      procedure(const AText: string)
      begin
        LRecorder.Log := LRecorder.Log + 'search:' + AText + ';';
      end;
    LViewer.DisplaySearch('grid');
    CheckEquals('index#;index#;search:grid;', LRecorder.Log, 'search event');

    LViewerObj.Project := nil;
    Check(not LViewer.UnderstandsContext(101, ''), 'no project');
    CheckEquals(0, LViewer.UnderstandsKeyword('settings'), 'no project keyword');
    LViewerObj.OnSelectTopic := nil;
    LViewerObj.OnShowSearch := nil;
    LViewer := nil;
  finally
    LRecorder.Free;
    LProject.Free;
  end;
end;

/// Content without topics: with OnShowNoTopics every request is accepted and answered.
procedure TestNoTopics;
var
  LProject: TCWSHelpProject;
  LRecorder: TRecorder;
  LViewer: TCWSHelpSystemViewer;
  LCount: Integer;
begin
  LCount := 0;
  LProject := TCWSHelpProject.Create(TCWSHelpContentSource(
    CreateMemoryZipSource(['readme.txt', 'x'])), True);
  LRecorder := TRecorder.Create;
  try
    LProject.Load;
    LViewer := CWSHelpRegisterViewer(LProject, LRecorder.Show);
    try
      Check(not CWSHelpShowContext(200), 'without a handler nothing is found');
      Check(not CWSHelpShowTableOfContents, 'no contents without a handler');
      LViewer.OnShowNoTopics :=
        procedure
        begin
          Inc(LCount);
        end;
      Check(CWSHelpShowContext(200), 'context');
      Check(CWSHelpShowKeyword('grid'), 'keyword');
      Check(CWSHelpShowTopic('options#general'), 'topic');
      Check(CWSHelpShowTableOfContents, 'contents');
      CheckEquals(4, LCount, 'one call for each request');
      Check(CWSHelpShowContext(0), 'no context: ignored by the help system');
      CheckEquals(4, LCount, 'not shown for it');
      Check(not LViewer.ShowContext(200), 'the methods return False');
      Check(not LViewer.ShowTopicRef('grid'), 'also for a topic');
      CheckEquals(6, LCount, 'but show the page');
      CheckEquals('', LRecorder.Log, 'no topic shown');
    finally
      CWSHelpUnregisterViewer;
    end;
  finally
    LRecorder.Free;
    LProject.Free;
  end;
end;

procedure TestRegisterUnregister;
var
  LProject: TCWSHelpProject;
  LRecorder: TRecorder;
  LViewer: TCWSHelpSystemViewer;
begin
  LProject := CreateHelpProject;
  LRecorder := TRecorder.Create;
  try
    LViewer := CWSHelpRegisterViewer(LProject, LRecorder.Show);
    try
      Check(LViewer = CWSHelpGlobalViewer, 'global viewer');
      Check(LViewer.Registered, 'registered');
      Check(LViewer.ViewerID > 0, 'viewer id');
      Check(CWSHelpRegisterViewer(LProject, LRecorder.Show) = LViewer, 'second call reuses');
      Check(CWSHelpShowContext(200), 'ShowContextHelp via HelpIntfs');
      Check(CWSHelpShowKeyword('grid'), 'ShowHelp via HelpIntfs');
      Check(CWSHelpShowTopic('options#general'), 'ShowTopicHelp via HelpIntfs');
      Check(CWSHelpShowTableOfContents, 'TOC via HelpIntfs');
      Check(not CWSHelpShowContext(999), 'unknown context returns False');
      Check(not CWSHelpShowKeyword('zzz'), 'unknown keyword returns False');
      CheckEquals('grid#;grid#;options#general;index#;', LRecorder.Log, 'callbacks');
    finally
      CWSHelpUnregisterViewer;
    end;
    Check(CWSHelpGlobalViewer = nil, 'released');
    CWSHelpUnregisterViewer; // second call is a no-op
    LRecorder.Log := '';
    Check(not CWSHelpShowContext(200), 'no viewer after unregister');
    CheckEquals('', LRecorder.Log, 'no callback after unregister');
  finally
    LRecorder.Free;
    LProject.Free;
  end;
end;

procedure TestInstanceRegistration;
var
  LProject: TCWSHelpProject;
  LViewerObj: TCWSHelpSystemViewer;
  LViewer: ICustomHelpViewer;
  LCount: Integer;
begin
  LProject := CreateHelpProject;
  try
    LViewerObj := TCWSHelpSystemViewer.Create(LProject);
    LViewer := LViewerObj;
    LCount := 0;
    LViewerObj.OnShowTopic :=
      procedure(ATopic: TCWSHelpTopic; const AAnchor: string)
      begin
        Inc(LCount);
      end;
    LViewerObj.Register;
    LViewerObj.Register; // idempotent
    Check(LViewerObj.Registered, 'registered');
    Check(CWSHelpShowContext(1), 'shown');
    LViewerObj.Unregister;
    LViewerObj.Unregister;
    Check(not LViewerObj.Registered, 'unregistered');
    Check(not CWSHelpShowContext(1), 'not shown after unregister');
    CheckEquals(1, LCount, 'one callback');
    LViewerObj.OnShowTopic := nil;
    LViewer := nil;
  finally
    LProject.Free;
  end;
end;

procedure RegisterHelpSystemTests(ARunner: TTestRunner);
begin
  ARunner.Add('HelpSystem.ViewerMapping', TestViewerMapping);
  ARunner.Add('HelpSystem.NoTopics', TestNoTopics);
  ARunner.Add('HelpSystem.RegisterUnregister', TestRegisterUnregister);
  ARunner.Add('HelpSystem.InstanceRegistration', TestInstanceRegistration);
end;

end.
