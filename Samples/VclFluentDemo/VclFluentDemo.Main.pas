unit VclFluentDemo.Main;

{ CWSHelp VCL demo in the Fluent look: an application with the theme and the
  buttons of the CWStudio Components Library (VCL), the help container and the
  F1 window themed by TCWSHelpFluentSkin.

  Command line (all optional, used for automated checks; the FMX WinUI demo has
  the same switches except the ones marked "VCL only"):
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
                           press the real F1 key
    -autoclose=<ms>        close the demo after that time
    -focusfind             put the focus into the find box (VCL only)
    -toggle=<ms>           switch between light and dark at that interval
                           (VCL only)
    -scale=<percent>       scale the controls as on a monitor with that setting
                           (VCL only)
    -nooutline, -notoolbar hide parts of the container (VCL only)
    -gdi                   force the GDI render mode (VCL only) }

interface

uses
  System.SysUtils, System.Types, System.Classes,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Menus,
  CWSButton, CWSPopupMenu,
  CWS.Help.Vcl.Container, CWS.Help.Vcl.HelpForm;

type
  TMainForm = class(TForm)
    TopBar: TPanel;
    ThemeButton: TCWSButton;
    AccentButton: TCWSButton;
    HelpButton: TCWSButton;
    Ctx100Button: TCWSButton;
    Ctx200Button: TCWSButton;
    TreeButton: TCWSButton;
    TreeMenu: TCWSPopupMenu;
    CreditText: TLabel;
    Help: TCWSHelpContainer;
    HelpManager: TCWSHelpManager;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure ThemeButtonClick(Sender: TObject);
    procedure AccentButtonClick(Sender: TObject);
    procedure HelpButtonClick(Sender: TObject);
    procedure TreeButtonClick(Sender: TObject);
  private
    FAccentIndex: Integer;
    FAccent: TColor;
    FScriptTimer: TTimer;
    FToggleTimer: TTimer;
    FScriptStep: Integer;
    FCloseAfter: Integer;
    FF1Control: TWinControl;
    procedure SetTheme(ADark: Boolean);
    procedure ApplyTheme;
    procedure ApplyButtonColors(AButton: TCWSButton);
    procedure BuildTreeMenu;
    procedure TreeItemClick(Sender: TObject);
    procedure HelpAppLink(Sender: TObject; const AAction: string; AParams: TStrings);
    procedure HelpTopicChange(Sender: TObject; const ATopic: string);
    function SwitchValue(const AName: string; out AValue: string): Boolean;
    function SamplesPath(const AName: string): string;
    procedure ApplyCommandLine;
    procedure ScriptTick(Sender: TObject);
    procedure ToggleTick(Sender: TObject);
  end;

var
  MainForm: TMainForm;

implementation

uses
  System.IOUtils,
  Winapi.Windows, Winapi.DwmApi, Vcl.Dialogs,
  CWSFluentColorsMulti,
  CWS.Help.Vcl.Canvas, CWS.Help.Vcl.Viewer, CWS.Help.Vcl.Fluent, CWS.Help.Demo.TreeOptions;

{$R *.dfm}

const
  AccentNames: array[0..3] of string = ('Default', 'Red', 'Green', 'Purple');
  Accents: array[0..3] of TColor = (clNone, $001C2BC4, $00107C10, $00A94D74);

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
  // Samples\ is somewhere above the executable (build\VclFluent\Win32)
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
  FAccent := clNone;
  if SwitchValue('accent', LValue) then
    FAccent := RGB(StrToIntDef('$' + LValue.Substring(0, 2), 0),
      StrToIntDef('$' + LValue.Substring(2, 2), 0), StrToIntDef('$' + LValue.Substring(4, 2), 0));
  RegisterThemeChange(ApplyTheme);
  if SwitchValue('dark', LValue) then
    SetTheme(True)
  else if SwitchValue('light', LValue) then
    SetTheme(False)
  else
    FluentApplySystemTheme;

  // the Fluent look: one line per control
  TCWSHelpFluentSkin.Attach(Help);
  TCWSHelpFluentSkin.Attach(HelpManager);

  BuildTreeMenu;
  ApplyTreeSwitches(Help.TreeOptions, TTimer.Create(Self));
  HelpManager.TreeOptions := Help.TreeOptions;
  Help.OnAppLink := HelpAppLink;
  Help.OnTopicChange := HelpTopicChange;
  Ctx100Button.HelpContext := 100;
  Ctx200Button.HelpContext := 200;
  if SwitchValue('zip', LValue) then
    LPath := SamplesPath('HelpPack.zip')
  else
    LPath := SamplesPath('Content');
  Help.ContentPath := LPath;
  HelpManager.ContentPath := LPath;
  ApplyCommandLine;
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
  UnregisterThemeChange(ApplyTheme);
end;

{ ---- theme ---- }

procedure TMainForm.SetTheme(ADark: Boolean);
begin
  FluentSetDarkMode(ADark);
end;

procedure TMainForm.ThemeButtonClick(Sender: TObject);
begin
  SetTheme(FluentThemeMode = ftmLight);
end;

procedure TMainForm.AccentButtonClick(Sender: TObject);
begin
  FAccentIndex := (FAccentIndex + 1) mod Length(Accents);
  FAccent := Accents[FAccentIndex];
  AccentButton.Caption := 'Accent: ' + AccentNames[FAccentIndex];
  FluentApplyTheme(FluentThemeMode); // the default accent again, then ApplyTheme
end;

/// <summary>Listener of the library: colours of this form. The help controls follow
/// by themselves.</summary>
procedure TMainForm.ApplyTheme;
var
  LDark: BOOL;
  LIndex: Integer;
begin
  if FAccent <> clNone then
  begin
    // the accent of this application in the variables the help uses
    flCompoundBrandBackground := FAccent;
    flCompoundBrandStroke := FAccent;
    flBrandForegroundLink := FAccent;
    flBrandForegroundLinkHover := FAccent;
  end;
  LDark := FluentThemeMode = ftmDark;
  DwmSetWindowAttribute(Handle, 20 {DWMWA_USE_IMMERSIVE_DARK_MODE}, @LDark, SizeOf(LDark));
  Color := flNeutralBackground3;
  if LDark then
    Color := flNeutralBackground2;
  TopBar.Color := Color;
  CreditText.Font.Color := flNeutralForeground3;
  if LDark then
    ThemeButton.Caption := 'Theme: Dark'
  else
    ThemeButton.Caption := 'Theme: Light';
  for LIndex := 0 to TopBar.ControlCount - 1 do
    if TopBar.Controls[LIndex] is TCWSButton then
      ApplyButtonColors(TCWSButton(TopBar.Controls[LIndex]));
  TreeMenu.BackgroundColor := flNeutralBackground1;
  TreeMenu.BorderColor := flNeutralStroke1;
  TreeMenu.TextColor := flNeutralForeground1;
  TreeMenu.HighlightColor := flNeutralBackground1Hover;
  TreeMenu.HighlightTextColor := flNeutralForeground1Hover;
  TreeMenu.SeparatorColor := flNeutralStroke1;
end;

procedure TMainForm.ApplyButtonColors(AButton: TCWSButton);
begin
  AButton.Color := Color;
  AButton.BckNormalColor := flNeutralBackground1;
  AButton.BckHoverColor := flNeutralBackground1Hover;
  AButton.BckPressedColor := flNeutralBackground1Pressed;
  AButton.BorderColorNormal := flNeutralStroke1;
  AButton.BorderColorHover := flNeutralStroke1Hover;
  AButton.BorderColorPressed := flNeutralStroke1Pressed;
  AButton.CaptionColorNormal := flNeutralForeground1;
  AButton.CaptionColorHover := flNeutralForeground1Hover;
  AButton.CaptionColorPressed := flNeutralForeground1Pressed;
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
    LItem.Caption := TreeMenuEntries[LIndex].Caption;
    LItem.Tag := LIndex;
    LItem.OnClick := TreeItemClick;
    TreeMenu.Items.Add(LItem);
  end;
end;

procedure TMainForm.TreeButtonClick(Sender: TObject);
var
  LIndex: Integer;
  LPoint: TPoint;
begin
  for LIndex := 0 to TreeMenu.Items.Count - 1 do
    TreeMenu.Items[LIndex].Checked := TreeMenuEntries[LIndex].IsChecked(Help.TreeOptions);
  LPoint := TreeButton.ClientToScreen(Point(0, TreeButton.Height));
  TreeMenu.Popup(LPoint.X, LPoint.Y);
end;

procedure TMainForm.TreeItemClick(Sender: TObject);
begin
  TreeMenuEntries[TMenuItem(Sender).Tag].Toggle(Help.TreeOptions);
  HelpManager.TreeOptions := Help.TreeOptions;
end;

{ ---- help ---- }

procedure TMainForm.HelpButtonClick(Sender: TObject);
begin
  if TWinControl(Sender).HelpContext > 0 then
    HelpManager.ShowContext(TWinControl(Sender).HelpContext)
  else
    HelpManager.ShowHelp;
end;

procedure TMainForm.HelpAppLink(Sender: TObject; const AAction: string; AParams: TStrings);
begin
  ShowMessage('Application action: ' + AAction + sLineBreak + 'Parameters:' + sLineBreak +
    AParams.Text);
end;

procedure TMainForm.HelpTopicChange(Sender: TObject; const ATopic: string);
begin
  Caption := 'CWSHelp Fluent demo - ' + ATopic;
end;

{ ---- command line script ---- }

procedure TMainForm.ApplyCommandLine;
var
  LValue: string;
  LPPI: Integer;
begin
  if SwitchValue('scale', LValue) then
  begin
    // a scaled form takes the PPI of its monitor, so the controls are scaled one by one
    LPPI := MulDiv(96, StrToIntDef(LValue, 100), 100);
    Scaled := False;
    ClientWidth := MulDiv(ClientWidth, LPPI, 96);
    ClientHeight := MulDiv(ClientHeight, LPPI, 96);
    TopBar.ScaleForPPI(LPPI);
    Help.ScaleForPPI(LPPI);
  end;
  if SwitchValue('gdi', LValue) then
    Help.Viewer.RenderMode := hrmGdi;
  if SwitchValue('nooutline', LValue) then
    Help.ShowOutline := False;
  if SwitchValue('notoolbar', LValue) then
    Help.ShowToolbar := False;
  if SwitchValue('zoom', LValue) then
    Help.Viewer.Zoom := StrToIntDef(LValue, 100);
  if SwitchValue('topic', LValue) then
    Help.GoTopic(LValue);
  if SwitchValue('find', LValue) then
    Help.Viewer.FindText(LValue);
  if SwitchValue('scroll', LValue) then
    Help.Viewer.ScrollTo(0, StrToIntDef(LValue, 0));
  if SwitchValue('autoclose', LValue) then
    FCloseAfter := StrToIntDef(LValue, 0);
  if SwitchValue('f1', LValue) then
    case StrToIntDef(LValue, 0) of
      100: FF1Control := Ctx100Button;
      200: FF1Control := Ctx200Button;
    else
      FF1Control := HelpButton;
    end;
  if SwitchValue('toggle', LValue) then
  begin
    FToggleTimer := TTimer.Create(Self);
    FToggleTimer.Interval := StrToIntDef(LValue, 1000);
    FToggleTimer.OnTimer := ToggleTick;
  end;
end;

procedure TMainForm.FormShow(Sender: TObject);
begin
  if FScriptTimer <> nil then
    Exit;
  FScriptTimer := TTimer.Create(Self);
  FScriptTimer.Interval := 200;
  FScriptTimer.OnTimer := ScriptTick;
end;

procedure TMainForm.ToggleTick(Sender: TObject);
begin
  ThemeButtonClick(nil);
end;

procedure TMainForm.ScriptTick(Sender: TObject);
var
  LValue: string;
begin
  Inc(FScriptStep);
  if FScriptStep = 1 then
  begin
    if SwitchValue('search', LValue) then
      Help.ShowSearchTab(LValue);
    if SwitchValue('open', LValue) then
      Help.OpenSearchResult(StrToIntDef(LValue, 0));
    if SwitchValue('focusfind', LValue) then
      TWinControl(Help.FindComponent('FindEdit')).SetFocus;
    if SwitchValue('helpsearch', LValue) then
      HelpManager.ShowSearch(LValue);
    if SwitchValue('menu', LValue) then
      TreeButtonClick(nil);
    if FF1Control <> nil then
    begin
      FF1Control.SetFocus;
      SetForegroundWindow(Handle);
    end;
  end
  else if (FScriptStep = 2) and (FF1Control <> nil) then
  begin
    if GetForegroundWindow = Handle then
    begin
      keybd_event(VK_F1, 0, 0, 0);
      keybd_event(VK_F1, 0, KEYEVENTF_KEYUP, 0);
    end
    else
      HelpButtonClick(FF1Control); // another application is in front: never send it the key
  end
  else if FCloseAfter = 0 then
    FScriptTimer.Enabled := FScriptStep < 2
  else if FScriptStep * Integer(FScriptTimer.Interval) >= FCloseAfter then
  begin
    FScriptTimer.Enabled := False;
    Close;
  end;
end;

end.
