unit CWS.HelpEditor.Dialogs;

{ Questions, messages and input of the editor as WinUI content dialogs. The calls
  wait for the answer like message boxes; the window goes on painting meanwhile.
  A window shows one content dialog at a time: a call while another one is open
  answers "cancel" at once (see CWSHelpDialogOpen). }

interface

uses
  FMX.Forms, CWSFMX.WinUI.DialogForm, CWSFMX.WinUI.ContentDialog;

/// <summary>Shows up to three buttons; the last one is the harmless answer and is also
/// given by Escape. Returns the index of the button. Enter presses ADefault.</summary>
function CWSHelpAsk(AForm: TCommonCustomForm; const ATitle, AText: string;
  const AButtons: array of string; ADefault: Integer = 0): Integer;
procedure CWSHelpShowMessage(AForm: TCommonCustomForm; const ATitle, AText: string);
/// <summary>One line of text that is not empty; False = cancelled.</summary>
function CWSHelpInput(AForm: TCommonCustomForm; const ATitle, APrompt: string;
  var AValue: string): Boolean;
/// <summary>Shows a dialog form; True = its primary button.</summary>
function CWSHelpExecute(AForm: TCommonCustomForm; ADialog: TCWSFMXDialogForm): Boolean;
/// <summary>A dialog of this unit is open: commands and timers have to wait.</summary>
function CWSHelpDialogOpen: Boolean;

implementation

uses
  System.SysUtils, System.Classes, CWSFMX.WinUI.TextBox, CWS.Help.Fmx.WinUI.EditMenu;

var
  GOpen: Boolean;

type
  TInputDialog = class(TCWSFMXContentDialog)
  private
    FBox: TCWSFMXTextBox;
    procedure BoxChange(Sender: TObject);
    procedure Opened(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
  end;

function CWSHelpDialogOpen: Boolean;
begin
  Result := GOpen;
end;

function ShowDialog(AForm: TCommonCustomForm;
  ADialog: TCWSFMXContentDialog): TCWSFMXContentDialogResult;
begin
  if GOpen then
    Exit(cdrNone);
  GOpen := True;
  try
    Result := ADialog.ShowModal(AForm);
  finally
    GOpen := False;
  end;
end;

function CWSHelpAsk(AForm: TCommonCustomForm; const ATitle, AText: string;
  const AButtons: array of string; ADefault: Integer): Integer;
var
  LDialog: TCWSFMXContentDialog;
begin
  Assert(Length(AButtons) in [1..3]);
  LDialog := TCWSFMXContentDialog.Create(nil);
  try
    LDialog.Title := ATitle;
    LDialog.Content := AText;
    LDialog.CloseButtonText := AButtons[High(AButtons)];
    if Length(AButtons) > 1 then
      LDialog.PrimaryButtonText := AButtons[0];
    if Length(AButtons) > 2 then
      LDialog.SecondaryButtonText := AButtons[1];
    if ADefault = High(AButtons) then
      LDialog.DefaultButton := cdbClose
    else if ADefault = 0 then
      LDialog.DefaultButton := cdbPrimary
    else
      LDialog.DefaultButton := cdbSecondary;
    case ShowDialog(AForm, LDialog) of
      cdrPrimary: Result := 0;
      cdrSecondary: Result := 1;
    else
      Result := High(AButtons);
    end;
  finally
    LDialog.Free;
  end;
end;

procedure CWSHelpShowMessage(AForm: TCommonCustomForm; const ATitle, AText: string);
begin
  CWSHelpAsk(AForm, ATitle, AText, ['OK']);
end;

{ TInputDialog }

constructor TInputDialog.Create(AOwner: TComponent);
begin
  inherited;
  FBox := TCWSFMXTextBox.Create(Self);
  FBox.OnChangeTracking := BoxChange;
  ContentControl := FBox;
  TCWSHelpEditMenu.Attach(FBox);
  PrimaryButtonText := 'OK';
  CloseButtonText := 'Cancel';
  DefaultButton := cdbPrimary;
  OnOpened := Opened;
end;

procedure TInputDialog.BoxChange(Sender: TObject);
begin
  IsPrimaryButtonEnabled := string(FBox.Text).Trim <> '';
end;

procedure TInputDialog.Opened(Sender: TObject);
begin
  FBox.SelectAll;
end;

function CWSHelpInput(AForm: TCommonCustomForm; const ATitle, APrompt: string;
  var AValue: string): Boolean;
var
  LDialog: TInputDialog;
begin
  LDialog := TInputDialog.Create(nil);
  try
    LDialog.Title := ATitle;
    LDialog.FBox.Header := APrompt;
    LDialog.FBox.Text := AValue;
    LDialog.BoxChange(nil);
    Result := ShowDialog(AForm, LDialog) = cdrPrimary;
    if Result then
      AValue := LDialog.FBox.Text;
  finally
    LDialog.Free;
  end;
end;

function CWSHelpExecute(AForm: TCommonCustomForm; ADialog: TCWSFMXDialogForm): Boolean;
begin
  if GOpen then
    Exit(False);
  GOpen := True;
  try
    Result := ADialog.Execute(AForm) = cdrPrimary;
  finally
    GOpen := False;
  end;
end;

end.
