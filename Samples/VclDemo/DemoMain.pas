unit DemoMain;

{ CWSHelp VCL demo: container with contents tree + full-text search, code
  highlighting, dark / light style, content from a folder or from a zip and
  F1 context help through TCWSHelpManager.

  Command line (all optional, used for automated checks; the FMX demo has the
  same switches except the ones marked "VCL only"):
    -topic=<ref[#anchor]>  open a topic
    -find=<text>           find text in the current topic
    -scroll=<n>            scroll to n logical pixels
    -zoom=<percent>        zoom of the viewer
    -tree=<name>:<value>,...
    -treelater=<...>       options of the contents tree, from the start and at
                           run time (see CWS.Help.Demo.TreeOptions)
    -search=<text>         open the Search tab and run the query
    -open=<n>              open search result n (0-based)
    -helpsearch=<text>     open the help window on the Search tab
    -dark                  start with the dark style sheet
    -zip                   use Samples\HelpPack.zip
    -f1=<n | name>         focus the control with HelpContext n (or with that
                           name) and press the real F1 key
    -autoclose=<ms>        close the demo after that time
    -gdi                   force the GDI render mode (VCL only)
    -appctx=<n>            call Application.HelpContext(n) (VCL only) }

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
    FScriptTimer: TTimer;
    FHelp: TCWSHelpContainer;
    FManager: TCWSHelpManager;
    FContentFolder: string;
    function FindSamplesFolder(const ARelative, AProbe: string): string;
    procedure LoadHelp(const APath: string);
    procedure HelpAppLink(Sender: TObject; const AAction: string; AParams: TStrings);
    procedure HelpTopicChange(Sender: TObject; const ATopic: string);
    procedure ScriptTick(Sender: TObject);
    function SwitchValue(const AName: string; out AValue: string): Boolean;
    function FindF1Control(const AValue: string): TWinControl;
    procedure PressF1(const AValue: string);
    procedure ApplyCommandLine;
    procedure RunCommandLineActions;
    procedure UpdateEngineLabel;
  end;

var
  MainForm: TMainForm;

implementation

{$R *.dfm}

uses
  System.IOUtils, Winapi.Windows, Winapi.Messages, Vcl.Dialogs, CWS.Help.Core.Project,
  CWS.Help.Demo.TreeOptions;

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
  ApplyTreeSwitches(FHelp.TreeOptions, TTimer.Create(Self));
  FManager.TreeOptions := FHelp.TreeOptions;
  LoadHelp(FContentFolder);
  CheckZip.Enabled := FindSamplesFolder('Samples\HelpPack.zip', '') <> '';
  ApplyCommandLine;
  UpdateEngineLabel;
end;

procedure TMainForm.FormShow(Sender: TObject);
begin
  if FScriptTimer = nil then
  begin
    // a timer, not TThread.ForceQueue: its wake-up can get lost in an idle application
    FScriptTimer := TTimer.Create(Self);
    FScriptTimer.Interval := 50;
    FScriptTimer.OnTimer := ScriptTick;
  end;
end;

/// First tick: switches that need the visible form; second tick: -autoclose.
procedure TMainForm.ScriptTick(Sender: TObject);
var
  LValue: string;
  LDelay: Integer;
begin
  FScriptTimer.Enabled := False;
  if FScriptTimer.Tag = 0 then
  begin
    FScriptTimer.Tag := 1;
    RunCommandLineActions;
    if SwitchValue('autoclose', LValue) then
    begin
      LDelay := StrToIntDef(LValue, 0);
      if LDelay > 0 then
      begin
        FScriptTimer.Interval := LDelay;
        FScriptTimer.Enabled := True;
      end;
    end;
  end
  else
    Close;
end;

function TMainForm.SwitchValue(const AName: string; out AValue: string): Boolean;
var
  LIndex: Integer;
  LArg: string;
begin
  AValue := '';
  for LIndex := 1 to ParamCount do
  begin
    LArg := ParamStr(LIndex);
    if SameText(LArg, '-' + AName) then
      Exit(True);
    if LArg.StartsWith('-' + AName + '=', True) then
    begin
      AValue := LArg.Substring(AName.Length + 2);
      Exit(True);
    end;
  end;
  Result := False;
end;

procedure TMainForm.ApplyCommandLine;
var
  LValue: string;
begin
  if SwitchValue('dark', LValue) then
    CheckDark.Checked := True;
  if SwitchValue('zip', LValue) and CheckZip.Enabled then
    CheckZip.Checked := True;
  if SwitchValue('gdi', LValue) then
  begin
    ComboRender.ItemIndex := 2;
    ComboRenderChange(nil);
  end;
  if SwitchValue('zoom', LValue) then
  begin
    FHelp.Viewer.Zoom := StrToIntDef(LValue, 100);
    ComboZoom.ItemIndex := ComboZoom.Items.IndexOf(IntToStr(FHelp.Viewer.Zoom) + '%');
  end;
  if SwitchValue('topic', LValue) then
    FHelp.GoTopic(LValue);
  if SwitchValue('find', LValue) then
    FHelp.Viewer.FindText(LValue);
  if SwitchValue('scroll', LValue) then
    FHelp.Viewer.ScrollTo(0, StrToIntDef(LValue, 0));
end;

/// Switches that need the visible form.
procedure TMainForm.RunCommandLineActions;
var
  LValue: string;
begin
  if SwitchValue('search', LValue) then
    FHelp.ShowSearchTab(LValue);
  if SwitchValue('open', LValue) then
    FHelp.OpenSearchResult(StrToIntDef(LValue, 0));
  if SwitchValue('helpsearch', LValue) then
    FManager.ShowSearch(LValue);
  if SwitchValue('appctx', LValue) then
    Application.HelpContext(StrToIntDef(LValue, 0));
  if SwitchValue('f1', LValue) then
    PressF1(LValue);
end;

function TMainForm.FindF1Control(const AValue: string): TWinControl;
var
  LIndex, LContext: Integer;
begin
  if TryStrToInt(AValue, LContext) and (LContext <> 0) then
  begin
    for LIndex := 0 to ComponentCount - 1 do
      if (Components[LIndex] is TWinControl) and
        (TWinControl(Components[LIndex]).HelpContext = LContext) then
        Exit(TWinControl(Components[LIndex]));
  end
  else if FindComponent(AValue) is TWinControl then
    Exit(TWinControl(FindComponent(AValue)));
  Result := nil;
end;

procedure TMainForm.PressF1(const AValue: string);
var
  LControl: TWinControl;
begin
  LControl := FindF1Control(AValue);
  if (LControl = nil) or not LControl.CanFocus then
    Exit;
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
    // another application is in front: never send it the key
    Caption := Caption + ' (F1 simulated)';
    FManager.ShowHelpFor(LControl);
  end;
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
    FManager.StylePreset := hspDark;
  end
  else
  begin
    FHelp.Viewer.StyleSheet.LoadPreset(hspLight);
    FManager.StylePreset := hspLight;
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
