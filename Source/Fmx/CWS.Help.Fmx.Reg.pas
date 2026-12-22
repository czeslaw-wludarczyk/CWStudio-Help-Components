unit CWS.Help.Fmx.Reg;

{ Design-time registration of the FMX CWSHelp components. }

interface

procedure Register;

implementation

uses
  System.Classes, DesignIntf, FMX.Types,
  CWS.Help.Fmx.Viewer, CWS.Help.Fmx.Container, CWS.Help.Fmx.HelpForm;

procedure Register;
begin
  RegisterComponents('CWS Help', [TCWSHelpViewer, TCWSHelpContainer, TCWSHelpManager]);
  // Show these classes only in the FMX designer (a VCL package registers
  // same-named classes grouped with the VCL TControl).
  GroupDescendentsWith(TCWSHelpViewer, TFmxObject);
  GroupDescendentsWith(TCWSHelpContainer, TFmxObject);
  GroupDescendentsWith(TCWSHelpManager, TFmxObject);
end;

end.
