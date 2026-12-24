unit FmxDemo.Main;

{ CWSHelp FMX demo: container with contents tree + full-text search, code
  highlighting, dark / light chrome, content from a folder or from a zip and
  F1 context help through TCWSHelpManager.

  Command line (all optional, used for automated checks; the VCL demo has the
  same switches):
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
                           name) and press the real F1 key (Windows)
    -autoclose=<ms>        close the demo after that time }

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.StdCtrls, FMX.Dialogs, FMX.Layouts, FMX.Edit,
  CWS.Help.Core.Style, CWS.Help.Fmx.Container, CWS.Help.Fmx.HelpForm;

type
  TMainForm = class(TForm)
    TopBar: TToolBar;
    DarkCheck: TCheckBox;
    WrapCheck: TCheckBox;
    HighlightCheck: TCheckBox;
    ZipCheck: TCheckBox;
    ZoomLabel: TLabel;
    F1Bar: TToolBar;
    F1Label: TLabel;
    Ctx100Button: TButton;
    Ctx200Edit: TEdit;
    Ctx300Check: TCheckBox;
    KeywordButton: TButton;
    Help: TCWSHelpContainer;
    HelpManager: TCWSHelpManager;
    procedure FormCreate(Sender: TObject);
    procedure DarkCheckChange(Sender: TObject);
    procedure WrapCheckChange(Sender: TObject);
    procedure HighlightCheckChange(Sender: TObject);
    procedure ZipCheckChange(Sender: TObject);
  private
    FScriptTimer: TTimer;
    FScriptStep: Integer;
    FCloseAfter: Integer;
    FF1Control: TControl;
    FFolder: string;
    FZipFile: string;
    procedure HelpAppLink(Sender: TObject; const AAction: string; AParams: TStrings);
    procedure HelpTopicChange(Sender: TObject; const ATopic: string);
    procedure FindSamples;
    function SwitchValue(const AName: string; out AValue: string): Boolean;
    function FindF1Control(const AValue: string): TControl;
    procedure PressF1;
    procedure UseContent(AZip: Boolean);
    procedure ApplyDark;
    procedure ScriptTick(Sender: TObject);
  end;

var
  MainForm: TMainForm;

implementation

uses
  System.IOUtils, FMX.Graphics, CWS.Help.Fmx.Viewer, CWS.Help.Demo.TreeOptions
  {$IFDEF MSWINDOWS}, Winapi.Windows, FMX.Platform.Win{$ENDIF};

{$R *.fmx}

procedure TMainForm.FindSamples;
var
  LDir, LCandidate: string;
begin
  LDir := ExtractFilePath(ParamStr(0));
  while LDir <> '' do
  begin
    LCandidate := TPath.Combine(TPath.Combine(LDir, 'Samples'), 'Content');
    if TFile.Exists(TPath.Combine(LCandidate, 'help.json')) then
    begin
      FFolder := LCandidate;
      FZipFile := TPath.Combine(TPath.Combine(LDir, 'Samples'), 'HelpPack.zip');
      Exit;
    end;
    LCandidate := TPath.Combine(LDir, 'Content');
    if TFile.Exists(TPath.Combine(LCandidate, 'help.json')) then
    begin
      FFolder := LCandidate;
      FZipFile := TPath.Combine(LDir, 'HelpPack.zip');
      Exit;
    end;
    if TPath.GetDirectoryName(ExcludeTrailingPathDelimiter(LDir)) = LDir then
      Break;
    LDir := TPath.GetDirectoryName(ExcludeTrailingPathDelimiter(LDir));
  end;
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

function TMainForm.FindF1Control(const AValue: string): TControl;
var
  LIndex, LContext: Integer;
begin
  if TryStrToInt(AValue, LContext) and (LContext <> 0) then
  begin
    for LIndex := 0 to ComponentCount - 1 do
      if (Components[LIndex] is TStyledControl) and
        (TStyledControl(Components[LIndex]).HelpContext = LContext) then
        Exit(TControl(Components[LIndex]));
  end
  else if FindComponent(AValue) is TControl then
    Exit(TControl(FindComponent(AValue)));
  Result := nil;
end;

procedure TMainForm.UseContent(AZip: Boolean);
var
  LPath: string;
begin
  if AZip then
    LPath := FZipFile
  else
    LPath := FFolder;
  Help.ContentPath := LPath;
  HelpManager.ContentPath := LPath;
end;

procedure TMainForm.FormCreate(Sender: TObject);
var
  LValue: string;
begin
  FindSamples;
  Help.OnAppLink := HelpAppLink;
  Help.OnTopicChange := HelpTopicChange;
  ZipCheck.Enabled := TFile.Exists(FZipFile);
  ApplyTreeSwitches(Help.TreeOptions, TTimer.Create(Self));
  HelpManager.TreeOptions := Help.TreeOptions;
  if SwitchValue('dark', LValue) then
    DarkCheck.IsChecked := True;
  if SwitchValue('zip', LValue) and ZipCheck.Enabled then
    ZipCheck.IsChecked := True
  else
    UseContent(False);
  if SwitchValue('zoom', LValue) then
    Help.Viewer.Zoom := StrToIntDef(LValue, 100);
  if SwitchValue('topic', LValue) then
    Help.GoTopic(LValue);
  if SwitchValue('find', LValue) then
    Help.Viewer.FindText(LValue);
  if SwitchValue('scroll', LValue) then
    Help.Viewer.ScrollTo(0, StrToIntDef(LValue, 0));
  if SwitchValue('search', LValue) then
    Help.ShowSearchTab(LValue);
  if SwitchValue('open', LValue) then
    Help.OpenSearchResult(StrToIntDef(LValue, 0));
  if SwitchValue('autoclose', LValue) then
    FCloseAfter := StrToIntDef(LValue, 0);
  if SwitchValue('f1', LValue) then
    FF1Control := FindF1Control(LValue);
  if (FCloseAfter > 0) or (FF1Control <> nil) or SwitchValue('helpsearch', LValue) then
  begin
    FScriptTimer := TTimer.Create(Self);
    FScriptTimer.Interval := 700;
    FScriptTimer.OnTimer := ScriptTick;
  end;
end;

procedure TMainForm.HelpAppLink(Sender: TObject; const AAction: string; AParams: TStrings);
begin
  ShowMessage('Application action: ' + AAction + sLineBreak + 'Parameters:' + sLineBreak +
    AParams.Text);
end;

procedure TMainForm.HelpTopicChange(Sender: TObject; const ATopic: string);
begin
  Caption := 'CWSHelp FMX demo - ' + ATopic;
end;

procedure TMainForm.ApplyDark;
begin
  if DarkCheck.IsChecked then
  begin
    Help.Viewer.StyleSheet.LoadPreset(hspDark);
    HelpManager.StylePreset := hspDark;
  end
  else
  begin
    Help.Viewer.StyleSheet.LoadPreset(hspLight);
    HelpManager.StylePreset := hspLight;
  end;
end;

procedure TMainForm.DarkCheckChange(Sender: TObject);
begin
  ApplyDark;
end;

procedure TMainForm.WrapCheckChange(Sender: TObject);
begin
  Help.Viewer.WrapCodeBlocks := WrapCheck.IsChecked;
end;

procedure TMainForm.HighlightCheckChange(Sender: TObject);
begin
  Help.Viewer.HighlightCode := HighlightCheck.IsChecked;
end;

procedure TMainForm.ZipCheckChange(Sender: TObject);
begin
  UseContent(ZipCheck.IsChecked);
end;

procedure TMainForm.PressF1;
begin
  {$IFDEF MSWINDOWS}
  if GetForegroundWindow = FmxHandleToHWND(Handle) then
  begin
    keybd_event(VK_F1, 0, 0, 0);
    keybd_event(VK_F1, 0, KEYEVENTF_KEYUP, 0);
    Exit;
  end;
  {$ENDIF}
  // another application is in front: never send it the key
  Caption := Caption + ' (F1 simulated)';
  HelpManager.ShowHelpFor(FF1Control);
end;

procedure TMainForm.ScriptTick(Sender: TObject);
var
  LValue: string;
begin
  Inc(FScriptStep);
  if FScriptStep = 1 then
  begin
    if SwitchValue('helpsearch', LValue) then
      HelpManager.ShowSearch(LValue);
    if FF1Control <> nil then
    begin
      FF1Control.SetFocus;
      {$IFDEF MSWINDOWS}
      SetForegroundWindow(FmxHandleToHWND(Handle));
      {$ENDIF}
    end;
  end
  else if FScriptStep = 2 then
  begin
    if FF1Control <> nil then
      PressF1;
  end
  else if (FCloseAfter > 0) and (FScriptStep * Integer(FScriptTimer.Interval) >= FCloseAfter) then
  begin
    FScriptTimer.Enabled := False;
    Close;
  end;
end;

end.
