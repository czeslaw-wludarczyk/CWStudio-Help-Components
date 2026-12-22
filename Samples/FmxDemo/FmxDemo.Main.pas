unit FmxDemo.Main;

{ CWSHelp FMX demo: container with contents tree + full-text search, code
  highlighting, dark / light chrome, content from a folder or from a zip and
  F1 context help through TCWSHelpManager.

  Command line (all optional, used for automated checks):
    topic=<ref[#anchor]>   open a topic
    search=<text>          open the Search tab and run the query
    dark                   start with the dark style sheet
    zip                    use Samples\HelpPack.zip
    f1=<control name>      focus that control and press the real F1 key
    autoclose=<ms>         close the demo after that time (automated checks) }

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
    FF1Control: string;
    FFolder: string;
    FZipFile: string;
    procedure HelpAppLink(Sender: TObject; const Action: string; Params: TStrings);
    procedure FindSamples;
    function SwitchValue(const AName: string; out AValue: string): Boolean;
    procedure UseContent(AZip: Boolean);
    procedure ApplyDark;
    procedure ScriptTick(Sender: TObject);
  end;

var
  MainForm: TMainForm;

implementation

uses
  System.IOUtils, FMX.Graphics, CWS.Help.Fmx.Viewer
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
  for LIndex := 1 to ParamCount do
  begin
    LArg := ParamStr(LIndex);
    if SameText(LArg, AName) then
    begin
      AValue := '';
      Exit(True);
    end;
    if LArg.StartsWith(AName + '=', True) then
    begin
      AValue := LArg.Substring(AName.Length + 1);
      Exit(True);
    end;
  end;
  Result := False;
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
  ZipCheck.Enabled := TFile.Exists(FZipFile);
  if SwitchValue('dark', LValue) then
    DarkCheck.IsChecked := True;
  if SwitchValue('zip', LValue) and ZipCheck.Enabled then
    ZipCheck.IsChecked := True
  else
    UseContent(False);
  if SwitchValue('topic', LValue) then
    Help.NavigateTo(LValue);
  if SwitchValue('search', LValue) then
    Help.ShowSearch(LValue);
  if SwitchValue('autoclose', LValue) then
    FCloseAfter := StrToIntDef(LValue, 0);
  SwitchValue('f1', FF1Control);
  if (FCloseAfter > 0) or (FF1Control <> '') then
  begin
    FScriptTimer := TTimer.Create(Self);
    FScriptTimer.Interval := 700;
    FScriptTimer.OnTimer := ScriptTick;
  end;
end;

procedure TMainForm.HelpAppLink(Sender: TObject; const Action: string; Params: TStrings);
begin
  ShowMessage('app: action "' + Action + '", params: ' + Params.CommaText);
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

procedure TMainForm.ScriptTick(Sender: TObject);
var
  LControl: TComponent;
begin
  Inc(FScriptStep);
  if FScriptStep = 1 then
  begin
    if FF1Control <> '' then
    begin
      LControl := FindComponent(FF1Control);
      if LControl is TControl then
      begin
        TControl(LControl).SetFocus;
        {$IFDEF MSWINDOWS}
        SetForegroundWindow(FmxHandleToHWND(Handle));
        {$ENDIF}
      end;
    end;
  end
  else if FScriptStep = 2 then
  begin
    {$IFDEF MSWINDOWS}
    if FF1Control <> '' then
    begin
      keybd_event(VK_F1, 0, 0, 0);
      keybd_event(VK_F1, 0, KEYEVENTF_KEYUP, 0);
    end;
    {$ENDIF}
  end
  else if (FCloseAfter > 0) and (FScriptStep * Integer(FScriptTimer.Interval) >= FCloseAfter) then
  begin
    FScriptTimer.Enabled := False;
    Close;
  end;
end;

end.
