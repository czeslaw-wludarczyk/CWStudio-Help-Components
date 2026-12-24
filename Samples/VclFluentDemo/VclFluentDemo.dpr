program VclFluentDemo;

uses
  Vcl.Forms,
  CWS.Help.Demo.TreeOptions in '..\CWS.Help.Demo.TreeOptions.pas',
  VclFluentDemo.Main in 'VclFluentDemo.Main.pas' {MainForm};

{$R 'VclFluentDemo.res'}

begin
  {$IFDEF DEBUG}
  ReportMemoryLeaksOnShutdown := True;
  {$ENDIF}
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.
