unit CWS.HelpEditor.LinkDialog;

{ Dialog that picks a topic, and optionally one of its headings, for a link. }

interface

uses
  System.Classes, System.UITypes, System.Generics.Collections,
  FMX.Types, FMX.Controls, FMX.Forms,
  CWSFMX.WinUI.DialogForm, CWSFMX.WinUI.ContentDialog, CWSFMX.WinUI.TextBox,
  CWSFMX.WinUI.ListView, CWSFMX.WinUI.ComboBox,
  CWS.Help.Core.Project, CWS.HelpEditor.Model;

type
  TLinkDialog = class(TCWSFMXDialogForm)
    EditFilter: TCWSFMXTextBox;
    ListTopics: TCWSFMXListView;
    ComboHeading: TCWSFMXComboBox;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure EditFilterChange(Sender: TObject);
    procedure EditFilterKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    procedure ListTopicsSelectionChanged(Sender: TObject);
    procedure ListTopicsDblClick(Sender: TObject);
  private
    FModel: TCWSHelpEditorModel;
    FShown: TList<TCWSHelpTopic>;
    FHeadings: TStringList;
    procedure FillTopics;
    procedure FillHeadings;
    function SelectedTopic: TCWSHelpTopic;
  public
    /// <summary>False = cancelled. ATarget is "topic:id" or "topic:id#anchor".</summary>
    class function Pick(AForm: TCommonCustomForm; AModel: TCWSHelpEditorModel;
      out ACaption, ATarget: string): Boolean;
  end;

implementation

{$R *.fmx}

uses
  System.SysUtils, System.Math,
  CWS.Help.Fmx.WinUI.EditMenu, CWS.HelpEditor.Dialogs;

class function TLinkDialog.Pick(AForm: TCommonCustomForm; AModel: TCWSHelpEditorModel;
  out ACaption, ATarget: string): Boolean;
var
  LForm: TLinkDialog;
  LTopic: TCWSHelpTopic;
begin
  LForm := TLinkDialog.Create(nil);
  try
    LForm.FModel := AModel;
    LForm.FillTopics;
    Result := CWSHelpExecute(AForm, LForm) and (LForm.SelectedTopic <> nil);
    if not Result then
      Exit;
    LTopic := LForm.SelectedTopic;
    ACaption := LTopic.Title;
    ATarget := 'topic:' + LTopic.Id;
    if LForm.ComboHeading.ItemIndex > 0 then
    begin
      ACaption := LForm.FHeadings.ValueFromIndex[LForm.ComboHeading.ItemIndex - 1];
      ATarget := ATarget + '#' + LForm.FHeadings.Names[LForm.ComboHeading.ItemIndex - 1];
    end;
  finally
    LForm.Free;
  end;
end;

procedure TLinkDialog.FormCreate(Sender: TObject);
begin
  FShown := TList<TCWSHelpTopic>.Create;
  FHeadings := TStringList.Create;
  TCWSHelpEditMenu.Attach(Self);
end;

procedure TLinkDialog.FormDestroy(Sender: TObject);
begin
  FHeadings.Free;
  FShown.Free;
end;

procedure TLinkDialog.FillTopics;
var
  LIndex: Integer;
  LTopic: TCWSHelpTopic;
  LFilter, LIndent: string;
begin
  LFilter := string(EditFilter.Text).Trim.ToLower;
  FShown.Clear;
  ListTopics.Items.BeginUpdate;
  try
    ListTopics.Items.Clear;
    for LIndex := 0 to FModel.Project.TopicCount - 1 do
    begin
      LTopic := FModel.Project[LIndex];
      if not LTopic.HasContent or (LTopic.Id = '') or ((LFilter <> '') and
        not LTopic.Title.ToLower.Contains(LFilter) and
        not LTopic.Id.ToLower.Contains(LFilter)) then
        Continue;
      LIndent := '';
      if LFilter = '' then
        LIndent := StringOfChar(#$2003, LTopic.Level * 2);
      ListTopics.Items.Add(Format('%s%s  (%s)', [LIndent, LTopic.Title, LTopic.Id]));
      FShown.Add(LTopic);
    end;
  finally
    ListTopics.Items.EndUpdate;
  end;
  ListTopics.SelectedIndex := Min(0, FShown.Count - 1);
  FillHeadings;
end;

procedure TLinkDialog.FillHeadings;
var
  LIndex: Integer;
begin
  FHeadings.Clear;
  if SelectedTopic <> nil then
    FModel.ListHeadings(SelectedTopic, FHeadings);
  ComboHeading.Items.BeginUpdate;
  try
    ComboHeading.Items.Clear;
    ComboHeading.Items.Add('(top of the topic)');
    for LIndex := 0 to FHeadings.Count - 1 do
      ComboHeading.Items.Add(FHeadings.ValueFromIndex[LIndex]);
  finally
    ComboHeading.Items.EndUpdate;
  end;
  ComboHeading.ItemIndex := 0;
  IsPrimaryButtonEnabled := SelectedTopic <> nil;
end;

function TLinkDialog.SelectedTopic: TCWSHelpTopic;
begin
  if InRange(ListTopics.SelectedIndex, 0, FShown.Count - 1) then
    Result := FShown[ListTopics.SelectedIndex]
  else
    Result := nil;
end;

procedure TLinkDialog.EditFilterChange(Sender: TObject);
begin
  if FModel <> nil then
    FillTopics;
end;

procedure TLinkDialog.EditFilterKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  if (Key = vkUp) or (Key = vkDown) then
  begin
    ListTopics.SelectedIndex := EnsureRange(ListTopics.SelectedIndex +
      IfThen(Key = vkUp, -1, 1), Min(0, FShown.Count - 1), FShown.Count - 1);
    ListTopics.ScrollIntoView(ListTopics.SelectedIndex);
    Key := 0;
  end;
end;

procedure TLinkDialog.ListTopicsSelectionChanged(Sender: TObject);
begin
  if FModel <> nil then
    FillHeadings;
end;

procedure TLinkDialog.ListTopicsDblClick(Sender: TObject);
begin
  if SelectedTopic <> nil then
    InvokeButton(cdbPrimary);
end;

end.
