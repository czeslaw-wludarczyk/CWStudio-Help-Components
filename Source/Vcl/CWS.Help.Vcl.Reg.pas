unit CWS.Help.Vcl.Reg;

{ Design-time registration of the CWSHelp VCL components. }

interface

procedure Register;

implementation

uses
  System.Classes,
  CWS.Help.Vcl.Viewer, CWS.Help.Vcl.Container, CWS.Help.Vcl.HelpForm;

procedure Register;
begin
  RegisterComponents('CWS Help', [TCWSHelpViewer, TCWSHelpContainer, TCWSHelpManager]);
end;

end.
