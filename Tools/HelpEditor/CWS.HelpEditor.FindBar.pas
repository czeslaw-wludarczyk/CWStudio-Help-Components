unit CWS.HelpEditor.FindBar;

{ The bar above the text for find and replace. It only collects the input; the form
  searches and tells the bar the number of matches. }

interface

uses
  System.Classes, System.UITypes, FMX.Types, FMX.Controls,
  CWSFMX.WinUI.Graphics, CWSFMX.WinUI.Panel, CWSFMX.WinUI.TextBox, CWSFMX.WinUI.CheckBox,
  CWSFMX.WinUI.ComboBox, CWSFMX.WinUI.TextBlock, CWSFMX.WinUI.Button,
  CWS.HelpEditor.Search, CWS.HelpEditor.Commands;

type
  TCWSHelpFindBar = class(TCWSFMXPanel)
  private
    FEditFind: TCWSFMXTextBox;
    FEditReplace: TCWSFMXTextBox;
    FCheckCase: TCWSFMXCheckBox;
    FCheckWord: TCWSFMXCheckBox;
    FComboScope: TCWSFMXComboBox;
    FLabelCount: TCWSFMXTextBlock;
    FButtonPrevious: TCWSFMXButton;
    FButtonNext: TCWSFMXButton;
    FButtonClose: TCWSFMXButton;
    FButtonReplace: TCWSFMXButton;
    FButtonReplaceAll: TCWSFMXButton;
    FReplaceVisible: Boolean;
    FUpdating: Boolean;
    FOnOptionsChange: TNotifyEvent;
    FOnSubmit: TNotifyEvent;
    FOnReplace: TNotifyEvent;
    FOnReplaceAll: TNotifyEvent;
    FOnSizeChange: TNotifyEvent;
    function NewButton(const AText: string; AOnClick: TNotifyEvent): TCWSFMXButton;
    function NewCheckBox(const AText: string): TCWSFMXCheckBox;
    function NewEdit(const APrompt: string): TCWSFMXTextBox;
    procedure OptionsChange(Sender: TObject);
    procedure ReplaceClick(Sender: TObject);
    procedure ReplaceAllClick(Sender: TObject);
    procedure EditKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
      Shift: TShiftState);
    procedure LayoutControls;
    procedure SetReplaceVisible(AValue: Boolean);
    function GetOptions: TCWSHelpSearchOptions;
    function GetAllTopics: Boolean;
    function GetNewText: string;
    function GetCountText: string;
    procedure SetCountText(const AValue: string);
  protected
    procedure Resize; override;
  public
    constructor Create(AOwner: TComponent); override;
    /// <summary>The buttons previous, next and close run commands.</summary>
    procedure AddCommands(ACommands: TCWSHelpCommands);
    /// <summary>Puts the focus into the find box. AText '' = keep the text.</summary>
    procedure Activate(const AText: string);
    /// <summary>Enabled state of the replace buttons.</summary>
    procedure AllowReplace(AOne, AAll: Boolean);
    /// <summary>Height for a width: the controls take a second row when it is
    /// narrow.</summary>
    function HeightFor(AWidth: Single): Single;
    /// <summary>The focus is in the bar, and Escape is not needed for its list.</summary>
    function WantsEscape: Boolean;
    property Options: TCWSHelpSearchOptions read GetOptions;
    property AllTopics: Boolean read GetAllTopics;
    property NewText: string read GetNewText;
    property ReplaceVisible: Boolean read FReplaceVisible write SetReplaceVisible;
    property CountText: string read GetCountText write SetCountText;
    /// <summary>Text, case, words or scope changed.</summary>
    property OnOptionsChange: TNotifyEvent read FOnOptionsChange write FOnOptionsChange;
    /// <summary>Enter in the find box.</summary>
    property OnSubmit: TNotifyEvent read FOnSubmit write FOnSubmit;
    property OnReplace: TNotifyEvent read FOnReplace write FOnReplace;
    property OnReplaceAll: TNotifyEvent read FOnReplaceAll write FOnReplaceAll;
    /// <summary>HeightFor has another result now.</summary>
    property OnSizeChange: TNotifyEvent read FOnSizeChange write FOnSizeChange;
  end;

implementation

uses
  System.SysUtils, System.Math, FMX.Forms;

const
  RowHeight = 40;
  ControlHeight = 32;
  Gap = 6;
  CheckWidth = 108;
  CountWidth = 84;
  IconWidth = 30;
  ScopeWidth = 124;
  ReplaceWidth = 82;
  ReplaceAllWidth = 96;
  /// From here on all options are in the first row.
  WideWidth = 700;
  ScopeTopic = 0;

{ TCWSHelpFindBar }

constructor TCWSHelpFindBar.Create(AOwner: TComponent);
begin
  inherited;
  Surface := wsfLayer;
  FEditFind := NewEdit('Find');
  FEditFind.OnChangeTracking := OptionsChange;
  FLabelCount := TCWSFMXTextBlock.Create(Self);
  FLabelCount.AutoSize := False;
  FLabelCount.Text := '';
  FLabelCount.Style := tbsCaption;
  FLabelCount.TextWrapping := twNoWrap;
  FLabelCount.VertAlignment := TTextAlign.Center;
  FLabelCount.Parent := Self;
  FCheckCase := NewCheckBox('Match case');
  FCheckWord := NewCheckBox('Whole word');
  FComboScope := TCWSFMXComboBox.Create(Self);
  FComboScope.Parent := Self;
  FComboScope.Items.Add('This topic');
  FComboScope.Items.Add('All topics');
  FComboScope.ItemIndex := ScopeTopic;
  FComboScope.OnChange := OptionsChange;
  FEditReplace := NewEdit('Replace with');
  FButtonReplace := NewButton('Replace', ReplaceClick);
  FButtonReplaceAll := NewButton('Replace all', ReplaceAllClick);
  SetReplaceVisible(False);
end;

function TCWSHelpFindBar.NewEdit(const APrompt: string): TCWSFMXTextBox;
begin
  Result := TCWSFMXTextBox.Create(Self);
  Result.PlaceholderText := APrompt;
  Result.OnKeyDown := EditKeyDown;
  Result.Parent := Self;
end;

function TCWSHelpFindBar.NewCheckBox(const AText: string): TCWSFMXCheckBox;
begin
  Result := TCWSFMXCheckBox.Create(Self);
  Result.AutoSize := False;
  Result.Text := AText;
  Result.OnChange := OptionsChange;
  Result.Parent := Self;
end;

function TCWSHelpFindBar.NewButton(const AText: string;
  AOnClick: TNotifyEvent): TCWSFMXButton;
begin
  Result := TCWSFMXButton.Create(Self);
  Result.AutoSize := False;
  Result.Text := AText;
  Result.OnClick := AOnClick;
  Result.Parent := Self;
end;

procedure TCWSHelpFindBar.AddCommands(ACommands: TCWSHelpCommands);
begin
  FButtonPrevious := ACommands.AddButton(Self, ecFindPrevious);
  FButtonNext := ACommands.AddButton(Self, ecFindNext);
  FButtonClose := ACommands.AddButton(Self, ecCloseFind);
  LayoutControls;
end;

procedure TCWSHelpFindBar.Resize;
begin
  inherited;
  LayoutControls;
end;

function TCWSHelpFindBar.HeightFor(AWidth: Single): Single;
begin
  Result := RowHeight * (1 + Ord(AWidth < WideWidth) + Ord(FReplaceVisible)) + Gap;
end;

procedure TCWSHelpFindBar.LayoutControls;
var
  LX, LTop, LRight: Single;

  procedure Place(AControl: TControl; AWidth: Single);
  begin
    AControl.SetBounds(LX, LTop, AWidth, ControlHeight);
    LX := LX + AWidth + Gap;
  end;

  procedure PlaceOptions;
  begin
    Place(FCheckCase, CheckWidth);
    Place(FCheckWord, CheckWidth);
    Place(FComboScope, EnsureRange(Width - Gap - LX, 60, ScopeWidth));
  end;

var
  LIsWide: Boolean;
  LEditWidth: Single;
begin
  if FButtonClose = nil then
    Exit;
  LIsWide := Width >= WideWidth;
  LRight := CountWidth + 3 * IconWidth + 5 * Gap;
  if LIsWide then
    LRight := LRight + 2 * CheckWidth + ScopeWidth + 3 * Gap;
  LEditWidth := Max(60, Width - 2 * Gap - LRight);
  LTop := Gap + 1;
  LX := Gap;
  Place(FEditFind, LEditWidth);
  Place(FLabelCount, CountWidth);
  Place(FButtonPrevious, IconWidth);
  Place(FButtonNext, IconWidth);
  if LIsWide then
    PlaceOptions;
  LX := Width - Gap - IconWidth;
  Place(FButtonClose, IconWidth);
  if not LIsWide then
  begin
    LX := Gap;
    LTop := LTop + RowHeight;
    PlaceOptions;
  end;
  LX := Gap;
  LTop := LTop + RowHeight;
  Place(FEditReplace, Min(LEditWidth, Max(60,
    Width - 4 * Gap - ReplaceWidth - ReplaceAllWidth)));
  Place(FButtonReplace, ReplaceWidth);
  Place(FButtonReplaceAll, ReplaceAllWidth);
end;

procedure TCWSHelpFindBar.SetReplaceVisible(AValue: Boolean);
begin
  FReplaceVisible := AValue;
  FEditReplace.Visible := AValue;
  FButtonReplace.Visible := AValue;
  FButtonReplaceAll.Visible := AValue;
  if Assigned(FOnSizeChange) then
    FOnSizeChange(Self);
end;

procedure TCWSHelpFindBar.Activate(const AText: string);
begin
  if AText <> '' then
  begin
    // the selected text is a match already: nothing has to be searched
    FUpdating := True;
    try
      FEditFind.Text := AText;
    finally
      FUpdating := False;
    end;
  end;
  FEditFind.SetFocus;
  FEditFind.SelectAll;
end;

procedure TCWSHelpFindBar.AllowReplace(AOne, AAll: Boolean);
begin
  FButtonReplace.Enabled := AOne;
  FButtonReplaceAll.Enabled := AAll;
end;

function TCWSHelpFindBar.WantsEscape: Boolean;
var
  LFocused: TObject;
begin
  Result := False;
  if not Visible or (Root = nil) or FComboScope.IsDroppedDown then
    Exit;
  if Root.Focused = nil then
    Exit;
  LFocused := Root.Focused.GetObject;
  Result := (LFocused is TFmxObject) and IsChild(TFmxObject(LFocused));
end;

function TCWSHelpFindBar.GetOptions: TCWSHelpSearchOptions;
begin
  Result := TCWSHelpSearchOptions.Create(FEditFind.Text, FCheckCase.Checked,
    FCheckWord.Checked);
end;

function TCWSHelpFindBar.GetAllTopics: Boolean;
begin
  Result := FComboScope.ItemIndex > ScopeTopic;
end;

function TCWSHelpFindBar.GetNewText: string;
begin
  Result := FEditReplace.Text;
end;

function TCWSHelpFindBar.GetCountText: string;
begin
  Result := FLabelCount.Text;
end;

procedure TCWSHelpFindBar.SetCountText(const AValue: string);
begin
  if FLabelCount.Text <> AValue then
    FLabelCount.Text := AValue;
end;

procedure TCWSHelpFindBar.OptionsChange(Sender: TObject);
const
  Prompts: array[Boolean] of string = ('Find', 'Find in all topics: Enter lists the matches');
begin
  if FUpdating or (FComboScope = nil) then
    Exit;
  if Sender = FComboScope then
    FEditFind.PlaceholderText := Prompts[AllTopics];
  if Assigned(FOnOptionsChange) then
    FOnOptionsChange(Self);
end;

procedure TCWSHelpFindBar.ReplaceClick(Sender: TObject);
begin
  if Assigned(FOnReplace) then
    FOnReplace(Self);
end;

procedure TCWSHelpFindBar.ReplaceAllClick(Sender: TObject);
begin
  if Assigned(FOnReplaceAll) then
    FOnReplaceAll(Self);
end;

procedure TCWSHelpFindBar.EditKeyDown(Sender: TObject; var Key: Word; var KeyChar: WideChar;
  Shift: TShiftState);
begin
  if (Key <> vkReturn) or (ssAlt in Shift) or (ssCtrl in Shift) then
    Exit;
  Key := 0;
  KeyChar := #0;
  if Sender = FEditReplace then
    ReplaceClick(Sender)
  else if ssShift in Shift then
    FButtonPrevious.OnClick(FButtonPrevious)
  else if Assigned(FOnSubmit) then
    FOnSubmit(Self);
end;

end.
