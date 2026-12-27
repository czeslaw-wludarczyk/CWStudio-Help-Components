unit CWS.Help.Fmx.Reg;

{ Design-time registration of the FMX CWSHelp components. }

interface

procedure Register;

implementation

// Palette icons and the logo of the package, the same for VCL and FMX (written by Source\Design\Res\MakeIcons.ps1)
{$R '..\Design\Res\CWS.Help.Palette.dcr'}

uses
  System.SysUtils, System.Classes, System.UITypes, FMX.Types, Vcl.Graphics, Vcl.Dialogs,
  DesignIntf, DesignEditors, ToolsAPI, CWS.Help.Core.Content,
  CWS.Help.Fmx.Viewer, CWS.Help.Fmx.Container, CWS.Help.Fmx.HelpForm;

type
  /// <summary>Adds the Core units with the types of the event parameters to the
  /// uses clause of the form unit.</summary>
  TCWSHelpSelectionEditor = class(TSelectionEditor)
  public
    procedure RequiresUnits(Proc: TGetStrProc); override;
  end;

{$I '..\Design\CWS.Help.DesignEditors.inc'}

const
  CWSHelpPluginCaption = 'CWStudio Help FMX Components';
  CWSHelpPluginDescription = 'Help viewer and help system with Markdown topics for FMX applications.';

{$I '..\Design\CWS.Help.SplashScreen.inc'}

procedure TCWSHelpSelectionEditor.RequiresUnits(Proc: TGetStrProc);
begin
  inherited;
  Proc('CWS.Help.Core.Document');
  Proc('CWS.Help.Core.Viewer');
end;

procedure Register;
begin
  // Show these classes only in the FMX designer (a VCL package registers
  // same-named classes grouped with the VCL TControl). The groups must be set
  // before RegisterComponents, which rejects a class name already used in a group.
  GroupDescendentsWith(TCWSHelpViewer, TFmxObject);
  GroupDescendentsWith(TCWSHelpContainer, TFmxObject);
  GroupDescendentsWith(TCWSHelpManager, TFmxObject);
  RegisterComponents('CWS Help', [TCWSHelpViewer, TCWSHelpContainer, TCWSHelpManager]);
  RegisterSelectionEditor(TCWSHelpViewer, TCWSHelpSelectionEditor);
  RegisterSelectionEditor(TCWSHelpContainer, TCWSHelpSelectionEditor);
  RegisterHelpEditors;
end;

initialization
  RegisterSplashScreen;
  RegisterAboutBox;
  CWSHelpRegisterDesignFolder(ProjectFolder);

finalization
  UnregisterAboutBox;
  CWSHelpUnregisterDesignFolder(ProjectFolder);

end.
