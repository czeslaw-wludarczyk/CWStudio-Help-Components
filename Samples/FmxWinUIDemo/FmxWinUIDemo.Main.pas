unit FmxWinUIDemo.Main;

{ CWSHelp FMX demo in the WinUI 3 look: a TCWSFMXFormWinUI (CWStudio FMX
  Components Library) with Mica, the help container and the F1 window themed by
  TCWSHelpWinUISkin.

  Command line (all optional, used for automated checks):
    -topic=<ref[#anchor]>  open a topic
    -menu                  open the "Tree options" menu
    -find=<text>           find text in the current topic
    -scroll=<n>            scroll to n logical pixels
    -zoom=<percent>        zoom of the viewer
    -tree=<name>:<value>,...
    -treelater=<...>       options of the contents tree, from the start and at
                           run time (see CWS.Help.Demo.TreeOptions)
    -search=<text>         open the Search tab and run the query
    -open=<n>              open search result n (0-based)
    -helpsearch=<text>     open the help window on the Search tab
    -dark, -light          theme (default: the Windows app mode)
    -accent=<RRGGBB>       accent colour of the application
    -zip                   use Samples\HelpPack.zip
    -f1=<n>                focus the button of help context n (0 = Help) and
                           press the real F1 key (Windows)
    -autoclose=<ms>        close the demo after that time }

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Layouts, FMX.Dialogs, FMX.Menus,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Form, CWSFMX.WinUI.WindowChrome, CWSFMX.WinUI.TitleBar,
  CWSFMX.WinUI.TextBox, CWSFMX.WinUI.ComboBox, CWSFMX.WinUI.Button, CWSFMX.WinUI.TextBlock,
  CWSFMX.WinUI.DropDownButton, CWSFMX.WinUI.PopupMenu,
  CWS.Help.Fmx.Container, CWS.Help.Fmx.HelpForm;

type
  TMainForm = class(TCWSFMXFormWinUI)
    TitleBar1: TCWSFMXTitleBar;
    TopBar: TLayout;
    ThemeBox: TCWSFMXComboBox;
    AccentBox: TCWSFMXComboBox;
    HelpButton: TCWSFMXButton;
    Ctx100Button: TCWSFMXButton;
    Ctx200Button: TCWSFMXButton;
    TreeButton: TCWSFMXDropDownButton;
    TreeMenu: TCWSFMXPopupMenu;
    CreditText: TCWSFMXTextBlock;
    Help: TCWSHelpContainer;
    HelpManager: TCWSHelpManager;
    procedure FormCreate(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    procedure ThemeBoxChange(Sender: TObject);
    procedure AccentBoxChange(Sender: TObject);
    procedure HelpButtonClick(Sender: TObject);
    procedure TreeMenuPopup(Sender: TObject);
  private
    FScriptTimer: TTimer;
    FScriptStep: Integer;
    FCloseAfter: Integer;
    FF1Control: TControl;
    procedure HelpAppLink(Sender: TObject; const AAction: string; AParams: TStrings);
    procedure HelpTopicChange(Sender: TObject; const ATopic: string);
    function SwitchValue(const AName: string; out AValue: string): Boolean;
    function SamplesPath(const AName: string): string;
    procedure BuildTreeMenu;
    procedure TreeItemClick(Sender: TObject);
    procedure ShowHelpOf(AControl: TFmxObject);
    procedure ScriptTick(Sender: TObject);
  end;

var
  MainForm: TMainForm;

implementation

uses
  System.IOUtils,
  {$IFDEF MSWINDOWS}
  Winapi.Windows, FMX.Platform.Win,
  {$ENDIF}
  CWS.Help.Fmx.Viewer, CWS.Help.Fmx.WinUI, CWS.Help.Demo.TreeOptions;

{$R *.fmx}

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

function TMainForm.SamplesPath(const AName: string): string;
var
  LDir, LParent: string;
begin
  // Samples\ is somewhere above the executable (build\FmxWinUI\Win32)
  LDir := ExcludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)));
  while LDir <> '' do
  begin
    Result := TPath.Combine(TPath.Combine(LDir, 'Samples'), AName);
    if TFile.Exists(Result) or TDirectory.Exists(Result) then
      Exit;
    LParent := TPath.GetDirectoryName(LDir);
    if LParent = LDir then
      Break;
    LDir := LParent;
  end;
  Result := '';
end;

procedure TMainForm.FormCreate(Sender: TObject);
var
  LValue, LPath: string;
begin
  // the WinUI look: one line per control
  TCWSHelpWinUISkin.Attach(Help);
  TCWSHelpWinUISkin.Attach(HelpManager);

  BuildTreeMenu;
  ApplyTreeSwitches(Help.TreeOptions, TTimer.Create(Self));
  HelpManager.TreeOptions := Help.TreeOptions;
  Help.OnAppLink := HelpAppLink;
  Help.OnTopicChange := HelpTopicChange;
  if SwitchValue('light', LValue) then
    ThemeBox.ItemIndex := 1;
  if SwitchValue('dark', LValue) then
    ThemeBox.ItemIndex := 2;
  if SwitchValue('accent', LValue) then
    CWSFMXSetAppAccentColor(TAlphaColor($FF000000) or TAlphaColor(StrToIntDef('$' + LValue, 0)));
  if SwitchValue('zip', LValue) then
    LPath := SamplesPath('HelpPack.zip')
  else
    LPath := SamplesPath('Content');
  Help.ContentPath := LPath;
  HelpManager.ContentPath := LPath;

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
    case StrToIntDef(LValue, 0) of
      100: FF1Control := Ctx100Button;
      200: FF1Control := Ctx200Button;
    else
      FF1Control := HelpButton;
    end;
  if (FCloseAfter > 0) or (FF1Control <> nil) or SwitchValue('helpsearch', LValue) or
    SwitchValue('menu', LValue) then
  begin
    FScriptTimer := TTimer.Create(Self);
    FScriptTimer.Interval := 700;
    FScriptTimer.OnTimer := ScriptTick;
  end;
end;

{ ---- theme ---- }

procedure TMainForm.ThemeBoxChange(Sender: TObject);
begin
  if ThemeBox.ItemIndex >= 0 then
    Theme := TCWSFMXTheme(ThemeBox.ItemIndex); // wtSystem, wtLight, wtDark
end;

procedure TMainForm.AccentBoxChange(Sender: TObject);
const
  Accents: array[0..3] of TAlphaColor = (TAlphaColorRec.Null, $FFC42B1C, $FF107C10, $FF744DA9);
begin
  if AccentBox.ItemIndex >= 0 then
    CWSFMXSetAppAccentColor(Accents[AccentBox.ItemIndex]);
end;

{ ---- tree options ---- }

procedure TMainForm.BuildTreeMenu;
var
  LIndex: Integer;
  LItem: TMenuItem;
begin
  for LIndex := Low(TreeMenuEntries) to High(TreeMenuEntries) do
  begin
    LItem := TMenuItem.Create(Self);
    LItem.Text := TreeMenuEntries[LIndex].Caption;
    LItem.Tag := LIndex;
    LItem.OnClick := TreeItemClick;
    LItem.Parent := TreeMenu;
  end;
end;

procedure TMainForm.TreeMenuPopup(Sender: TObject);
var
  LIndex: Integer;
begin
  for LIndex := 0 to TreeMenu.ItemsCount - 1 do
    TreeMenu.Items[LIndex].IsChecked := TreeMenuEntries[LIndex].IsChecked(Help.TreeOptions);
end;

procedure TMainForm.TreeItemClick(Sender: TObject);
begin
  TreeMenuEntries[TMenuItem(Sender).Tag].Toggle(Help.TreeOptions);
  HelpManager.TreeOptions := Help.TreeOptions;
end;

{ ---- help ---- }

procedure TMainForm.ShowHelpOf(AControl: TFmxObject);
begin
  if (AControl <> nil) and (AControl.Tag > 0) then
    HelpManager.ShowContext(AControl.Tag)
  else
    HelpManager.ShowHelp;
end;

procedure TMainForm.HelpButtonClick(Sender: TObject);
begin
  ShowHelpOf(TFmxObject(Sender));
end;

procedure TMainForm.FormKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  // The CWSFMX controls have no HelpContext property (FMX declares it in
  // TStyledControl), so this form keeps the context in Tag. The manager calls
  // this handler first and handles F1 itself when it is left.
  if (Key = vkF1) and (Focused <> nil) and (Focused.GetObject.Tag > 0) then
  begin
    Key := 0;
    ShowHelpOf(Focused.GetObject);
  end;
end;

procedure TMainForm.HelpAppLink(Sender: TObject; const AAction: string; AParams: TStrings);
begin
  ShowMessage('Application action: ' + AAction + sLineBreak + 'Parameters:' + sLineBreak +
    AParams.Text);
end;

procedure TMainForm.HelpTopicChange(Sender: TObject; const ATopic: string);
begin
  TitleBar1.Title := 'CWSHelp WinUI 3 demo - ' + ATopic;
end;

{ ---- command line script ---- }

procedure TMainForm.ScriptTick(Sender: TObject);
var
  LValue: string;
begin
  Inc(FScriptStep);
  if FScriptStep = 1 then
  begin
    if SwitchValue('helpsearch', LValue) then
      HelpManager.ShowSearch(LValue);
    if SwitchValue('menu', LValue) then
      TreeButton.DropDown;
    if FF1Control <> nil then
    begin
      FF1Control.SetFocus;
      {$IFDEF MSWINDOWS}
      SetForegroundWindow(FormToHWND(Self));
      {$ENDIF}
    end;
  end
  else if (FScriptStep = 2) and (FF1Control <> nil) then
  begin
    {$IFDEF MSWINDOWS}
    if GetForegroundWindow = FormToHWND(Self) then
    begin
      keybd_event(VK_F1, 0, 0, 0);
      keybd_event(VK_F1, 0, KEYEVENTF_KEYUP, 0);
      Exit;
    end;
    {$ENDIF}
    // another application is in front: never send it the key
    ShowHelpOf(FF1Control);
  end
  else if (FCloseAfter > 0) and (FScriptStep * Integer(FScriptTimer.Interval) >= FCloseAfter) then
  begin
    FScriptTimer.Enabled := False;
    Close;
  end;
end;

end.
