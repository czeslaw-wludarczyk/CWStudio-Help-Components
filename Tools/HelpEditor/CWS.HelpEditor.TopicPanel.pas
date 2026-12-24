unit CWS.HelpEditor.TopicPanel;

{ Input fields for the properties of a topic. The frame does not know the
  project: the form loads a TCWSHelpTopicData, gets the edited one back and
  reports a problem with ShowProblem. }

interface

uses
  System.Classes, System.UITypes, FMX.Types, FMX.Controls, FMX.Forms, FMX.StdCtrls,
  CWSFMX.WinUI.TextBlock, CWSFMX.WinUI.TextBox, CWSFMX.WinUI.Memo, CWSFMX.WinUI.CheckBox,
  CWSFMX.WinUI.Button,
  CWS.HelpEditor.Model;

type
  TTopicPanel = class(TFrame)
    LabelTitle: TCWSFMXTextBlock;
    LabelId: TCWSFMXTextBlock;
    LabelFile: TCWSFMXTextBlock;
    LabelContexts: TCWSFMXTextBlock;
    LabelKeywords: TCWSFMXTextBlock;
    EditTitle: TCWSFMXTextBox;
    EditId: TCWSFMXTextBox;
    EditFile: TCWSFMXTextBox;
    EditContexts: TCWSFMXTextBox;
    MemoKeywords: TCWSFMXMemo;
    CheckHome: TCWSFMXCheckBox;
    ButtonApply: TCWSFMXButton;
    ButtonRevert: TCWSFMXButton;
    procedure FieldChange(Sender: TObject);
    procedure FieldKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    procedure ButtonApplyClick(Sender: TObject);
    procedure ButtonRevertClick(Sender: TObject);
  private
    FData: TCWSHelpTopicData;
    FLoading: Boolean;
    FProblem: string;
    FOnApply: TNotifyEvent;
    FOnProblem: TNotifyEvent;
    function GetModified: Boolean;
    procedure SetProblem(const AValue: string);
    procedure UpdateButtons;
  public
    procedure Load(const AData: TCWSHelpTopicData);
    /// <summary>Empty, disabled fields.</summary>
    procedure Clear;
    procedure Revert;
    /// <summary>The fields as they are now.</summary>
    function Data: TCWSHelpTopicData;
    /// <summary>Shows AMessage and moves the focus to the field.</summary>
    procedure ShowProblem(AField: TCWSHelpTopicField; const AMessage: string);
    /// <summary>The fields differ from the loaded data.</summary>
    property Modified: Boolean read GetModified;
    property OnApply: TNotifyEvent read FOnApply write FOnApply;
    /// <summary>What is wrong with the input; '' = nothing. Shown by the form.</summary>
    property Problem: string read FProblem;
    property OnProblem: TNotifyEvent read FOnProblem write FOnProblem;
  end;

implementation

{$R *.fmx}

uses
  System.SysUtils;

function TTopicPanel.Data: TCWSHelpTopicData;
begin
  Result.Title := EditTitle.Text;
  Result.Id := EditId.Text;
  Result.FileName := EditFile.Text;
  Result.Contexts := EditContexts.Text;
  Result.Keywords := MemoKeywords.Text.TrimRight([#13, #10]);
  Result.IsHome := CheckHome.Checked;
end;

function TTopicPanel.GetModified: Boolean;
var
  LData: TCWSHelpTopicData;
begin
  LData := Data;
  Result := Enabled and ((LData.Title <> FData.Title) or (LData.Id <> FData.Id) or
    (LData.FileName <> FData.FileName) or (LData.Contexts <> FData.Contexts) or
    (LData.Keywords <> FData.Keywords) or (LData.IsHome <> FData.IsHome));
end;

procedure TTopicPanel.Load(const AData: TCWSHelpTopicData);
begin
  FLoading := True;
  try
    FData := AData;
    EditTitle.Text := AData.Title;
    EditId.Text := AData.Id;
    EditFile.Text := AData.FileName;
    EditContexts.Text := AData.Contexts;
    MemoKeywords.Text := AData.Keywords;
    CheckHome.Checked := AData.IsHome;
    // another topic has to be made the home topic; a group cannot be one
    CheckHome.Enabled := not AData.IsHome and (AData.FileName <> '');
    Enabled := True;
  finally
    FLoading := False;
  end;
  SetProblem('');
  UpdateButtons;
end;

procedure TTopicPanel.Clear;
begin
  Load(Default(TCWSHelpTopicData));
  Enabled := False;
end;

procedure TTopicPanel.Revert;
begin
  Load(FData);
end;

procedure TTopicPanel.SetProblem(const AValue: string);
begin
  if FProblem = AValue then
    Exit;
  FProblem := AValue;
  if Assigned(FOnProblem) then
    FOnProblem(Self);
end;

procedure TTopicPanel.UpdateButtons;
begin
  ButtonApply.Enabled := Modified;
  ButtonRevert.Enabled := ButtonApply.Enabled;
end;

procedure TTopicPanel.ShowProblem(AField: TCWSHelpTopicField; const AMessage: string);
begin
  SetProblem(AMessage);
  case AField of
    htfId: EditId.SetFocus;
    htfFile: EditFile.SetFocus;
    htfContexts: EditContexts.SetFocus;
    htfKeywords: MemoKeywords.SetFocus;
  else
    EditTitle.SetFocus;
  end;
end;

procedure TTopicPanel.FieldChange(Sender: TObject);
begin
  if FLoading then
    Exit;
  SetProblem('');
  UpdateButtons;
end;

procedure TTopicPanel.FieldKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  if Key = vkReturn then
    ButtonApplyClick(Sender)
  else if Key = vkEscape then
    Revert
  else
    Exit;
  Key := 0;
  KeyChar := #0;
end;

procedure TTopicPanel.ButtonApplyClick(Sender: TObject);
begin
  if Assigned(FOnApply) then
    FOnApply(Self);
end;

procedure TTopicPanel.ButtonRevertClick(Sender: TObject);
begin
  Revert;
end;

end.
