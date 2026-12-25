unit CWS.HelpEditor.Main;

{ Main window of the help editor: contents tree and topic properties, Markdown
  text, live preview and the list of issues, made of the CWStudio FMX Components
  Library (WinUI 3 look). The form passes the input on to TCWSHelpEditorModel and
  shows the result; rules about files, ids and saving live there. }

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Layouts, FMX.Menus, FMX.Dialogs,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Form, CWSFMX.WinUI.WindowChrome, CWSFMX.WinUI.TitleBar,
  CWSFMX.WinUI.MenuBar, CWSFMX.WinUI.PopupMenu, CWSFMX.WinUI.CommandBar, CWSFMX.WinUI.Panel,
  CWSFMX.WinUI.TextBlock, CWSFMX.WinUI.InfoBar, CWSFMX.WinUI.TableView, CWSFMX.WinUI.ToolTip,
  CWS.Help.Core.Document, CWS.Help.Core.Project, CWS.Help.Core.Check, CWS.Help.Fmx.Viewer,
  CWS.HelpEditor.Buffer, CWS.HelpEditor.Markdown, CWS.HelpEditor.Model,
  CWS.HelpEditor.Settings, CWS.HelpEditor.Commands, CWS.HelpEditor.TextEditor,
  CWS.HelpEditor.Tree, CWS.HelpEditor.Splitter, CWS.HelpEditor.TopicPanel, CWS.HelpEditor.FindBar,
  CWS.HelpEditor.Search, CWS.HelpEditor.Help;

type
  /// <summary>What the pane below the text shows.</summary>
  TBottomPane = (bpNone, bpIssues, bpResults);

  TMainForm = class(TCWSFMXFormWinUI)
    TitleBar1: TCWSFMXTitleBar;
    MenuRow: TLayout;
    MenuBar1: TCWSFMXMenuBar;
    BarProject: TCWSFMXCommandBar;
    StatusRow: TLayout;
    StatusFile: TCWSFMXTextBlock;
    StatusFormat: TCWSFMXTextBlock;
    StatusCaret: TCWSFMXTextBlock;
    StatusMessage: TCWSFMXTextBlock;
    Body: TLayout;
    PaneLeft: TLayout;
    ProblemBar: TCWSFMXInfoBar;
    PaneProperties: TCWSFMXPanel;
    PaneRight: TLayout;
    PanePreview: TCWSFMXPanel;
    TableIssues: TCWSFMXTableView;
    TableResults: TCWSFMXTableView;
    MenuMain: TCWSFMXPopupMenu;
    MenuTree: TCWSFMXPopupMenu;
    MenuText: TCWSFMXPopupMenu;
    ToolTips: TCWSFMXToolTip;
    TimerPreview: TTimer;
    TimerStart: TTimer;
    TimerClose: TTimer;
    OpenImageDialog: TOpenDialog;
    SaveZipDialog: TSaveDialog;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormThemeChanged(Sender: TObject);
    procedure BodyResize(Sender: TObject);
    procedure ProblemBarResized(Sender: TObject);
    procedure TableIssuesDblClick(Sender: TObject);
    procedure TableIssuesKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    procedure TableResultsDblClick(Sender: TObject);
    procedure TableResultsKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    procedure TimerPreviewTimer(Sender: TObject);
    procedure TimerStartTimer(Sender: TObject);
    procedure TimerCloseTimer(Sender: TObject);
  private
    FModel: TCWSHelpEditorModel;
    FSettings: TCWSHelpEditorSettings;
    FHelp: TCWSHelpEditorHelp;
    FCommands: TCWSHelpCommands;
    FTree: TCWSHelpEditorTree;
    FFrame: TTopicPanel;
    FMemo: TCWSHelpTextEditor;
    FViewer: TCWSHelpViewer;
    FTreeTools: TCWSHelpToolRow;
    FTextTools: TCWSHelpToolRow;
    FFindBar: TCWSHelpFindBar;
    FSplitLeft: TCWSHelpEditorSplitter;
    FSplitProperties: TCWSHelpEditorSplitter;
    FSplitPreview: TCWSHelpEditorSplitter;
    FSplitBottom: TCWSHelpEditorSplitter;
    FTopic: TCWSHelpTopic;
    /// Text of FTopic; nil for a group or a file that cannot be read.
    FBuffer: TCWSHelpTextBuffer;
    FPreviewTopic: TCWSHelpTopic;
    FTextChanged: Boolean;
    FReady: Boolean;
    FStarted: Boolean;
    FLayingOut: Boolean;
    FRecentChanged: Boolean;
    FIssues: TArray<TCWSHelpIssue>;
    FBottomPane: TBottomPane;
    FBottomHeight: Single;
    /// Matches in the text that is shown, for the options of the find bar.
    FMatches: TArray<Integer>;
    FMatchesValid: Boolean;
    FResults: TCWSHelpSearchResult;
    /// The texts are still as they were when they were searched.
    FResultsValid: Boolean;
    /// Size of the pane when its splitter was pressed.
    FPressedSize: Single;
    { Set-up }
    procedure CreateControls;
    function NewSplitter(AParent: TFmxObject; AVertical: Boolean): TCWSHelpEditorSplitter;
    procedure BuildMenus;
    procedure BuildRecentMenu;
    procedure ApplySettings;
    procedure StoreSettings;
    procedure RunCommandLine;
    function SwitchValue(const AName: string; out AValue: string): Boolean;
    procedure LayoutPanes;
    procedure SplitterPress(Sender: TObject);
    procedure SplitterDrag(Sender: TObject; ADistance: Single);
    procedure ApplicationIdle(Sender: TObject; var Done: Boolean);
    procedure UpdateCommands;
    procedure CommandExecute(Sender: TObject; ACommand: TCWSHelpCommand);
    { Project }
    procedure NewProject;
    procedure OpenProject;
    procedure ProjectOpened;
    procedure OpenPath(const APath: string);
    procedure RecentClick(Sender: TObject);
    function PickFolder(const ATitle: string; out AFolder: string): Boolean;
    function SaveProject: Boolean;
    function ConfirmLeave: Boolean;
    function AskConflict(const AFileName: string): TCWSHelpConflictAnswer;
    procedure EditTitle;
    procedure ExportProject;
    procedure CheckProject;
    procedure ShowIssues;
    procedure ShowBottomPane(APane: TBottomPane);
    function BottomTable: TCWSFMXTableView;
    procedure OpenIssue;
    procedure ShowAbout;
    /// <summary>Id of the help topic about what has the focus.</summary>
    function HelpTopic: string;
    procedure ChooseLanguage(const ALanguage: string);
    { Find and replace }
    procedure ShowFindBar(AReplace: Boolean);
    procedure CloseFindBar;
    procedure FindBarSize(Sender: TObject);
    procedure FindOptionsChange(Sender: TObject);
    procedure FindSubmit(Sender: TObject);
    procedure ReplaceOne(Sender: TObject);
    procedure ReplaceAll(Sender: TObject);
    procedure ReplaceAllTopics;
    procedure TextsChanged;
    procedure NeedMatches;
    procedure UpdateFindCount;
    procedure SelectMatch(AIndex: Integer);
    procedure FindNext(ABackwards: Boolean);
    procedure FindInTopics;
    procedure OpenResult;
    { Topic }
    procedure ShowTopic(ATopic: TCWSHelpTopic);
    procedure GoTopic(ATopic: TCWSHelpTopic; const AAnchor: string = '');
    procedure StoreView;
    procedure LoadTopicText;
    procedure SyncText;
    procedure FlushText;
    function CommitProperties: Boolean;
    function ConfirmFileChange(const AData: TCWSHelpTopicData; out AMoveText: Boolean): Boolean;
    /// <summary>What to do with links to a topic that gets another id or file; False =
    /// cancelled.</summary>
    function ConfirmLinks(const APlan: TCWSHelpLinkPlan; out AUpdate: Boolean): Boolean;
    /// <summary>Takes over text and properties; False when the properties are not
    /// valid (the problem is shown).</summary>
    function CommitInput: Boolean;
    procedure FrameApply(Sender: TObject);
    procedure FrameProblem(Sender: TObject);
    procedure MemoChange(Sender: TObject);
    procedure MemoTab(Sender: TObject; AOutdent: Boolean);
    function CanEditText: Boolean;
    procedure EditText(const AEdit: TCWSHelpTextEdit);
    procedure FormatText(ACommand: TCWSHelpCommand);
    procedure InsertTopicLink;
    procedure InsertImage;
    procedure InsertImageFile(const AFile: string);
    procedure UpdateMemoColor;
    { Tree }
    procedure RebuildTree(ASelect: TCWSHelpTopic);
    procedure UpdateCaptions;
    procedure AddTopic(ACommand: TCWSHelpCommand);
    procedure MoveTopic(ACommand: TCWSHelpCommand);
    procedure AskRemoveTopic;
    procedure RemoveTopic(ATopic: TCWSHelpTopic);
    procedure TreeMarks(Sender: TObject; ATopic: TCWSHelpTopic; out AHome, AModified: Boolean);
    procedure TreeSelecting(Sender: TObject; ATopic: TCWSHelpTopic; var AAllow: Boolean);
    procedure TreeSelect(Sender: TObject; ATopic: TCWSHelpTopic);
    procedure TreeKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    procedure TreeCanDrop(Sender: TObject; ATopic, ATarget: TCWSHelpTopic;
      var AAllow: Boolean);
    procedure TreeDrop(Sender: TObject; ATopic, ATarget: TCWSHelpTopic;
      AMode: TCWSHelpDropMode);
    { Preview and status }
    procedure UpdatePreview;
    procedure ViewerLinkClick(Sender: TObject; const ATarget: TCWSHelpLinkTarget;
      var AHandled: Boolean);
    procedure ViewerResolveImage(Sender: TObject; const ASource: string;
      var AFileName: string; var AStream: TStream);
    procedure UpdateStatus;
    procedure UpdateCaret;
    procedure ShowMessageText(const AText: string);
  public
    procedure KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState); override;
  end;

var
  MainForm: TMainForm;

implementation

{$R *.fmx}

uses
  Winapi.Windows, Winapi.MultiMon, FMX.Platform.Win,
  System.Math, System.IOUtils, System.Generics.Collections,
  CWS.Help.Core.Content, CWS.Help.Fmx.WinUI, CWS.Help.Fmx.WinUI.EditMenu,
  CWS.HelpEditor.Dialogs, CWS.HelpEditor.LinkDialog;

const
  AppTitle = 'CWSHelp editor';
  PaneMargin = 8;
  ToolRowHeight = 40;
  MinPaneWidth = 120;
  MinLeftWidth = 270;
  MinTreeHeight = 110;
  MinPropertiesHeight = 270;
  MinBottomHeight = 80;
  MinTextHeight = 100;
  MaxResults = 1000;
  GroupText = '*A group without text. Enter a file name to give it a page.*';

function CountOf(ACount: Integer; const AWord: string): string;
begin
  Result := ACount.ToString + ' ' + AWord;
  if ACount <> 1 then
    if AWord.EndsWith('ch') then
      Result := Result + 'es'
    else
      Result := Result + 's';
end;

{ Set-up }

procedure TMainForm.FormCreate(Sender: TObject);
var
  LValue: string;
begin
  FModel := TCWSHelpEditorModel.Create;
  if not SwitchValue('settings', LValue) then
    LValue := '';
  FSettings := TCWSHelpEditorSettings.Create(LValue);
  FSettings.Load;
  FBottomHeight := 160;
  FCommands := TCWSHelpCommands.Create(Self);
  FCommands.OnExecute := CommandExecute;
  if SwitchValue('light', LValue) then
    Theme := wtLight
  else if SwitchValue('dark', LValue) then
    Theme := wtDark;
  CreateControls;
  BuildMenus;
  FHelp := TCWSHelpEditorHelp.Create(Self, FSettings.Language);
  FCommands.FillBar(BarProject, [ecNew, ecOpen, ecSave, ecLine, ecCheck, ecExport]);
  FTreeTools.Fill(FCommands, [ecAddTopic, ecAddChild, ecAddGroup, ecRemove, ecLine, ecMoveUp,
    ecMoveDown, ecOutdent, ecIndent]);
  FTextTools.Fill(FCommands, [ecUndo, ecRedo, ecLine, ecHeading1, ecHeading2, ecHeading3,
    ecLine, ecBold, ecItalic, ecCode, ecLine, ecLink, ecTopicLink, ecImage, ecLine, ecBullets,
    ecNumbers, ecTable, ecLine, ecWordWrap]);
  ShowMessageText('');
  FormThemeChanged(nil);
  ApplySettings;
  BuildRecentMenu;
  ProjectOpened;
  FReady := True;
  LayoutPanes;
  UpdateCommands;
  Application.OnIdle := ApplicationIdle;
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
  FReady := False;
  Application.OnIdle := nil;
  FreeAndNil(FHelp);
  FSettings.Free;
  FModel.Free;
end;

function TMainForm.NewSplitter(AParent: TFmxObject;
  AVertical: Boolean): TCWSHelpEditorSplitter;
begin
  Result := TCWSHelpEditorSplitter.Create(Self);
  Result.Parent := AParent;
  Result.Vertical := AVertical;
  Result.OnPress := SplitterPress;
  Result.OnDrag := SplitterDrag;
end;

procedure TMainForm.CreateControls;
begin
  FTreeTools := TCWSHelpToolRow.Create(Self);
  FTreeTools.Parent := PaneLeft;

  FTree := TCWSHelpEditorTree.Create(Self);
  FTree.Parent := PaneLeft;
  FTree.TabOrder := 0;
  FTree.PopupMenu := MenuTree;
  FTree.OnMarks := TreeMarks;
  FTree.OnSelecting := TreeSelecting;
  FTree.OnSelect := TreeSelect;
  FTree.OnCanDrop := TreeCanDrop;
  FTree.OnDrop := TreeDrop;
  FTree.OnKeyDown := TreeKeyDown;

  FFrame := TTopicPanel.Create(Self);
  FFrame.Parent := PaneProperties;
  FFrame.Align := TAlignLayout.Client;
  FFrame.OnApply := FrameApply;
  FFrame.OnProblem := FrameProblem;

  FTextTools := TCWSHelpToolRow.Create(Self);
  FTextTools.Parent := PaneRight;

  FFindBar := TCWSHelpFindBar.Create(Self);
  FFindBar.Visible := False;
  FFindBar.Parent := PaneRight;
  FFindBar.TabOrder := 1;
  FFindBar.AddCommands(FCommands);
  FFindBar.OnSizeChange := FindBarSize;
  FFindBar.OnOptionsChange := FindOptionsChange;
  FFindBar.OnSubmit := FindSubmit;
  FFindBar.OnReplace := ReplaceOne;
  FFindBar.OnReplaceAll := ReplaceAll;

  FMemo := TCWSHelpTextEditor.Create(Self);
  FMemo.Parent := PaneRight;
  FMemo.TabOrder := 2;
  FMemo.PopupMenu := MenuText;
  FMemo.Memo.PopupMenu := MenuText;
  FMemo.OnTextChange := MemoChange;
  FMemo.OnTab := MemoTab;

  FViewer := TCWSHelpViewer.Create(Self);
  FViewer.Parent := PanePreview;
  FViewer.Align := TAlignLayout.Client;
  FViewer.OnLinkClick := ViewerLinkClick;
  FViewer.OnResolveImage := ViewerResolveImage;
  TCWSHelpWinUISkin.Attach(FViewer);

  FSplitLeft := NewSplitter(Body, True);
  FSplitProperties := NewSplitter(PaneLeft, False);
  FSplitPreview := NewSplitter(PaneRight, True);
  FSplitBottom := NewSplitter(PaneRight, False);
  FSplitBottom.Visible := False;

  // property and find fields; the Markdown memo keeps its own menu
  TCWSHelpEditMenu.Attach(Self);
end;

procedure TMainForm.BuildMenus;

  function AddMenu(const AText: string; const ACommands: array of TCWSHelpCommand): TMenuItem;
  begin
    Result := TCWSFMXMenuItem.Create(MenuMain);
    Result.Text := AText;
    FCommands.FillMenu(Result, ACommands);
    MenuMain.AddObject(Result);
  end;

begin
  AddMenu('&File', [ecNew, ecOpen, ecRecent, ecSave, ecLine, ecTitle, ecCheck, ecExport, ecLine,
    ecExit]);
  AddMenu('&Edit', [ecUndo, ecRedo, ecLine, ecCut, ecCopy, ecPaste, ecSelectAll,
    ecLine, ecFind, ecReplace, ecFindNext, ecFindPrevious]);
  AddMenu('&Topic', [ecAddTopic, ecAddChild, ecAddGroup, ecLine, ecRemove, ecLine, ecMoveUp,
    ecMoveDown, ecOutdent, ecIndent]);
  AddMenu('&Insert', [ecHeading1, ecHeading2, ecHeading3, ecLine, ecBold, ecItalic, ecCode,
    ecLine, ecLink, ecTopicLink, ecImage, ecLine, ecBullets, ecNumbers, ecTable]);
  AddMenu('&View', [ecWordWrap, ecLine, ecIssues, ecResults]);
  AddMenu('&Help', [ecHelp, ecLine, ecEnglish, ecPolish, ecLine, ecAbout]);
  FCommands.FillMenu(MenuText, [ecUndo, ecRedo, ecLine, ecCut, ecCopy, ecPaste, ecLine,
    ecSelectAll]);
  FCommands.FillMenu(MenuTree, [ecAddTopic, ecAddChild, ecAddGroup, ecLine, ecRemove, ecLine,
    ecMoveUp, ecMoveDown, ecOutdent, ecIndent]);
  MenuBar1.Menu := MenuMain;
  MenuBar1.Width := MenuBar1.TitleRect(MenuBar1.TitleCount - 1).Right + 4;
end;

procedure TMainForm.BuildRecentMenu;
var
  LIndex: Integer;
  LMenu, LItem: TMenuItem;
begin
  FRecentChanged := False;
  LMenu := FCommands.ItemOf(ecRecent);
  for LIndex := LMenu.ItemsCount - 1 downto 0 do
    LMenu.Items[LIndex].Free;
  for LIndex := 0 to FSettings.Recent.Count - 1 do
  begin
    LItem := TCWSFMXMenuItem.Create(LMenu);
    LItem.Text := FSettings.Recent[LIndex].Replace('&', '&&');
    LItem.Tag := LIndex;
    LItem.OnClick := RecentClick;
    LMenu.AddObject(LItem);
  end;
  FCommands.Enabled[ecRecent] := FSettings.Recent.Count > 0;
end;

procedure TMainForm.ApplySettings;
var
  LBounds: TRect;
  LWindow: HWND;
  LDpi: Integer;
begin
  if not FSettings.Bounds.IsEmpty then
  begin
    LWindow := FormToHWND(Self);
    LDpi := GetDpiForWindow(LWindow);
    LBounds := FSettings.Bounds;
    LBounds.Width := MulDiv(LBounds.Width, LDpi, 96);
    LBounds.Height := MulDiv(LBounds.Height, LDpi, 96);
    // the monitor may be gone
    if MonitorFromRect(@LBounds, MONITOR_DEFAULTTONULL) <> 0 then
    begin
      Position := TFormPosition.Designed;
      SetWindowPos(LWindow, 0, LBounds.Left, LBounds.Top, LBounds.Width, LBounds.Height,
        SWP_NOZORDER or SWP_NOACTIVATE);
    end;
  end;
  if FSettings.Maximized then
    WindowState := TWindowState.wsMaximized;
  FMemo.Wrap := FSettings.WordWrap;
end;

procedure TMainForm.StoreSettings;
var
  LPlacement: TWindowPlacement;
  LBounds: TRect;
  LWindow: HWND;
  LInfo: TMonitorInfo;
  LDpi: Integer;
begin
  LWindow := FormToHWND(Self);
  LPlacement := Default(TWindowPlacement);
  LPlacement.length := SizeOf(LPlacement);
  LInfo := Default(TMonitorInfo);
  LInfo.cbSize := SizeOf(LInfo);
  if GetWindowPlacement(LWindow, LPlacement) and
    GetMonitorInfo(MonitorFromWindow(LWindow, MONITOR_DEFAULTTONEAREST), @LInfo) then
  begin
    LDpi := GetDpiForWindow(LWindow);
    LBounds := LPlacement.rcNormalPosition;
    // the placement does not count the task bar
    LBounds.Offset(LInfo.rcWork.Left - LInfo.rcMonitor.Left,
      LInfo.rcWork.Top - LInfo.rcMonitor.Top);
    LBounds.Width := MulDiv(LBounds.Width, 96, LDpi);
    LBounds.Height := MulDiv(LBounds.Height, 96, LDpi);
    FSettings.Bounds := LBounds;
  end;
  FSettings.Maximized := WindowState = TWindowState.wsMaximized;
  FSettings.WordWrap := FMemo.Wrap;
  FSettings.Save;
end;

procedure TMainForm.FormShow(Sender: TObject);
begin
  LayoutPanes;
  // the window is visible first, dialogs need it
  TimerStart.Enabled := not FStarted;
end;

procedure TMainForm.TimerStartTimer(Sender: TObject);
begin
  TimerStart.Enabled := False;
  if FStarted then
    Exit;
  FStarted := True;
  RunCommandLine;
end;

function TMainForm.SwitchValue(const AName: string; out AValue: string): Boolean;
begin
  Result := FindCmdLineSwitch(AName, AValue, True, [clstValueAppended]);
  if Result and AValue.StartsWith('=') then
    AValue := AValue.Substring(1);
end;

procedure TMainForm.RunCommandLine;
var
  LIndex: Integer;
  LValue: string;
begin
  if SwitchValue('autoclose', LValue) then
  begin
    TimerClose.Interval := StrToIntDef(LValue, 1000);
    TimerClose.Enabled := True;
  end;
  for LIndex := 1 to ParamCount do
    if not ParamStr(LIndex).StartsWith('-') then
    begin
      OpenPath(ParamStr(LIndex));
      Break;
    end;
  if FModel.IsOpen then
  begin
    if SwitchValue('topic', LValue) then
      GoTopic(FModel.Project.FindTopic(LValue));
    if FindCmdLineSwitch('check') then
      ShowIssues;
  end;
end;

procedure TMainForm.TimerCloseTimer(Sender: TObject);
begin
  TimerClose.Enabled := False;
  Close;
end;

procedure TMainForm.FormThemeChanged(Sender: TObject);
begin
  if FCommands = nil then
    Exit;
  FCommands.CheckedFill := Palette.ControlAltFillQuarternary;
  UpdateMemoColor;
end;

procedure TMainForm.UpdateMemoColor;
begin
  if (FMemo <> nil) and FMemo.ReadOnly then
    FMemo.FillColor := Palette.ControlFillDisabled
  else if FMemo <> nil then
    FMemo.FillColor := TAlphaColors.Null;
end;

{ Commands }

procedure TMainForm.ApplicationIdle(Sender: TObject; var Done: Boolean);
begin
  if not FReady or CWSHelpDialogOpen then
    Exit;
  if FRecentChanged then
    BuildRecentMenu;
  UpdateCommands;
  UpdateCaret;
end;

procedure TMainForm.UpdateCommands;
var
  LOpen, LTopic, LText: Boolean;
  LCommand: TCWSHelpCommand;
begin
  LOpen := FModel.IsOpen;
  LTopic := LOpen and (FTopic <> nil);
  LText := LOpen and CanEditText;
  FCommands.Enabled[ecSave] := LOpen and (FTextChanged or FFrame.Modified or FModel.Modified or
    (FModel.ProjectFile = ''));
  FCommands.Enabled[ecTitle] := LOpen;
  FCommands.Enabled[ecCheck] := LOpen;
  FCommands.Enabled[ecExport] := LOpen;
  FCommands.Checked[ecIssues] := FBottomPane = bpIssues;
  FCommands.Enabled[ecIssues] := LOpen;
  FCommands.Checked[ecResults] := FBottomPane = bpResults;
  FCommands.Enabled[ecResults] := LOpen;
  FCommands.Enabled[ecAddTopic] := LOpen;
  FCommands.Enabled[ecAddGroup] := LOpen;
  FCommands.Enabled[ecAddChild] := LTopic;
  FCommands.Enabled[ecRemove] := LTopic;
  FCommands.Enabled[ecMoveUp] := LTopic and FModel.CanMove(FTopic, -1);
  FCommands.Enabled[ecMoveDown] := LTopic and FModel.CanMove(FTopic, 1);
  FCommands.Enabled[ecOutdent] := LTopic and FModel.CanOutdent(FTopic);
  FCommands.Enabled[ecIndent] := LTopic and FModel.CanIndent(FTopic);
  FCommands.Enabled[ecUndo] := LText and FMemo.CanUndo;
  FCommands.Enabled[ecRedo] := LText and FMemo.CanRedo;
  FCommands.Enabled[ecCut] := LText;
  FCommands.Enabled[ecCopy] := FBuffer <> nil;
  FCommands.Enabled[ecPaste] := LText;
  FCommands.Enabled[ecSelectAll] := FBuffer <> nil;
  for LCommand := ecFind to ecFindPrevious do
    FCommands.Enabled[LCommand] := LOpen;
  FFindBar.AllowReplace(LText, LText or (LOpen and FFindBar.AllTopics));
  for LCommand := ecHeading1 to ecTable do
    FCommands.Enabled[LCommand] := LText;
  FCommands.Checked[ecWordWrap] := FMemo.Wrap;
  FCommands.Checked[ecEnglish] := FHelp.Language = 'en';
  FCommands.Checked[ecPolish] := FHelp.Language = 'pl';
end;

procedure TMainForm.CommandExecute(Sender: TObject; ACommand: TCWSHelpCommand);
begin
  if CWSHelpDialogOpen then
    Exit;
  UpdateCommands;
  if not FCommands.Enabled[ACommand] then
    Exit;
  case ACommand of
    ecNew: NewProject;
    ecOpen: OpenProject;
    ecSave: SaveProject;
    ecTitle: EditTitle;
    ecCheck: CheckProject;
    ecExport: ExportProject;
    ecExit: Close;
    ecAddTopic, ecAddChild, ecAddGroup: AddTopic(ACommand);
    ecRemove: AskRemoveTopic;
    ecMoveUp, ecMoveDown, ecOutdent, ecIndent: MoveTopic(ACommand);
    ecUndo: FMemo.Undo;
    ecRedo: FMemo.Redo;
    ecCut: FMemo.Cut;
    ecCopy: FMemo.Copy;
    ecPaste: FMemo.Paste;
    ecSelectAll: FMemo.SelectAll;
    ecTopicLink: InsertTopicLink;
    ecImage: InsertImage;
    ecHeading1..ecLink, ecBullets, ecNumbers, ecTable: FormatText(ACommand);
    ecWordWrap: FMemo.Wrap := not FMemo.Wrap;
    ecIssues:
      if FBottomPane = bpIssues then
        ShowBottomPane(bpNone)
      else
        ShowBottomPane(bpIssues);
    ecResults:
      if FBottomPane = bpResults then
        ShowBottomPane(bpNone)
      else
        ShowBottomPane(bpResults);
    ecFind: ShowFindBar(False);
    ecReplace: ShowFindBar(True);
    ecFindNext, ecFindPrevious: FindNext(ACommand = ecFindPrevious);
    ecCloseFind: CloseFindBar;
    ecHelp: FHelp.Show(HelpTopic);
    ecEnglish: ChooseLanguage('en');
    ecPolish: ChooseLanguage('pl');
    ecAbout: ShowAbout;
  end;
end;

/// <summary>The shortcuts of the window. They run here, before a control or a menu
/// sees the key.</summary>
procedure TMainForm.KeyDown(var Key: Word; var KeyChar: WideChar; Shift: TShiftState);
var
  LCommand: TCWSHelpCommand;
begin
  if CWSHelpDialogOpen then
  begin
    // the menu behind a dialog must not open
    if (ssAlt in Shift) and not (ssCtrl in Shift) then
    begin
      Key := 0;
      KeyChar := #0;
      Exit;
    end;
  end
  else if FReady then
  begin
    LCommand := FCommands.FindKey(Key, Shift);
    if LCommand <> ecLine then
    begin
      Key := 0;
      KeyChar := #0;
      FCommands.Execute(LCommand);
      Exit;
    end;
    if (Key = vkEscape) and (Shift = []) and FFindBar.Visible and
      (FFindBar.WantsEscape or FMemo.Memo.IsFocused) then
    begin
      Key := 0;
      KeyChar := #0;
      CloseFindBar;
      Exit;
    end;
    // Tab moves the focus before a control gets it
    if (Key = vkTab) and (Shift - [ssShift] = []) and FMemo.Memo.IsFocused and
      not FMemo.ReadOnly then
    begin
      Key := 0;
      KeyChar := #0;
      FMemo.HandleTab(ssShift in Shift);
      Exit;
    end;
  end;
  inherited;
end;

{ Layout }

/// <summary>Places all panes in one pass, so that the window is painted once.</summary>
procedure TMainForm.LayoutPanes;
var
  LWidth, LHeight, LLeft, LTop, LProperties, LRight, LBottom, LPreview, LText: Single;
begin
  if not FReady or FLayingOut then
    Exit;
  FLayingOut := True;
  try
    LWidth := Body.Width;
    LHeight := Body.Height;
    LLeft := EnsureRange(FSettings.TreeWidth, MinLeftWidth,
      Max(MinLeftWidth, LWidth - 2 * MinPaneWidth - 4 * PaneMargin));
    PaneLeft.SetBounds(PaneMargin, 0, LLeft, LHeight);
    FSplitLeft.SetBounds(PaneMargin + LLeft, 0, FSplitLeft.Thickness, LHeight);
    LRight := Max(0, LWidth - LLeft - 2 * PaneMargin - FSplitLeft.Thickness);
    PaneRight.SetBounds(LWidth - PaneMargin - LRight, 0, LRight, LHeight);

    // left: a low window needs some room for the tree above the properties
    FTreeTools.SetBounds(0, 0, LLeft, ToolRowHeight);
    LTop := 0;
    if ProblemBar.Visible then
    begin
      ProblemBar.Width := LLeft;
      LTop := ProblemBar.Height + PaneMargin;
    end;
    LProperties := Max(MinPropertiesHeight, Min(FSettings.PropertiesHeight,
      LHeight - ToolRowHeight - FSplitProperties.Thickness - LTop - MinTreeHeight));
    PaneProperties.SetBounds(0, LHeight - LProperties, LLeft, LProperties);
    ProblemBar.SetBounds(0, LHeight - LProperties - LTop, LLeft, ProblemBar.Height);
    FSplitProperties.SetBounds(0, LHeight - LProperties - LTop - FSplitProperties.Thickness,
      LLeft, FSplitProperties.Thickness);
    FTree.SetBounds(0, ToolRowHeight, LLeft,
      Max(0, FSplitProperties.Position.Y - ToolRowHeight));

    // right
    FTextTools.SetBounds(0, 0, LRight, ToolRowHeight);
    LTop := ToolRowHeight;
    if FFindBar.Visible then
    begin
      FFindBar.SetBounds(0, LTop, LRight, FFindBar.HeightFor(LRight));
      LTop := LTop + FFindBar.Height + PaneMargin;
    end;
    LText := Max(0, LHeight - LTop);
    if BottomTable <> nil then
    begin
      LBottom := EnsureRange(FBottomHeight, MinBottomHeight, Max(MinBottomHeight,
        LText - FSplitBottom.Thickness - MinTextHeight));
      BottomTable.SetBounds(0, LHeight - LBottom, LRight, LBottom);
      FSplitBottom.SetBounds(0, LHeight - LBottom - FSplitBottom.Thickness, LRight,
        FSplitBottom.Thickness);
      LText := Max(0, FSplitBottom.Position.Y - LTop);
    end;
    // the preview keeps its part of the width
    LPreview := Round(EnsureRange((LRight - FSplitPreview.Thickness) *
      FSettings.PreviewPercent / 100, MinPaneWidth, Max(MinPaneWidth,
      LRight - FSplitPreview.Thickness - MinPaneWidth)));
    PanePreview.SetBounds(LRight - LPreview, LTop, LPreview, LText);
    FSplitPreview.SetBounds(LRight - LPreview - FSplitPreview.Thickness, LTop,
      FSplitPreview.Thickness, LText);
    FMemo.SetBounds(0, LTop, Max(0, FSplitPreview.Position.X), LText);
  finally
    FLayingOut := False;
  end;
end;

procedure TMainForm.BodyResize(Sender: TObject);
begin
  LayoutPanes;
end;

procedure TMainForm.ProblemBarResized(Sender: TObject);
begin
  LayoutPanes;
end;

procedure TMainForm.SplitterPress(Sender: TObject);
begin
  if Sender = FSplitLeft then
    FPressedSize := PaneLeft.Width
  else if Sender = FSplitProperties then
    FPressedSize := PaneProperties.Height
  else if Sender = FSplitBottom then
    FPressedSize := BottomTable.Height
  else
    FPressedSize := PanePreview.Width;
end;

procedure TMainForm.SplitterDrag(Sender: TObject; ADistance: Single);
begin
  if Sender = FSplitLeft then
    FSettings.TreeWidth := EnsureRange(Round(FPressedSize + ADistance), MinLeftWidth,
      Max(MinLeftWidth, Round(Body.Width) - 2 * MinPaneWidth - 4 * PaneMargin))
  else if Sender = FSplitProperties then
    FSettings.PropertiesHeight := Max(MinPropertiesHeight, Round(FPressedSize - ADistance))
  else if Sender = FSplitBottom then
    FBottomHeight := FPressedSize - ADistance
  else
    FSettings.PreviewPercent := EnsureRange(Round((FPressedSize - ADistance) * 100 /
      Max(1, PaneRight.Width - FSplitPreview.Thickness)), 10, 90);
  LayoutPanes;
end;

{ Project }

procedure TMainForm.ProjectOpened;
begin
  TimerPreview.Enabled := False;
  FTopic := nil;
  FBuffer := nil;
  FMemo.History := nil;
  FTextChanged := False;
  FIssues := nil;
  TableIssues.Clear;
  FResults := Default(TCWSHelpSearchResult);
  TableResults.Clear;
  ShowBottomPane(bpNone);
  if FModel.IsOpen then
  begin
    FSettings.AddRecent(FModel.Folder);
    // not now: the click on an item of that menu may be the caller
    FRecentChanged := True;
    RebuildTree(FModel.Project.Home);
    if FTopic = nil then
      ShowTopic(nil);
    if FModel.ProjectFile = '' then
      ShowMessageText('No help.json yet: Save creates it.')
    else
      ShowMessageText('');
  end
  else
  begin
    RebuildTree(nil);
    ShowTopic(nil);
  end;
  UpdateCaptions;
end;

procedure TMainForm.OpenPath(const APath: string);
begin
  try
    FModel.Open(APath);
  except
    on E: Exception do
    begin
      CWSHelpShowMessage(Self, 'The help project cannot be opened', E.Message);
      Exit;
    end;
  end;
  ProjectOpened;
end;

procedure TMainForm.RecentClick(Sender: TObject);
var
  LFolder: string;
begin
  LFolder := FSettings.Recent[(Sender as TMenuItem).Tag];
  if CWSHelpDialogOpen or not ConfirmLeave then
    Exit;
  if TDirectory.Exists(LFolder) then
    OpenPath(LFolder)
  else
  begin
    FSettings.RemoveRecent(LFolder);
    FRecentChanged := True;
    CWSHelpShowMessage(Self, 'The folder does not exist any more', LFolder);
  end;
end;

function TMainForm.PickFolder(const ATitle: string; out AFolder: string): Boolean;
var
  LRoot: string;
begin
  LRoot := '';
  if FModel.IsOpen then
    LRoot := ExtractFileDir(FModel.Folder);
  Result := SelectDirectory(ATitle, LRoot, AFolder);
end;

procedure TMainForm.NewProject;
var
  LFolder, LTitle: string;
begin
  if not ConfirmLeave or not PickFolder('Folder of the new help project', LFolder) then
    Exit;
  LTitle := ExtractFileName(LFolder);
  if not CWSHelpInput(Self, 'New help project', 'Title of the help', LTitle) then
    Exit;
  try
    FModel.NewProject(LFolder, LTitle);
  except
    on E: Exception do
    begin
      CWSHelpShowMessage(Self, 'The help project cannot be created', E.Message);
      Exit;
    end;
  end;
  ProjectOpened;
end;

procedure TMainForm.OpenProject;
var
  LFolder: string;
begin
  if ConfirmLeave and PickFolder('Open a help folder', LFolder) then
    OpenPath(LFolder);
end;

function TMainForm.AskConflict(const AFileName: string): TCWSHelpConflictAnswer;
begin
  case CWSHelpAsk(Self, Format('"%s" was changed by another program', [AFileName]),
    'The file on disk is not the one that was opened. Overwriting it loses those changes; ' +
    'skipping it keeps your changes in the editor only.', ['Overwrite', 'Skip', 'Cancel'], 2) of
    0: Result := hcaOverwrite;
    1: Result := hcaSkip;
  else
    Result := hcaCancel;
  end;
end;

function TMainForm.SaveProject: Boolean;
begin
  Result := False;
  if not FModel.IsOpen or not CommitInput then
    Exit;
  try
    try
      Result := FModel.Save(AskConflict) and not FModel.Modified;
      if Result then
        ShowMessageText('Saved at ' + TimeToStr(Now));
    except
      on E: Exception do
        CWSHelpShowMessage(Self, 'Not everything could be saved', E.Message);
    end;
  finally
    UpdateCaptions;
    UpdateStatus;
  end;
end;

/// <summary>Asks about unsaved changes; True = go on.</summary>
function TMainForm.ConfirmLeave: Boolean;
begin
  if not FModel.IsOpen then
    Exit(True);
  if not CommitInput then
    Exit(False);
  if not FModel.Modified then
    Exit(True);
  case CWSHelpAsk(Self, 'Save the changes?', FModel.Folder, ['Save', 'Don''t save',
    'Cancel']) of
    0: Result := SaveProject;
    1: Result := True;
  else
    Result := False;
  end;
end;

procedure TMainForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  // the question that is open has to be answered first
  CanClose := not CWSHelpDialogOpen and ConfirmLeave;
end;

procedure TMainForm.FormClose(Sender: TObject; var Action: TCloseAction);
var
  LValue: string;
begin
  // the help window does not outlive the editor
  FHelp.Hide;
  // the sizes of a scaled window are not those of the user
  if not SwitchValue('scale', LValue) then
    StoreSettings;
end;

procedure TMainForm.EditTitle;
var
  LTitle: string;
begin
  LTitle := FModel.Project.Title;
  if CWSHelpInput(Self, 'Project title', 'Title of the help', LTitle) then
  begin
    FModel.SetTitle(LTitle);
    UpdateCaptions;
  end;
end;

procedure TMainForm.ExportProject;
begin
  if not CommitInput then
    Exit;
  if FModel.Modified then
    if (CWSHelpAsk(Self, 'Save before the export?', 'The archive is made from the files on ' +
      'disk.', ['Save', 'Cancel']) <> 0) or not SaveProject then
      Exit;
  SaveZipDialog.InitialDir := ExtractFileDir(FModel.Folder);
  SaveZipDialog.FileName := ExtractFileName(FModel.Folder) + '.zip';
  if not SaveZipDialog.Execute then
    Exit;
  try
    FModel.ExportZip(SaveZipDialog.FileName);
    ShowMessageText('Exported to ' + SaveZipDialog.FileName);
  except
    on E: Exception do
      CWSHelpShowMessage(Self, 'The archive could not be written', E.Message);
  end;
end;

procedure TMainForm.ShowAbout;
begin
  CWSHelpAsk(Self, AppTitle, 'Editor for CWSHelp projects: help.json and Markdown topics.' +
    sLineBreak + sLineBreak + 'Uses CWStudio components by Czes'#322'aw W'#322'udarczyk',
    ['Close']);
end;

{ Help }

function TMainForm.HelpTopic: string;
var
  LObject: TFmxObject;
begin
  LObject := nil;
  if Focused <> nil then
    LObject := Focused.GetObject;
  while LObject <> nil do
  begin
    if LObject = FTree then
      Exit('editor-topics');
    if LObject = PaneProperties then
      Exit('editor-properties');
    if LObject = FMemo then
      Exit('editor-text');
    if (LObject = FFindBar) or (LObject = TableResults) then
      Exit('editor-find');
    if LObject = TableIssues then
      Exit('editor-check');
    if LObject = PanePreview then
      Exit('editor-preview');
    LObject := LObject.Parent;
  end;
  Result := 'index';
end;

procedure TMainForm.ChooseLanguage(const ALanguage: string);
begin
  FSettings.Language := ALanguage;
  FHelp.ChooseLanguage(ALanguage, HelpTopic);
end;

{ Issues }

procedure TMainForm.CheckProject;
begin
  if not CommitInput then
    Exit;
  if FModel.Modified then
    case CWSHelpAsk(Self, 'Save before the check?', 'The check reads the files on disk. ' +
      'Without saving it does not see your last changes.', ['Save', 'Check without saving',
      'Cancel']) of
      0: if not SaveProject then
           Exit;
      1: ;
    else
      Exit;
    end;
  ShowIssues;
end;

function TMainForm.BottomTable: TCWSFMXTableView;
begin
  case FBottomPane of
    bpIssues: Result := TableIssues;
    bpResults: Result := TableResults;
  else
    Result := nil;
  end;
end;

procedure TMainForm.ShowBottomPane(APane: TBottomPane);
begin
  FBottomPane := APane;
  TableIssues.Visible := APane = bpIssues;
  TableResults.Visible := APane = bpResults;
  FSplitBottom.Visible := APane <> bpNone;
  LayoutPanes;
end;

procedure TMainForm.ShowIssues;
const
  Severity: array[Boolean] of string = ('Warning', 'Error');
var
  LIssue: TCWSHelpIssue;
  LTopic: string;
  LErrors: Integer;
begin
  FIssues := FModel.Check;
  LErrors := 0;
  TableIssues.BeginUpdate;
  try
    TableIssues.Clear;
    for LIssue in FIssues do
    begin
      LTopic := '(project)';
      if LIssue.Topic <> nil then
        LTopic := LIssue.Topic.Title;
      TableIssues.AddRow([Severity[LIssue.IsError], LTopic, LIssue.Message]);
      if LIssue.IsError then
        Inc(LErrors);
    end;
  finally
    TableIssues.EndUpdate;
  end;
  ShowBottomPane(bpIssues);
  if FIssues = nil then
    ShowMessageText('No issues found.')
  else
    ShowMessageText(Format('Errors: %d, warnings: %d', [LErrors, Length(FIssues) - LErrors]));
end;

procedure TMainForm.OpenIssue;
var
  LIssue: TCWSHelpIssue;
  LPos: Integer;
begin
  if not InRange(TableIssues.SelectedRow, 0, High(FIssues)) then
    Exit;
  LIssue := FIssues[TableIssues.SelectedRow];
  // the topic may have been removed since the check
  if not FModel.HasTopic(LIssue.Topic) then
    Exit;
  GoTopic(LIssue.Topic);
  if (FTopic <> LIssue.Topic) or (FBuffer = nil) or (LIssue.Target = '') then
    Exit;
  LPos := Pos(LIssue.Target.ToLower, FBuffer.Text.ToLower);
  if LPos > 0 then
  begin
    FMemo.Select(LPos - 1, Length(LIssue.Target));
    FMemo.SetFocus;
  end;
end;

procedure TMainForm.TableIssuesDblClick(Sender: TObject);
begin
  OpenIssue;
end;

procedure TMainForm.TableIssuesKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  if Key <> vkReturn then
    Exit;
  Key := 0;
  OpenIssue;
end;

{ Find and replace }

procedure TMainForm.ShowFindBar(AReplace: Boolean);
var
  LStart, LLength: Integer;
  LText: string;
begin
  LText := '';
  if FBuffer <> nil then
  begin
    FMemo.GetSelection(LStart, LLength);
    LText := FMemo.Plain.Substring(LStart, LLength);
    if LText.Contains(#10) then
      LText := '';
  end;
  FFindBar.ReplaceVisible := AReplace;
  FFindBar.Visible := True;
  LayoutPanes;
  // the text has less room now
  if LText <> '' then
    FMemo.Select(LStart, LLength);
  FFindBar.Activate(LText);
  FMatchesValid := False;
  UpdateFindCount;
end;

procedure TMainForm.CloseFindBar;
begin
  FFindBar.Visible := False;
  LayoutPanes;
  FMemo.SetFocus;
end;

procedure TMainForm.FindBarSize(Sender: TObject);
begin
  LayoutPanes;
end;

/// <summary>What was found before is not up to date any more.</summary>
procedure TMainForm.TextsChanged;
begin
  FMatchesValid := False;
  FResultsValid := False;
end;

procedure TMainForm.NeedMatches;
begin
  if FMatchesValid then
    Exit;
  FMatches := nil;
  if FBuffer <> nil then
    FMatches := TCWSHelpSearch.FindAll(FMemo.Plain, FFindBar.Options);
  FMatchesValid := True;
end;

procedure TMainForm.UpdateFindCount;
var
  LStart, LLength, LIndex: Integer;
  LText: string;
begin
  if not FReady or not FFindBar.Visible then
    Exit;
  LText := '';
  if FFindBar.Options.Text <> '' then
    if FFindBar.AllTopics then
    begin
      if FResultsValid and (FResults.Options = FFindBar.Options) then
        LText := Format('%d in %d', [FResults.HitCount, FResults.TopicCount]);
    end
    else
    begin
      NeedMatches;
      LText := 'No matches';
      if FMatches <> nil then
      begin
        FMemo.GetSelection(LStart, LLength);
        LIndex := TCWSHelpSearch.IndexOf(FMatches, FFindBar.Options, LStart, LLength);
        if LIndex >= 0 then
          LText := Format('%d / %d', [LIndex + 1, Length(FMatches)])
        else
          LText := Format('- / %d', [Length(FMatches)]);
      end;
    end;
  FFindBar.CountText := LText;
end;

procedure TMainForm.SelectMatch(AIndex: Integer);
begin
  FMemo.Select(FMatches[AIndex], FFindBar.Options.Text.Length);
  UpdateFindCount;
end;

/// <summary>Search while typing: the match at the caret or the next one.</summary>
procedure TMainForm.FindOptionsChange(Sender: TObject);
var
  LStart, LLength, LIndex: Integer;
begin
  FMatchesValid := False;
  if not FFindBar.AllTopics and (FBuffer <> nil) then
  begin
    NeedMatches;
    if FMatches <> nil then
    begin
      FMemo.GetSelection(LStart, LLength);
      LIndex := TCWSHelpSearch.Next(FMatches, FFindBar.Options, LStart, 0, False);
      SelectMatch(Max(0, LIndex));
    end;
  end;
  UpdateFindCount;
end;

procedure TMainForm.FindSubmit(Sender: TObject);
begin
  if FFindBar.AllTopics and
    not (FResultsValid and (FResults.Options = FFindBar.Options)) then
    FindInTopics
  else
    FindNext(False);
end;

procedure TMainForm.FindNext(ABackwards: Boolean);
var
  LStart, LLength, LIndex: Integer;
  LTopic: TCWSHelpTopic;
  LRound: Boolean;
begin
  if FFindBar.Options.Text = '' then
  begin
    ShowFindBar(FFindBar.Visible and FFindBar.ReplaceVisible);
    Exit;
  end;
  FlushText;
  NeedMatches;
  FMemo.GetSelection(LStart, LLength);
  LIndex := TCWSHelpSearch.Next(FMatches, FFindBar.Options, LStart, LLength, ABackwards);
  LRound := False;
  if (LIndex < 0) and FFindBar.AllTopics then
  begin
    LTopic := FModel.NextTopicWith(FTopic, FFindBar.Options, ABackwards);
    if (LTopic <> nil) and (LTopic <> FTopic) and not ((FTopic <> nil) and
      SameText(LTopic.FileName, FTopic.FileName)) then
    begin
      GoTopic(LTopic);
      if FTopic <> LTopic then
        Exit; // the properties need a correction first
      NeedMatches;
      LRound := True;
    end;
  end;
  if FMatches = nil then
  begin
    UpdateFindCount;
    ShowMessageText(Format('"%s" was not found.', [FFindBar.Options.Text]));
    Exit;
  end;
  if LIndex < 0 then
  begin
    if not LRound then
      ShowMessageText('The search went on at the other end of the text.');
    LIndex := 0;
    if ABackwards then
      LIndex := High(FMatches);
  end
  else
    ShowMessageText('');
  SelectMatch(LIndex);
end;

procedure TMainForm.ReplaceOne(Sender: TObject);
var
  LStart, LLength: Integer;
  LEdit: TCWSHelpTextEdit;
begin
  if not CanEditText or (FFindBar.Options.Text = '') then
    Exit;
  NeedMatches;
  FMemo.GetSelection(LStart, LLength);
  if TCWSHelpSearch.IndexOf(FMatches, FFindBar.Options, LStart, LLength) >= 0 then
  begin
    LEdit.Start := LStart;
    LEdit.Count := LLength;
    LEdit.NewText := FFindBar.NewText;
    LEdit.SelStart := LStart + LEdit.NewText.Length;
    LEdit.SelLength := 0;
    FMemo.ApplyEdit(LEdit);
  end;
  FindNext(False);
end;

procedure TMainForm.ReplaceAll(Sender: TObject);
var
  LItems: TArray<TCWSHelpReplacement>;
  LStart, LLength: Integer;
  LScroll: TPointF;
begin
  if FFindBar.Options.Text = '' then
    Exit;
  if FFindBar.AllTopics then
  begin
    ReplaceAllTopics;
    Exit;
  end;
  if not CanEditText then
    Exit;
  LItems := TCWSHelpSearch.ReplaceAll(FMemo.Plain, FFindBar.Options, FFindBar.NewText);
  if LItems <> nil then
  begin
    LScroll := FMemo.Scroll;
    FMemo.GetSelection(LStart, LLength);
    FMemo.ApplyEdit(TCWSHelpMarkdown.Merge(FMemo.Plain, LItems, LStart, LLength));
    FMemo.Scroll := LScroll;
  end;
  UpdateFindCount;
  ShowMessageText(CountOf(Length(LItems), 'match') + ' replaced.');
end;

procedure TMainForm.ReplaceAllTopics;
var
  LFound: TCWSHelpSearchResult;
  LText, LNote: string;
  LCount: Integer;
begin
  FlushText;
  LFound := FModel.SearchTopics(FFindBar.Options, 0);
  LNote := '';
  if LFound.ReadOnlyFiles <> nil then
    LNote := sLineBreak + sLineBreak + 'Read-only, these files keep their matches: ' +
      string.Join(', ', LFound.ReadOnlyFiles) + '.';
  if LFound.FailedFiles <> nil then
    LNote := LNote + sLineBreak + sLineBreak + 'These files cannot be read: ' +
      string.Join(', ', LFound.FailedFiles) + '.';
  if LFound.EditableHitCount = 0 then
  begin
    CWSHelpShowMessage(Self, 'Nothing to replace', Format('"%s" was not found in a topic ' +
      'that can be changed.', [FFindBar.Options.Text]) + LNote);
    Exit;
  end;
  LText := Format('"%s" becomes "%s". The files are written with the next Save.',
    [FFindBar.Options.Text, FFindBar.NewText]);
  if CWSHelpAsk(Self, Format('Replace %s in %s?', [CountOf(LFound.EditableHitCount, 'match'),
    CountOf(LFound.EditableTopicCount, 'topic')]), LText + LNote, ['Replace', 'Cancel']) <> 0
  then
    Exit;
  StoreView;
  LCount := FModel.ReplaceInTopics(FFindBar.Options, FFindBar.NewText);
  TextsChanged;
  SyncText;
  UpdateCaptions;
  UpdateFindCount;
  ShowMessageText(CountOf(LCount, 'match') + ' replaced in ' +
    CountOf(LFound.EditableTopicCount, 'topic') + '.');
end;

procedure TMainForm.FindInTopics;
var
  LHit: TCWSHelpSearchHit;
  LText: string;
begin
  if FFindBar.Options.Text = '' then
    Exit;
  FlushText;
  FResults := FModel.SearchTopics(FFindBar.Options, MaxResults);
  FResultsValid := True;
  TableResults.BeginUpdate;
  try
    TableResults.Clear;
    for LHit in FResults.Hits do
      TableResults.AddRow([LHit.Topic.Title, LHit.Line.ToString, LHit.LineText]);
  finally
    TableResults.EndUpdate;
  end;
  ShowBottomPane(bpResults);
  UpdateFindCount;
  LText := CountOf(FResults.HitCount, 'match') + ' in ' +
    CountOf(FResults.TopicCount, 'topic') + '.';
  if FResults.HitCount > Length(FResults.Hits) then
    LText := LText + Format(' The list has the first %d.', [Length(FResults.Hits)]);
  if FResults.FailedFiles <> nil then
    LText := LText + ' Not read: ' + string.Join(', ', FResults.FailedFiles);
  ShowMessageText(LText);
end;

procedure TMainForm.OpenResult;
var
  LHit: TCWSHelpSearchHit;
  LStart, LBest: Integer;
begin
  if not InRange(TableResults.SelectedRow, 0, High(FResults.Hits)) then
    Exit;
  LHit := FResults.Hits[TableResults.SelectedRow];
  if not FModel.HasTopic(LHit.Topic) then
    Exit;
  GoTopic(LHit.Topic);
  if (FTopic <> LHit.Topic) or (FBuffer = nil) then
    Exit;
  // the text may have changed since the search: the nearest match then
  LBest := -1;
  for LStart in TCWSHelpSearch.FindAll(FMemo.Plain, FResults.Options) do
    if (LBest < 0) or (Abs(LStart - LHit.Start) < Abs(LBest - LHit.Start)) then
      LBest := LStart;
  if LBest >= 0 then
    FMemo.Select(LBest, FResults.Options.Text.Length)
  else
    ShowMessageText('The text has no such match any more.');
  FMemo.SetFocus;
end;

procedure TMainForm.TableResultsDblClick(Sender: TObject);
begin
  OpenResult;
end;

procedure TMainForm.TableResultsKeyDown(Sender: TObject; var Key: Word;
  var KeyChar: WideChar; Shift: TShiftState);
begin
  if Key <> vkReturn then
    Exit;
  Key := 0;
  OpenResult;
end;

{ Topic }

/// <summary>Shows ATopic in all panes; its input has been taken over before.</summary>
procedure TMainForm.ShowTopic(ATopic: TCWSHelpTopic);
begin
  StoreView;
  FTopic := ATopic;
  if ATopic = nil then
    FFrame.Clear
  else
    FFrame.Load(FModel.ReadTopic(ATopic));
  LoadTopicText;
  UpdatePreview;
  UpdateStatus;
  UpdateFindCount;
  // a context menu may open before the next idle time
  if FReady then
    UpdateCommands;
end;

procedure TMainForm.GoTopic(ATopic: TCWSHelpTopic; const AAnchor: string);
begin
  if (ATopic = nil) or not FTree.SelectTopic(ATopic) then
    Exit;
  FTree.MakeVisible(ATopic);
  if AAnchor <> '' then
    FViewer.ScrollToAnchor(AAnchor);
end;

/// <summary>Selection and place of the text that is shown: they come back with it.</summary>
procedure TMainForm.StoreView;
var
  LView: TCWSHelpTextView;
begin
  if FBuffer = nil then
    Exit;
  FMemo.GetSelection(LView.SelStart, LView.SelLength);
  LView.ScrollX := FMemo.Scroll.X;
  LView.ScrollY := FMemo.Scroll.Y;
  FBuffer.View := LView;
end;

procedure TMainForm.LoadTopicText;
var
  LExact: Boolean;
begin
  FBuffer := nil;
  try
    FBuffer := FModel.Buffer(FTopic);
  except
    on E: Exception do
      ShowMessageText(E.Message);
  end;
  if FBuffer <> nil then
  begin
    LExact := FMemo.LoadText(FBuffer.Text, FBuffer.History);
    FMemo.Select(FBuffer.View.SelStart, FBuffer.View.SelLength);
    FMemo.Scroll := PointF(FBuffer.View.ScrollX, FBuffer.View.ScrollY);
  end
  else
    LExact := FMemo.LoadText('', nil);
  FMatchesValid := False;
  FTextChanged := False;
  FMemo.ReadOnly := (FBuffer = nil) or FBuffer.ReadOnly or not LExact;
  UpdateMemoColor;
  if (FBuffer <> nil) and FMemo.ReadOnly then
    ShowMessageText('Read-only: the file has characters that the editor cannot keep.');
end;

/// <summary>After changes in the model: shows its text when it is another one. The
/// caller has called StoreView before the changes.</summary>
procedure TMainForm.SyncText;
var
  LBuffer: TCWSHelpTextBuffer;
begin
  try
    LBuffer := FModel.Buffer(FTopic);
  except
    on Exception do
      LBuffer := nil; // LoadTopicText reports it
  end;
  if (LBuffer <> nil) and (FBuffer <> nil) and (FMemo.Plain = LBuffer.Text) then
  begin
    FBuffer := LBuffer;
    FMemo.History := LBuffer.History;
  end
  else
  begin
    LoadTopicText;
    TextsChanged;
  end;
  UpdatePreview;
  UpdateStatus;
end;

procedure TMainForm.FlushText;
begin
  if not FTextChanged then
    Exit;
  FTextChanged := False;
  if FBuffer <> nil then
    FBuffer.Text := FMemo.Plain;
end;

/// <summary>Asks what a new file name means for the text; False = cancelled.</summary>
function TMainForm.ConfirmFileChange(const AData: TCWSHelpTopicData;
  out AMoveText: Boolean): Boolean;
begin
  AMoveText := True;
  case FModel.FileChange(FTopic, AData.FileName) of
    hfcExisting:
      Result := CWSHelpAsk(Self, Format('"%s" exists already', [AData.FileName.Trim]),
        'The topic will show the text of that file. The file that the topic has now stays ' +
        'on disk.', ['Use the existing file', 'Cancel']) = 0;
    hfcMoveOnDisk:
      case CWSHelpAsk(Self, Format('Rename "%s"?', [FTopic.FileName]),
        Format('With the next Save the text goes to "%s" and the old file is deleted. Without ' +
        'renaming the old file stays and the topic starts with a new text.',
        [AData.FileName.Trim]), ['Rename', 'Start a new file', 'Cancel']) of
        0: Result := True;
        1:
          begin
            AMoveText := False;
            Result := True;
          end;
      else
        Result := False;
      end;
    hfcToGroup:
      Result := CWSHelpAsk(Self, 'Make the topic a group without text?',
        Format('"%s" is not deleted, but it is not part of the help any more.',
        [FTopic.FileName]), ['Make a group', 'Cancel']) = 0;
  else
    Result := True;
  end;
end;

function TMainForm.ConfirmLinks(const APlan: TCWSHelpLinkPlan;
  out AUpdate: Boolean): Boolean;
var
  LSkipped: string;
begin
  AUpdate := False;
  Result := True;
  if APlan.IsEmpty then
    Exit;
  LSkipped := '';
  if APlan.SkippedFiles <> nil then
    LSkipped := 'Links in these files cannot be changed here: ' +
      string.Join(', ', APlan.SkippedFiles) + '.';
  if APlan.Edits = nil then
    Exit(CWSHelpAsk(Self, 'Links to the topic stay as they are', LSkipped +
      ' They may lead nowhere afterwards.', ['Continue', 'Cancel']) = 0);
  if LSkipped <> '' then
    LSkipped := sLineBreak + sLineBreak + LSkipped;
  case CWSHelpAsk(Self, Format('Update %s in %s?', [CountOf(APlan.LinkCount, 'link'),
    CountOf(Length(APlan.Edits), 'topic')]), 'They depend on the id or the file name that ' +
    'changes, and may lead nowhere when they are left. The files are written with the next ' +
    'Save.' + LSkipped, ['Update', 'Leave', 'Cancel']) of
    0: AUpdate := True;
    1: ;
  else
    Result := False;
  end;
end;

function TMainForm.CommitProperties: Boolean;
var
  LData: TCWSHelpTopicData;
  LField: TCWSHelpTopicField;
  LMessage: string;
  LMoveText, LUpdate: Boolean;
  LPlan: TCWSHelpLinkPlan;
  LMissed: TArray<string>;
begin
  if (FTopic = nil) or not FFrame.Modified then
    Exit(True);
  LData := FFrame.Data;
  if not FModel.Validate(FTopic, LData, LField, LMessage) then
  begin
    FFrame.ShowProblem(LField, LMessage);
    ShowMessageText('The topic properties are not valid: correct or revert them.');
    Exit(False);
  end;
  FlushText;
  if not ConfirmFileChange(LData, LMoveText) then
    Exit(False);
  LMissed := nil;
  try
    LPlan := FModel.PlanLinks(FTopic, LData, LMoveText);
    if not ConfirmLinks(LPlan, LUpdate) then
      Exit(False);
    // the buffer that is shown may be freed
    StoreView;
    FMemo.History := nil;
    FModel.Apply(FTopic, LData, LMoveText);
    if LUpdate then
    begin
      LMissed := FModel.ApplyLinks(LPlan);
      TextsChanged;
    end;
  except
    on E: Exception do
    begin
      SyncText;
      CWSHelpShowMessage(Self, 'The properties could not be changed', E.Message);
      Exit(False);
    end;
  end;
  FFrame.Load(FModel.ReadTopic(FTopic));
  SyncText;
  UpdateCaptions;
  if LMissed <> nil then
    CWSHelpShowMessage(Self, 'Some links could not be updated', 'These files were changed by ' +
      'another program in the meantime: ' + string.Join(', ', LMissed))
  else if LUpdate then
    ShowMessageText(CountOf(LPlan.LinkCount, 'link') + ' updated in ' +
      CountOf(Length(LPlan.Edits), 'topic') + '.');
  Result := True;
end;

function TMainForm.CommitInput: Boolean;
begin
  FlushText;
  Result := CommitProperties;
end;

procedure TMainForm.FrameApply(Sender: TObject);
begin
  if not CWSHelpDialogOpen then
    CommitProperties;
end;

procedure TMainForm.FrameProblem(Sender: TObject);
begin
  ProblemBar.Message := FFrame.Problem;
  ProblemBar.IsOpen := FFrame.Problem <> '';
  if FFrame.Problem = '' then
    ShowMessageText('');
  LayoutPanes;
end;

procedure TMainForm.MemoChange(Sender: TObject);
begin
  FTextChanged := True;
  TextsChanged;
  // starts again with every key
  TimerPreview.Enabled := False;
  TimerPreview.Enabled := True;
end;

procedure TMainForm.TimerPreviewTimer(Sender: TObject);
begin
  if CWSHelpDialogOpen then
    Exit; // the next tick
  TimerPreview.Enabled := False;
  FlushText;
  UpdatePreview;
  UpdateCaptions;
  UpdateFindCount;
end;

procedure TMainForm.FormActivate(Sender: TObject);
begin
  // shows what another program did to a file without unsaved changes
  if FReady and FModel.IsOpen and (FTopic <> nil) and not FTextChanged and
    not CWSHelpDialogOpen then
  begin
    StoreView;
    SyncText;
  end;
end;

{ Text commands }

function TMainForm.CanEditText: Boolean;
begin
  Result := (FBuffer <> nil) and not FMemo.ReadOnly;
end;

procedure TMainForm.EditText(const AEdit: TCWSHelpTextEdit);
begin
  FMemo.ApplyEdit(AEdit);
  FMemo.SetFocus;
end;

procedure TMainForm.MemoTab(Sender: TObject; AOutdent: Boolean);
var
  LStart, LLength: Integer;
begin
  FMemo.GetSelection(LStart, LLength);
  if AOutdent then
    EditText(TCWSHelpMarkdown.Unindent(FMemo.Plain, LStart, LLength))
  else
    EditText(TCWSHelpMarkdown.Indent(FMemo.Plain, LStart, LLength));
end;

procedure TMainForm.FormatText(ACommand: TCWSHelpCommand);
const
  TableColumns = 3;
  TableRows = 2;
var
  LText: string;
  LStart, LLength: Integer;
begin
  LText := FMemo.Plain;
  FMemo.GetSelection(LStart, LLength);
  case ACommand of
    ecBold: EditText(TCWSHelpMarkdown.ToggleMark(LText, LStart, LLength, '**'));
    ecItalic: EditText(TCWSHelpMarkdown.ToggleMark(LText, LStart, LLength, '*'));
    ecCode: EditText(TCWSHelpMarkdown.ToggleCode(LText, LStart, LLength));
    ecHeading1..ecHeading3:
      EditText(TCWSHelpMarkdown.ToggleHeading(LText, LStart, LLength,
        Ord(ACommand) - Ord(ecHeading1) + 1));
    ecBullets: EditText(TCWSHelpMarkdown.ToggleList(LText, LStart, LLength, hlkBullets));
    ecNumbers: EditText(TCWSHelpMarkdown.ToggleList(LText, LStart, LLength, hlkNumbers));
    ecTable:
      EditText(TCWSHelpMarkdown.InsertTable(LText, LStart, LLength, TableColumns, TableRows));
    ecLink:
      EditText(TCWSHelpMarkdown.InsertLink(LText, LStart, LLength, 'link text', 'https://',
        True));
  end;
end;

procedure TMainForm.InsertTopicLink;
var
  LStart, LLength: Integer;
  LCaption, LTarget: string;
begin
  FlushText;
  if not TLinkDialog.Pick(Self, FModel, LCaption, LTarget) then
    Exit;
  FMemo.GetSelection(LStart, LLength);
  EditText(TCWSHelpMarkdown.InsertLink(FMemo.Plain, LStart, LLength, LCaption, LTarget));
end;

procedure TMainForm.InsertImage;
begin
  OpenImageDialog.InitialDir := FModel.Folder;
  if OpenImageDialog.Execute then
    InsertImageFile(OpenImageDialog.FileName);
end;

procedure TMainForm.InsertImageFile(const AFile: string);
var
  LFile: string;
  LStart, LLength: Integer;
begin
  LFile := AFile;
  if not FModel.IsInFolder(LFile) then
  begin
    if CWSHelpAsk(Self, 'Copy the image to the help folder?', 'The image is outside of the ' +
      'help folder. A copy goes to the folder "img".', ['Copy', 'Cancel']) <> 0 then
      Exit;
    try
      LFile := FModel.ImportImage(LFile);
    except
      on E: Exception do
      begin
        CWSHelpShowMessage(Self, 'The image could not be copied', E.Message);
        Exit;
      end;
    end;
  end;
  FMemo.GetSelection(LStart, LLength);
  EditText(TCWSHelpMarkdown.InsertImage(FMemo.Plain, LStart, LLength,
    ChangeFileExt(ExtractFileName(LFile), ''), FModel.RelativeLink(FTopic, LFile)));
end;

{ Tree }

/// <summary>Fills the tree after the structure changed and shows ASelect.</summary>
procedure TMainForm.RebuildTree(ASelect: TCWSHelpTopic);
begin
  if FModel.IsOpen then
    FTree.Rebuild(FModel.Project, ASelect)
  else
    FTree.Rebuild(nil, nil);
  if ASelect <> FTopic then
    ShowTopic(ASelect);
  UpdateCaptions;
end;

procedure TMainForm.TreeMarks(Sender: TObject; ATopic: TCWSHelpTopic; out AHome,
  AModified: Boolean);
begin
  AHome := FModel.IsHome(ATopic);
  AModified := FModel.TopicModified(ATopic);
end;

/// <summary>Marks changed topics and the home topic.</summary>
procedure TMainForm.UpdateCaptions;
var
  LText: string;
begin
  FTree.UpdateMarks;
  LText := AppTitle;
  if FModel.IsOpen then
    LText := FModel.Project.Title + ' [' + FModel.Folder + '] - ' + LText;
  if FModel.Modified then
    LText := '* ' + LText;
  if Caption <> LText then
    Caption := LText;
end;

procedure TMainForm.TreeSelecting(Sender: TObject; ATopic: TCWSHelpTopic;
  var AAllow: Boolean);
begin
  AAllow := CommitInput and FModel.HasTopic(ATopic);
end;

procedure TMainForm.TreeSelect(Sender: TObject; ATopic: TCWSHelpTopic);
begin
  TimerPreview.Enabled := False;
  ShowMessageText('');
  ShowTopic(ATopic);
  UpdateCaptions;
end;

procedure TMainForm.TreeKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
var
  LCommand: TCWSHelpCommand;
begin
  LCommand := ecLine;
  if Shift = [ssCtrl] then
    case Key of
      vkUp: LCommand := ecMoveUp;
      vkDown: LCommand := ecMoveDown;
      vkLeft: LCommand := ecOutdent;
      vkRight: LCommand := ecIndent;
    end
  else if Shift = [] then
    case Key of
      vkInsert: LCommand := ecAddTopic;
      vkDelete: LCommand := ecRemove;
    end;
  if LCommand = ecLine then
    Exit;
  Key := 0;
  FCommands.Execute(LCommand);
end;

procedure TMainForm.AddTopic(ACommand: TCWSHelpCommand);
const
  Prompts: array[Boolean] of string = ('Title of the new topic', 'Title of the new group');
var
  LTitle: string;
  LParent, LTopic: TCWSHelpTopic;
  LIndex: Integer;
begin
  if not CommitInput then
    Exit;
  LTitle := '';
  if not CWSHelpInput(Self, 'Add to the contents', Prompts[ACommand = ecAddGroup], LTitle) then
    Exit;
  LParent := nil;
  LIndex := -1;
  if ACommand = ecAddChild then
    LParent := FTopic
  else if FTopic <> nil then
  begin
    LParent := FTopic.Parent;
    LIndex := FTopic.IndexInParent + 1;
  end;
  LTopic := FModel.AddTopic(LParent, LIndex, LTitle.Trim, ACommand = ecAddGroup);
  RebuildTree(LTopic);
  if CanEditText then
  begin
    FMemo.Select(Length(FMemo.Plain), 0);
    FMemo.SetFocus;
  end;
end;

procedure TMainForm.AskRemoveTopic;
var
  LText: string;
begin
  // input in the properties of a topic that goes away needs no check
  FlushText;
  LText := 'The topic is taken out of the contents only. Its file stays on disk.';
  if FTopic.ChildCount > 0 then
    LText := 'The topic and everything below it are taken out of the contents only. Their ' +
      'files stay on disk.';
  if CWSHelpAsk(Self, Format('Remove "%s" from the contents?', [FTopic.Title]), LText,
    ['Remove', 'Cancel']) = 0 then
    RemoveTopic(FTopic);
end;

procedure TMainForm.RemoveTopic(ATopic: TCWSHelpTopic);
var
  LNext: TCWSHelpTopic;
  LIndex: Integer;
begin
  // the next topic on this level, else the previous one, else the parent
  LIndex := ATopic.IndexInParent;
  LNext := ATopic.Parent;
  if ATopic.Parent = nil then
  begin
    if LIndex + 1 < FModel.Project.RootCount then
      LNext := FModel.Project.Roots[LIndex + 1]
    else if LIndex > 0 then
      LNext := FModel.Project.Roots[LIndex - 1];
  end
  else if LIndex + 1 < ATopic.Parent.ChildCount then
    LNext := ATopic.Parent[LIndex + 1]
  else if LIndex > 0 then
    LNext := ATopic.Parent[LIndex - 1];
  // nothing may point to the topic while it is freed
  ShowTopic(nil);
  FPreviewTopic := nil;
  FModel.RemoveTopic(ATopic);
  RebuildTree(LNext);
end;

procedure TMainForm.MoveTopic(ACommand: TCWSHelpCommand);
begin
  if not CommitInput then
    Exit;
  case ACommand of
    ecMoveUp: FModel.Move(FTopic, -1);
    ecMoveDown: FModel.Move(FTopic, 1);
    ecOutdent: FModel.Outdent(FTopic);
    ecIndent: FModel.Indent(FTopic);
  end;
  RebuildTree(FTopic);
end;

procedure TMainForm.TreeCanDrop(Sender: TObject; ATopic, ATarget: TCWSHelpTopic;
  var AAllow: Boolean);
begin
  AAllow := FModel.CanDrop(ATopic, ATarget);
end;

procedure TMainForm.TreeDrop(Sender: TObject; ATopic, ATarget: TCWSHelpTopic;
  AMode: TCWSHelpDropMode);
begin
  if CWSHelpDialogOpen or not CommitInput then
    Exit;
  FModel.Drop(ATopic, ATarget, AMode);
  RebuildTree(ATopic);
end;

{ Preview }

procedure TMainForm.UpdatePreview;
var
  LText: string;
  LX, LY: Single;
begin
  if FBuffer <> nil then
    LText := FBuffer.Text
  else if FTopic <> nil then
    LText := GroupText
  else
    LText := '';
  LX := FViewer.ScrollX;
  LY := FViewer.ScrollY;
  if FTopic <> FPreviewTopic then
  begin
    LX := 0;
    LY := 0;
  end;
  FPreviewTopic := FTopic;
  FViewer.Markdown := LText;
  FViewer.ScrollTo(LX, LY);
end;

procedure TMainForm.ViewerLinkClick(Sender: TObject; const ATarget: TCWSHelpLinkTarget;
  var AHandled: Boolean);
var
  LTopic: TCWSHelpTopic;
  LAnchor: string;
begin
  // headings of this page and web pages: the viewer does it
  AHandled := not (ATarget.Kind in [hlkAnchor, hlkExternal]);
  if not AHandled then
    Exit;
  if FModel.IsOpen and FModel.ResolveLink(FTopic, ATarget, LTopic, LAnchor) then
    GoTopic(LTopic, LAnchor)
  else if ATarget.Kind = hlkApp then
    ShowMessageText('Link to the application: ' + ATarget.Url)
  else
    ShowMessageText('The link has no topic in this project: ' + ATarget.Url);
end;

procedure TMainForm.ViewerResolveImage(Sender: TObject; const ASource: string;
  var AFileName: string; var AStream: TStream);
begin
  if FModel.IsOpen and (FTopic <> nil) then
    AStream := FModel.OpenImage(FTopic, ASource);
end;

{ Status }

procedure TMainForm.UpdateStatus;
var
  LFile, LFormat: string;
begin
  LFile := '';
  LFormat := '';
  if FBuffer <> nil then
  begin
    LFile := FBuffer.FileName;
    if not FBuffer.DiskExists then
      LFile := LFile + '  (not on disk)';
    LFormat := FBuffer.Format.Description;
  end;
  StatusFile.Text := LFile;
  StatusFormat.Text := LFormat;
  UpdateCaret;
end;

procedure TMainForm.UpdateCaret;
var
  LText: string;
  LLine, LColumn: Integer;
begin
  LText := '';
  if FBuffer <> nil then
  begin
    FMemo.GetCaret(LLine, LColumn);
    LText := Format('Ln %d, Col %d', [LLine, LColumn]);
  end;
  if StatusCaret.Text <> LText then
  begin
    StatusCaret.Text := LText;
    UpdateFindCount;
  end;
end;

procedure TMainForm.ShowMessageText(const AText: string);
begin
  StatusMessage.Text := AText;
end;

end.
