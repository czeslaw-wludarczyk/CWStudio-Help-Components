program CWSHelpCoreTests;

{ Console test runner for the CWSHelp core units.
  Usage: CWSHelpCoreTests [filter]   (exit code = number of failures) }

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  CWS.Help.Test.Framework in 'CWS.Help.Test.Framework.pas',
  CWS.Help.Test.FakeCanvas in 'CWS.Help.Test.FakeCanvas.pas',
  CWS.Help.Test.Parser in 'CWS.Help.Test.Parser.pas',
  CWS.Help.Test.Style in 'CWS.Help.Test.Style.pas',
  CWS.Help.Test.Layout in 'CWS.Help.Test.Layout.pas',
  CWS.Help.Test.Project in 'CWS.Help.Test.Project.pas',
  CWS.Help.Test.Search in 'CWS.Help.Test.Search.pas',
  CWS.Help.Test.Highlight in 'CWS.Help.Test.Highlight.pas',
  CWS.Help.Test.HelpSystem in 'CWS.Help.Test.HelpSystem.pas',
  CWS.Help.Test.Viewer in 'CWS.Help.Test.Viewer.pas',
  CWS.Help.Test.Editing in 'CWS.Help.Test.Editing.pas',
  CWS.Help.Test.Texts in 'CWS.Help.Test.Texts.pas';

var
  GRunner: TTestRunner;
  GFailures: Integer;

begin
  ReportMemoryLeaksOnShutdown := True;
  try
    GRunner := TTestRunner.Create;
    try
      if ParamCount > 0 then
        GRunner.Filter := ParamStr(1);
      RegisterParserTests(GRunner);
      RegisterStyleTests(GRunner);
      RegisterLayoutTests(GRunner);
      RegisterProjectTests(GRunner);
      RegisterSearchTests(GRunner);
      RegisterHighlightTests(GRunner);
      RegisterHelpSystemTests(GRunner);
      RegisterViewerTests(GRunner);
      RegisterEditingTests(GRunner);
      RegisterTextsTests(GRunner);
      GFailures := GRunner.Run;
    finally
      GRunner.Free;
    end;
  except
    on E: Exception do
    begin
      Writeln(E.ClassName, ': ', E.Message);
      GFailures := 1;
    end;
  end;
  ExitCode := GFailures;
end.
