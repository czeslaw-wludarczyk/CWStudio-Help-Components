unit CWS.Help.Fmx.Reg;

{ Design-time registration of the FMX CWSHelp components. }

interface

procedure Register;

implementation

// Palette icons, the same for VCL and FMX (written by Source\Design\Res\MakeIcons.ps1)
{$R '..\Design\Res\CWS.Help.Palette.dcr'}

uses
  System.Classes, DesignIntf, DesignEditors, FMX.Types,
  CWS.Help.Fmx.Viewer, CWS.Help.Fmx.Container, CWS.Help.Fmx.HelpForm;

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
  // Show these classes only in the FMX designer (a VCL package registers
  // same-named classes grouped with the VCL TControl). The groups must be set
  // before RegisterComponents, which rejects a class name already used in a group.
  GroupDescendentsWith(TCWSHelpViewer, TFmxObject);
  GroupDescendentsWith(TCWSHelpContainer, TFmxObject);
  GroupDescendentsWith(TCWSHelpManager, TFmxObject);
  RegisterComponents('CWS Help', [TCWSHelpViewer, TCWSHelpContainer, TCWSHelpManager]);
  RegisterSelectionEditor(TCWSHelpViewer, TCWSHelpSelectionEditor);
  RegisterSelectionEditor(TCWSHelpContainer, TCWSHelpSelectionEditor);
end;

end.
