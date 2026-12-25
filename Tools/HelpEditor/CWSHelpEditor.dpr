program CWSHelpEditor;

{ Editor for CWSHelp projects (help.json + Markdown topics), made of the CWStudio
  FMX Components Library. Command line:

    CWSHelpEditor [folder or help.json] [switches]

    -topic=<id>        open that topic
    -check             run the check after opening
    -settings=<file>   use another settings file
    -light, -dark      theme (default: the Windows app mode)
    -scale=<percent>   scale the window (look on other monitors)
    -autoclose=<ms>    close after that time (automated runs) }

uses
  System.StartUpCopy,
  System.SysUtils,
  System.Math,
  Winapi.Windows,
  FMX.Forms,
  FMX.Platform.Win,
  CWS.HelpEditor.Buffer in 'CWS.HelpEditor.Buffer.pas',
  CWS.HelpEditor.Markdown in 'CWS.HelpEditor.Markdown.pas',
  CWS.HelpEditor.History in 'CWS.HelpEditor.History.pas',
  CWS.HelpEditor.Search in 'CWS.HelpEditor.Search.pas',
  CWS.HelpEditor.Links in 'CWS.HelpEditor.Links.pas',
  CWS.HelpEditor.Model in 'CWS.HelpEditor.Model.pas',
  CWS.HelpEditor.Settings in 'CWS.HelpEditor.Settings.pas',
  CWS.HelpEditor.Commands in 'CWS.HelpEditor.Commands.pas',
  CWS.HelpEditor.Dialogs in 'CWS.HelpEditor.Dialogs.pas',
  CWS.HelpEditor.Help in 'CWS.HelpEditor.Help.pas',
  CWS.HelpEditor.TextEditor in 'CWS.HelpEditor.TextEditor.pas',
  CWS.HelpEditor.Tree in 'CWS.HelpEditor.Tree.pas',
  CWS.HelpEditor.Splitter in 'CWS.HelpEditor.Splitter.pas',
  CWS.HelpEditor.FindBar in 'CWS.HelpEditor.FindBar.pas',
  CWS.HelpEditor.TopicPanel in 'CWS.HelpEditor.TopicPanel.pas' {TopicPanel: TFrame},
  CWS.HelpEditor.LinkDialog in 'CWS.HelpEditor.LinkDialog.pas' {LinkDialog},
  CWS.HelpEditor.Main in 'CWS.HelpEditor.Main.pas' {MainForm};

{$R 'CWSHelpEditor.res'}
// the built-in help, written by MakeHelp.ps1
{$R 'CWSHelpEditor.Help.res'}

procedure ApplyScale;
var
  LValue: string;
begin
  if FindCmdLineSwitch('scale', LValue, True, [clstValueAppended]) then
    TWinWindowHandle.SetForcedScale(GetDpiForSystem / 96 *
      EnsureRange(StrToIntDef(LValue.Replace('=', ''), 100), 50, 400) / 100);
end;

begin
{$IFDEF DEBUG}
  ReportMemoryLeaksOnShutdown := True;
{$ENDIF}
  Application.Initialize;
  Application.Title := 'CWSHelp editor';
  ApplyScale;
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.
