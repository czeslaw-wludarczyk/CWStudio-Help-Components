program FmxDemo;

uses
  System.StartUpCopy,
  FMX.Forms,
  CWS.Help.Demo.TreeOptions in '..\CWS.Help.Demo.TreeOptions.pas',
  FmxDemo.Main in 'FmxDemo.Main.pas' {MainForm};


begin
  {$IFDEF DEBUG}
  ReportMemoryLeaksOnShutdown := True;
  {$ENDIF}
  Application.Initialize;
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.
