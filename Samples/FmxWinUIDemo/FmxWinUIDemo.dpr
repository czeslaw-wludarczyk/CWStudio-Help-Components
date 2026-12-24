program FmxWinUIDemo;

uses
  System.StartUpCopy,
  FMX.Forms,
  CWS.Help.Demo.TreeOptions in '..\CWS.Help.Demo.TreeOptions.pas',
  FmxWinUIDemo.Main in 'FmxWinUIDemo.Main.pas' {MainForm};

begin
  {$IFDEF DEBUG}
  ReportMemoryLeaksOnShutdown := True;
  {$ENDIF}
  Application.Initialize;
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.
