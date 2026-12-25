unit CWS.Help.Vcl.Reg;

{ Design-time registration of the CWSHelp VCL components. }

interface

procedure Register;

implementation

// Palette icons, the same for VCL and FMX (written by Source\Design\Res\MakeIcons.ps1)
{$R '..\Design\Res\CWS.Help.Palette.dcr'}

uses
  System.Classes, DesignIntf, DesignEditors, Vcl.Controls,
  CWS.Help.Vcl.Viewer, CWS.Help.Vcl.Container, CWS.Help.Vcl.HelpForm;

type
  /// <summary>Adds the Core units with the types of the event parameters to the
  /// uses clause of the form unit.</summary>
  TCWSHelpSelectionEditor = class(TSelectionEditor)
  public
    procedure RequiresUnits(Proc: TGetStrProc); override;
  end;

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
end;

end.
