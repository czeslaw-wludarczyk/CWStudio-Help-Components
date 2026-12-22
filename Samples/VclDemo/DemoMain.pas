unit DemoMain;

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ExtCtrls,
  CWS.Help.Core.Style, CWS.Help.Vcl.Canvas, CWS.Help.Vcl.Container, CWS.Help.Vcl.HelpForm;

type
  TMainForm = class(TForm)
    PanelOptions: TPanel;
    LabelRender: TLabel;
    LabelZoom: TLabel;
    CheckDark: TCheckBox;
    CheckWrap: TCheckBox;
    CheckHighlight: TCheckBox;
    ComboRender: TComboBox;
    CheckOutline: TCheckBox;
    ComboZoom: TComboBox;
    LabelEngine: TLabel;
    CheckZip: TCheckBox;
    PanelF1: TPanel;
    LabelF1: TLabel;
    EditStart: TEdit;
    ButtonInstall: TButton;
    CheckFeature: TCheckBox;
    ButtonHelp: TButton;
    ButtonSearch: TButton;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure CheckDarkClick(Sender: TObject);
    procedure CheckWrapClick(Sender: TObject);
    procedure CheckHighlightClick(Sender: TObject);
    procedure ComboRenderChange(Sender: TObject);
    procedure CheckOutlineClick(Sender: TObject);
    procedure ComboZoomChange(Sender: TObject);
    procedure CheckZipClick(Sender: TObject);
    procedure ButtonHelpClick(Sender: TObject);
    procedure ButtonSearchClick(Sender: TObject);
  private
    FHelp: TCWSHelpContainer;
    FManager: TCWSHelpManager;
    FContentFolder: string;
    function FindSamplesFolder(const ARelative, AProbe: string): string;
    procedure LoadHelp(const APath: string);
    procedure HelpAppLink(Sender: TObject; const AAction: string; AParams: TStrings);
    procedure HelpTopicChange(Sender: TObject; const ATopic: string);
    procedure ApplyCommandLine;
    procedure RunCommandLineActions;
    procedure UpdateEngineLabel;
  end;

var
  MainForm: TMainForm;

implementation

{$R *.dfm}

uses
  System.IOUtils, Winapi.Windows, Winapi.Messages, Vcl.Dialogs, CWS.Help.Core.Project;

function TMainForm.FindSamplesFolder(const ARelative, AProbe: string): string;
var
  LDir, LParent: string;
begin
  LDir := ExtractFilePath(ParamStr(0));
  repeat
    Result := TPath.Combine(LDir, ARelative);
    if TFile.Exists(TPath.Combine(Result, AProbe)) or
      ((AProbe = '') and TFile.Exists(Result)) then
      Exit;
    LParent := ExtractFilePath(ExcludeTrailingPathDelimiter(LDir));
    if (LParent = LDir) or (LParent = '') then
      Break;
    LDir := LParent;
  until False;
  Result := '';
end;

procedure TMainForm.LoadHelp(const APath: string);
var
  LProject: TCWSHelpProject;
  LFile: string;
begin
  // the container only references the manager's project: detach it first
  FHelp.Project := nil;
  FManager.Active := False;
  FManager.ContentPath := APath;
  FManager.Active := True;
  LProject := FManager.Project;
  // a topic that is not listed in help.json: added at run time
  LFile := 'vcl-code.md';
  if (LProject <> nil) and LProject.Source.Exists(LFile) and (LProject.FindTopic('vcl-code') = nil) then
  begin
    LProject.AddRoot('vcl-code', LFile, 'Code highlighting (VCL)');
    LProject.Reindex;
  end;
  FHelp.Project := LProject;
end;

procedure TMainForm.FormCreate(Sender: TObject);
begin
  FContentFolder := FindSamplesFolder('Samples\Content', 'index.md');
  if FContentFolder = '' then
    FContentFolder := FindSamplesFolder('Content', 'index.md');
  FManager := TCWSHelpManager.Create(Self);
  FManager.FormCaption := 'CWSHelp demo - help (F1)';
  FHelp := TCWSHelpContainer.Create(Self);
  FHelp.Parent := Self;
  FHelp.Align := alClient;
  FHelp.OnAppLink := HelpAppLink;
  FHelp.OnTopicChange := HelpTopicChange;
  LoadHelp(FContentFolder);
  ApplyCommandLine;
  UpdateEngineLabel;
end;

procedure TMainForm.FormShow(Sender: TObject);
begin
  TThread.ForceQueue(nil, RunCommandLineActions);
end;

procedure TMainForm.ApplyCommandLine;
var
  LIndex: Integer;
  LParam: string;
begin
  for LIndex := 1 to ParamCount do
  begin
    LParam := ParamStr(LIndex);
    if SameText(LParam, '-dark') then
    begin
      CheckDark.Checked := True;
      FManager.StyleSheet := hfsDark;
    end
    else if SameText(LParam, '-zip') then
      CheckZip.Checked := True
    else if SameText(LParam, '-gdi') then
    begin
      ComboRender.ItemIndex := 2;
      ComboRenderChange(nil);
    end
    else if LParam.StartsWith('-topic=', True) then
      FHelp.GoTopic(Copy(LParam, 8, MaxInt))
    else if LParam.StartsWith('-find=', True) then
      FHelp.Viewer.FindText(Copy(LParam, 7, MaxInt))
    else if LParam.StartsWith('-scroll=', True) then
      FHelp.Viewer.ScrollTo(0, StrToIntDef(Copy(LParam, 9, MaxInt), 0))
    else if LParam.StartsWith('-zoom=', True) then
      FHelp.Viewer.Zoom := StrToIntDef(Copy(LParam, 7, MaxInt), 100);
  end;
end;

/// Test switches: -search=text (search tab of the embedded help), -open=N (open
/// result N), -f1=ctx (focus the control with that HelpContext and press F1),
/// -helpsearch=text (help window, Search tab), -quit=ms (close after a delay).
procedure TMainForm.RunCommandLineActions;
var
  LIndex, LContext: Integer;
  LParam: string;
  LControl: TWinControl;
  LQuit: Integer;
begin
  LQuit := 0;
  for LIndex := 1 to ParamCount do
  begin
    LParam := ParamStr(LIndex);
    if LParam.StartsWith('-search=', True) then
      FHelp.ShowSearchTab(Copy(LParam, 9, MaxInt))
    else if LParam.StartsWith('-open=', True) then
      FHelp.OpenSearchResult(StrToIntDef(Copy(LParam, 7, MaxInt), 0))
    else if LParam.StartsWith('-helpsearch=', True) then
      FManager.ShowSearch(Copy(LParam, 13, MaxInt))
    else if LParam.StartsWith('-appctx=', True) then
      Application.HelpContext(StrToIntDef(Copy(LParam, 9, MaxInt), 0))
    else if LParam.StartsWith('-f1=', True) then
    begin
      LContext := StrToIntDef(Copy(LParam, 5, MaxInt), 0);
      LControl := nil;
      if LContext = EditStart.HelpContext then
        LControl := EditStart
      else if LContext = ButtonInstall.HelpContext then
        LControl := ButtonInstall
      else if LContext = CheckFeature.HelpContext then
        LControl := CheckFeature;
      if (LControl <> nil) and LControl.CanFocus then
      begin
        LControl.SetFocus;
        // the real path: F1 key -> WM_HELP -> TCustomForm.WMHelp -> Application.HelpContext
        SetForegroundWindow(Handle);
        if GetForegroundWindow = Handle then
        begin
          keybd_event(VK_F1, 0, 0, 0);
          keybd_event(VK_F1, 0, KEYEVENTF_KEYUP, 0);
        end
        else
        begin
          Caption := Caption + ' (F1 simulated)';
          Application.HelpContext(LContext);
        end;
      end;
    end
    else if LParam.StartsWith('-quit=', True) then
      LQuit := StrToIntDef(Copy(LParam, 7, MaxInt), 0);
  end;
  if LQuit > 0 then
    TThread.ForceQueue(nil,
      procedure
      begin
        Close;
      end, LQuit);
end;

procedure TMainForm.HelpAppLink(Sender: TObject; const AAction: string; AParams: TStrings);
begin
  ShowMessage('Application action: ' + AAction + sLineBreak + 'Parameters:' + sLineBreak +
    AParams.Text);
end;

procedure TMainForm.HelpTopicChange(Sender: TObject; const ATopic: string);
begin
  Caption := 'CWSHelp VCL demo - ' + ATopic;
end;

procedure TMainForm.UpdateEngineLabel;
begin
  if FHelp.Viewer.IsUsingGdi then
    LabelEngine.Caption := 'Engine: GDI'
  else
    LabelEngine.Caption := 'Engine: Direct2D';
end;

procedure TMainForm.CheckDarkClick(Sender: TObject);
begin
  if CheckDark.Checked then
  begin
    FHelp.Viewer.StyleSheet.LoadPreset(hspDark);
    FManager.StyleSheet := hfsDark;
  end
  else
  begin
    FHelp.Viewer.StyleSheet.LoadPreset(hspLight);
    FManager.StyleSheet := hfsLight;
  end;
end;

procedure TMainForm.CheckWrapClick(Sender: TObject);
begin
  FHelp.Viewer.WrapCodeBlocks := CheckWrap.Checked;
end;

procedure TMainForm.CheckHighlightClick(Sender: TObject);
begin
  FHelp.Viewer.HighlightCode := CheckHighlight.Checked;
end;

procedure TMainForm.ComboRenderChange(Sender: TObject);
begin
  FHelp.Viewer.RenderMode := TCWSHelpRenderMode(ComboRender.ItemIndex);
  UpdateEngineLabel;
end;

procedure TMainForm.CheckOutlineClick(Sender: TObject);
begin
  FHelp.ShowOutline := CheckOutline.Checked;
end;

procedure TMainForm.ComboZoomChange(Sender: TObject);
begin
  FHelp.Viewer.Zoom := StrToIntDef(StringReplace(ComboZoom.Text, '%', '', []), 100);
end;

procedure TMainForm.CheckZipClick(Sender: TObject);
var
  LZip: string;
begin
  if CheckZip.Checked then
  begin
    LZip := FindSamplesFolder('Samples\HelpPack.zip', '');
    if LZip = '' then
    begin
      ShowMessage('Samples\HelpPack.zip not found - run build.bat first.');
      CheckZip.Checked := False;
      Exit;
    end;
    LoadHelp(LZip);
  end
  else
    LoadHelp(FContentFolder);
end;

procedure TMainForm.ButtonHelpClick(Sender: TObject);
begin
  FManager.ShowHelp;
end;

procedure TMainForm.ButtonSearchClick(Sender: TObject);
begin
  FManager.ShowSearch;
end;

end.
