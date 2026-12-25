unit CWS.Help.Vcl.Reg;

{ Design-time registration of the CWSHelp VCL components. }

interface

procedure Register;

implementation

// Palette icons, the same for VCL and FMX (written by Source\Design\Res\MakeIcons.ps1)
{$R '..\Design\Res\CWS.Help.Palette.dcr'}

uses
  System.SysUtils, System.Classes, System.UITypes, Vcl.Controls, Vcl.Dialogs,
  DesignIntf, DesignEditors, ToolsAPI, CWS.Help.Core.Content,
  CWS.Help.Vcl.Viewer, CWS.Help.Vcl.Container, CWS.Help.Vcl.HelpForm;

type
  /// <summary>Adds the Core units with the types of the event parameters to the
  /// uses clause of the form unit.</summary>
  TCWSHelpSelectionEditor = class(TSelectionEditor)
  public
    procedure RequiresUnits(Proc: TGetStrProc); override;
  end;

{$I '..\Design\CWS.Help.DesignEditors.inc'}

procedure TCWSHelpSelectionEditor.RequiresUnits(Proc: TGetStrProc);
begin
  inherited;
  Proc('CWS.Help.Core.Document');
  Proc('CWS.Help.Core.Viewer');
end;

procedure Register;
begin
  // The manager is a plain TComponent: without a group its name would clash with
  // the manager of the FMX package. Must be done before RegisterComponents.
  GroupDescendentsWith(TCWSHelpManager, TControl);
  RegisterComponents('CWS Help', [TCWSHelpViewer, TCWSHelpContainer, TCWSHelpManager]);
  RegisterSelectionEditor(TCWSHelpViewer, TCWSHelpSelectionEditor);
  RegisterSelectionEditor(TCWSHelpContainer, TCWSHelpSelectionEditor);
  RegisterHelpEditors;
end;

initialization
  CWSHelpRegisterDesignFolder(ProjectFolder);

finalization
  CWSHelpUnregisterDesignFolder(ProjectFolder);

end.
