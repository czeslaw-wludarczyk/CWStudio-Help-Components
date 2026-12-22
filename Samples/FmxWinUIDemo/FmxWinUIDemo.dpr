program FmxWinUIDemo;

uses
  System.StartUpCopy,
  FMX.Forms,
  FmxWinUIDemo.Main in 'FmxWinUIDemo.Main.pas' {MainForm};

begin
  {$IFDEF DEBUG}
  ReportMemoryLeaksOnShutdown := True;
  {$ENDIF}
  Application.Initialize;
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.
