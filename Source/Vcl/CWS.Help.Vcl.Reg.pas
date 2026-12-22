unit CWS.Help.Vcl.Reg;

{ Design-time registration of the CWSHelp VCL components. }

interface

procedure Register;

implementation

uses
  System.Classes, DesignIntf, DesignEditors,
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
  RegisterComponents('CWS Help', [TCWSHelpViewer, TCWSHelpContainer, TCWSHelpManager]);
  RegisterSelectionEditor(TCWSHelpViewer, TCWSHelpSelectionEditor);
  RegisterSelectionEditor(TCWSHelpContainer, TCWSHelpSelectionEditor);
end;

end.
