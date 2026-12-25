program VclDemo;

uses
  Vcl.Forms,
  CWS.Help.Core.Types in '..\..\Source\Core\CWS.Help.Core.Types.pas',
  CWS.Help.Core.Document in '..\..\Source\Core\CWS.Help.Core.Document.pas',
  CWS.Help.Core.InlineParser in '..\..\Source\Core\CWS.Help.Core.InlineParser.pas',
  CWS.Help.Core.Parser in '..\..\Source\Core\CWS.Help.Core.Parser.pas',
  CWS.Help.Core.Style in '..\..\Source\Core\CWS.Help.Core.Style.pas',
  CWS.Help.Core.Viewer in '..\..\Source\Core\CWS.Help.Core.Viewer.pas',
  CWS.Help.Core.Canvas in '..\..\Source\Core\CWS.Help.Core.Canvas.pas',
  CWS.Help.Core.Layout.Types in '..\..\Source\Core\CWS.Help.Core.Layout.Types.pas',
  CWS.Help.Core.InlineLayout in '..\..\Source\Core\CWS.Help.Core.InlineLayout.pas',
  CWS.Help.Core.Layout in '..\..\Source\Core\CWS.Help.Core.Layout.pas',
  CWS.Help.Core.Highlight in '..\..\Source\Core\CWS.Help.Core.Highlight.pas',
  CWS.Help.Core.Content in '..\..\Source\Core\CWS.Help.Core.Content.pas',
  CWS.Help.Core.Project in '..\..\Source\Core\CWS.Help.Core.Project.pas',
  CWS.Help.Core.Search in '..\..\Source\Core\CWS.Help.Core.Search.pas',
  CWS.Help.Core.HelpSystem in '..\..\Source\Core\CWS.Help.Core.HelpSystem.pas',
  CWS.Help.Core.Texts in '..\..\Source\Core\CWS.Help.Core.Texts.pas',
  CWS.Help.Vcl.Canvas in '..\..\Source\Vcl\CWS.Help.Vcl.Canvas.pas',
  CWS.Help.Vcl.Skin in '..\..\Source\Vcl\CWS.Help.Vcl.Skin.pas',
  CWS.Help.Vcl.Chrome in '..\..\Source\Vcl\CWS.Help.Vcl.Chrome.pas',
  CWS.Help.Vcl.EditMenu in '..\..\Source\Vcl\CWS.Help.Vcl.EditMenu.pas',
  CWS.Help.Vcl.Viewer in '..\..\Source\Vcl\CWS.Help.Vcl.Viewer.pas',
  CWS.Help.Vcl.Container in '..\..\Source\Vcl\CWS.Help.Vcl.Container.pas',
  CWS.Help.Vcl.HelpForm in '..\..\Source\Vcl\CWS.Help.Vcl.HelpForm.pas',
  CWS.Help.Demo.TreeOptions in '..\CWS.Help.Demo.TreeOptions.pas',
  DemoMain in 'DemoMain.pas' {MainForm};

{$R 'VclDemo.res'}

begin
{$IFDEF DEBUG}
  ReportMemoryLeaksOnShutdown := True;
{$ENDIF}
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.
