unit CWS.HelpEditor.Commands;

{ The commands of the editor in one table: texts, icons and shortcuts. The menus
  and tool bars are filled from it; a change of Enabled or Checked goes to all of
  them. The CWStudio components have no Action property, so this replaces an
  action list. }

interface

uses
  System.Classes, System.UITypes, System.Generics.Collections,
  FMX.Types, FMX.Controls, FMX.Menus,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.Button, CWSFMX.WinUI.CommandBar, CWSFMX.WinUI.PopupMenu;

type
  TCWSHelpCommand = (ecLine, // a separator
    ecNew, ecOpen, ecRecent, ecSave, ecTitle, ecCheck, ecExport, ecExit,
    ecAddTopic, ecAddChild, ecAddGroup, ecRemove, ecMoveUp, ecMoveDown, ecOutdent, ecIndent,
    ecUndo, ecRedo, ecCut, ecCopy, ecPaste, ecSelectAll,
    ecFind, ecReplace, ecFindNext, ecFindPrevious, ecCloseFind,
    ecHeading1, ecHeading2, ecHeading3, ecBold, ecItalic, ecCode, ecLink, ecTopicLink, ecImage,
    ecBullets, ecNumbers, ecTable, ecWordWrap, ecIssues, ecResults,
    ecHelp, ecEnglish, ecPolish, ecAbout);

  TCWSHelpCommandEvent = procedure(Sender: TObject; ACommand: TCWSHelpCommand) of object;

  TCWSHelpCommands = class(TComponent)
  private
    FEnabled: array[TCWSHelpCommand] of Boolean;
    FChecked: array[TCWSHelpCommand] of Boolean;
    FItems: TList<TMenuItem>;
    FButtons: TList<TCWSFMXButton>;
    FBars: TList<TCWSFMXCommandBar>;
    FCheckedFill: TAlphaColor;
    FOnExecute: TCWSHelpCommandEvent;
    function GetEnabled(ACommand: TCWSHelpCommand): Boolean;
    procedure SetEnabled(ACommand: TCWSHelpCommand; AValue: Boolean);
    function GetChecked(ACommand: TCWSHelpCommand): Boolean;
    procedure SetChecked(ACommand: TCWSHelpCommand; AValue: Boolean);
    procedure SetCheckedFill(AValue: TAlphaColor);
    procedure Click(Sender: TObject);
    procedure BarClick(Sender: TObject);
    procedure SetIcon(ACommand: TCWSHelpCommand; AButton: TCWSFMXButton);
  protected
    procedure Notification(AComponent: TComponent; AOperation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// <summary>Appends items to a menu item or a popup menu. They are owned by
    /// AParent.</summary>
    procedure FillMenu(AParent: TFmxObject; const ACommands: array of TCWSHelpCommand);
    function ItemOf(ACommand: TCWSHelpCommand): TMenuItem;
    /// <summary>Icon and text side by side.</summary>
    procedure FillBar(ABar: TCWSFMXCommandBar; const ACommands: array of TCWSHelpCommand);
    /// <summary>Subtle button with the icon only; it does not take the focus.</summary>
    function AddButton(AParent: TFmxObject; ACommand: TCWSHelpCommand): TCWSFMXButton;
    /// <summary>Command of a key that works anywhere in the window, or ecLine.</summary>
    function FindKey(AKey: Word; AShift: TShiftState): TCWSHelpCommand;
    /// <summary>Runs an enabled command.</summary>
    procedure Execute(ACommand: TCWSHelpCommand);
    property Enabled[ACommand: TCWSHelpCommand]: Boolean read GetEnabled write SetEnabled;
    property Checked[ACommand: TCWSHelpCommand]: Boolean read GetChecked write SetChecked;
    /// <summary>Fill of the button of a checked command.</summary>
    property CheckedFill: TAlphaColor read FCheckedFill write SetCheckedFill;
    property OnExecute: TCWSHelpCommandEvent read FOnExecute write FOnExecute;
  end;

  /// <summary>A row of icon buttons. Buttons that do not fit are in the menu of a
  /// "more" button at the end.</summary>
  TCWSHelpToolRow = class(TControl)
  private
    FCommands: TCWSHelpCommands;
    FButtons: TList<TControl>; // nil = a gap
    FMore: TCWSFMXButton;
    FMoreMenu: TCWSFMXPopupMenu;
    procedure MoreClick(Sender: TObject);
    procedure LayoutButtons;
  protected
    procedure Resize; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Fill(ACommands: TCWSHelpCommands; const AButtons: array of TCWSHelpCommand);
  end;

function CWSHelpCommandText(ACommand: TCWSHelpCommand): string;

implementation

uses
  System.SysUtils, System.Types,
  CWSFMX.WinUI.Graphics;

type
  TCommandInfo = record
    Text: string;
    /// Of the icon font, or a short text.
    Glyph: string;
    /// As in TShortCut; 0 = none.
    Key: Word;
    /// The key belongs to the text field with the focus.
    IsLocal: Boolean;
  end;

  /// <summary>The padding of the library button leaves 12 of 34 pixels and would cut the
  /// icon off.</summary>
  TIconButton = class(TCWSFMXButton)
  protected
    procedure PaintContent(const AContent: TRectF; const AState: TCWSFMXButtonState;
      const AForeground: TAlphaColor); override;
  end;

  /// <summary>Shows its shortcut only: the form handles the keys, so that Ctrl+C
  /// in a text field is not taken by the menu.</summary>
  TShownItem = class(TCWSFMXMenuItem)
  protected
    procedure DialogKey(var Key: Word; Shift: TShiftState); override;
  end;

const
  ButtonWidth = 30;
  ButtonHeight = 32;
  ButtonSpace = 1;
  CtrlKey = $4000; // scCtrl, scShift
  ShiftKey = $2000;
  GapWidth = 9;
  IconSize = 16;
  MoreGlyph = #$E712;

  Infos: array[TCWSHelpCommand] of TCommandInfo = (
    (Text: '-'),
    (Text: '&New project...'; Glyph: #$E8A5; Key: CtrlKey + Ord('N')),
    (Text: '&Open folder...'; Glyph: #$E8E5; Key: CtrlKey + Ord('O')),
    (Text: 'Open &recent'),
    (Text: '&Save'; Glyph: #$E74E; Key: CtrlKey + Ord('S')),
    (Text: 'Project &title...'),
    (Text: '&Check'; Glyph: #$E73E; Key: vkF7),
    (Text: '&Export as zip...'; Glyph: #$EDE1),
    (Text: 'E&xit'),
    (Text: '&New topic...'; Glyph: #$E710; Key: CtrlKey + Ord('T')),
    (Text: 'New &subtopic...'; Glyph: #$ECC8),
    (Text: 'New &group...'; Glyph: #$E8F4),
    (Text: '&Remove...'; Glyph: #$E74D),
    (Text: 'Move &up'; Glyph: #$E74A),
    (Text: 'Move &down'; Glyph: #$E74B),
    (Text: 'Move one level &out'; Glyph: #$E72B),
    (Text: 'Move one level &in'; Glyph: #$E72A),
    (Text: '&Undo'; Glyph: #$E7A7; Key: CtrlKey + Ord('Z'); IsLocal: True),
    (Text: '&Redo'; Glyph: #$E7A6; Key: CtrlKey + Ord('Y'); IsLocal: True),
    (Text: 'Cu&t'; Glyph: #$E8C6; Key: CtrlKey + Ord('X'); IsLocal: True),
    (Text: '&Copy'; Glyph: #$E8C8; Key: CtrlKey + Ord('C'); IsLocal: True),
    (Text: '&Paste'; Glyph: #$E77F; Key: CtrlKey + Ord('V'); IsLocal: True),
    (Text: 'Select &all'; Key: CtrlKey + Ord('A'); IsLocal: True),
    (Text: '&Find...'; Glyph: #$E721; Key: CtrlKey + Ord('F')),
    (Text: 'R&eplace...'; Glyph: #$E8AB; Key: CtrlKey + Ord('H')),
    (Text: 'Find &next'; Glyph: #$E70D; Key: vkF3),
    (Text: 'Find pre&vious'; Glyph: #$E70E; Key: ShiftKey + vkF3),
    (Text: 'Close'; Glyph: #$E711; Key: vkEscape; IsLocal: True),
    (Text: 'Heading &1'; Glyph: 'H1'; Key: CtrlKey + Ord('1')),
    (Text: 'Heading &2'; Glyph: 'H2'; Key: CtrlKey + Ord('2')),
    (Text: 'Heading &3'; Glyph: 'H3'; Key: CtrlKey + Ord('3')),
    (Text: '&Bold'; Glyph: #$E8DD; Key: CtrlKey + Ord('B')),
    (Text: '&Italic'; Glyph: #$E8DB; Key: CtrlKey + Ord('I')),
    (Text: '&Code'; Glyph: #$E943),
    (Text: '&Link'; Glyph: #$E71B; Key: CtrlKey + Ord('K')),
    (Text: 'Link to &topic...'; Glyph: #$E82D; Key: CtrlKey + ShiftKey + Ord('K')),
    (Text: 'I&mage...'; Glyph: #$EB9F),
    (Text: 'B&ulleted list'; Glyph: #$E8FD),
    (Text: '&Numbered list'; Glyph: '1.'),
    (Text: 'T&able'; Glyph: #$E80A),
    (Text: '&Word wrap'; Glyph: #$E751),
    (Text: '&Issues'; Glyph: #$E7BA),
    (Text: '&Search results'; Glyph: #$E721),
    (Text: '&Help contents'; Glyph: #$E897; Key: vkF1),
    (Text: '&English'),
    (Text: '&Polski'),
    (Text: '&About...'; Glyph: #$E946));

function IsTextGlyph(const AGlyph: string): Boolean;
begin
  Result := (AGlyph <> '') and (AGlyph[1] < #$E000);
end;

function CWSHelpCommandText(ACommand: TCWSHelpCommand): string;
begin
  Result := StringReplace(Infos[ACommand].Text, '&', '', []);
end;

function KeyName(AKey: Word): string;
begin
  Result := '';
  if AKey and CtrlKey <> 0 then
    Result := 'Ctrl+';
  if AKey and ShiftKey <> 0 then
    Result := Result + 'Shift+';
  AKey := AKey and $FF;
  case AKey of
    vkF1..vkF12: Result := Result + 'F' + (AKey - vkF1 + 1).ToString;
    vkEscape: Result := Result + 'Esc';
  else
    Result := Result + Char(AKey);
  end;
end;

function HintOf(ACommand: TCWSHelpCommand): string;
begin
  Result := CWSHelpCommandText(ACommand).Replace('...', '');
  if Infos[ACommand].Key <> 0 then
    Result := Result + ' (' + KeyName(Infos[ACommand].Key) + ')';
end;

{ TIconButton }

procedure TIconButton.PaintContent(const AContent: TRectF; const AState: TCWSFMXButtonState;
  const AForeground: TAlphaColor);
begin
  inherited PaintContent(RectF(1, AContent.Top, Width - 1, AContent.Bottom), AState,
    AForeground);
end;

{ TShownItem }

procedure TShownItem.DialogKey(var Key: Word; Shift: TShiftState);
begin
  // see the class
end;

{ TCWSHelpCommands }

constructor TCWSHelpCommands.Create(AOwner: TComponent);
var
  LCommand: TCWSHelpCommand;
begin
  inherited;
  FItems := TList<TMenuItem>.Create;
  FButtons := TList<TCWSFMXButton>.Create;
  FBars := TList<TCWSFMXCommandBar>.Create;
  for LCommand := Low(LCommand) to High(LCommand) do
    FEnabled[LCommand] := True;
end;

destructor TCWSHelpCommands.Destroy;
begin
  FBars.Free;
  FButtons.Free;
  FreeAndNil(FItems);
  inherited;
end;

procedure TCWSHelpCommands.Notification(AComponent: TComponent; AOperation: TOperation);
begin
  inherited;
  if (AOperation = opRemove) and (FItems <> nil) and (AComponent is TMenuItem) then
    FItems.Remove(TMenuItem(AComponent));
end;

function TCWSHelpCommands.GetEnabled(ACommand: TCWSHelpCommand): Boolean;
begin
  Result := FEnabled[ACommand];
end;

procedure TCWSHelpCommands.SetEnabled(ACommand: TCWSHelpCommand; AValue: Boolean);
var
  LItem: TMenuItem;
  LButton: TCWSFMXButton;
  LBar: TCWSFMXCommandBar;
  LIndex: Integer;
begin
  if FEnabled[ACommand] = AValue then
    Exit;
  FEnabled[ACommand] := AValue;
  for LItem in FItems do
    if LItem.Tag = Ord(ACommand) then
      LItem.Enabled := AValue;
  for LButton in FButtons do
    if LButton.Tag = Ord(ACommand) then
      LButton.Enabled := AValue;
  for LBar in FBars do
    for LIndex := 0 to LBar.PrimaryCommands.Count - 1 do
      if LBar.PrimaryCommands[LIndex].Tag = Ord(ACommand) then
        LBar.PrimaryCommands[LIndex].Enabled := AValue;
end;

function TCWSHelpCommands.GetChecked(ACommand: TCWSHelpCommand): Boolean;
begin
  Result := FChecked[ACommand];
end;

procedure TCWSHelpCommands.SetChecked(ACommand: TCWSHelpCommand; AValue: Boolean);
var
  LItem: TMenuItem;
begin
  if FChecked[ACommand] = AValue then
    Exit;
  FChecked[ACommand] := AValue;
  for LItem in FItems do
    if LItem.Tag = Ord(ACommand) then
      LItem.IsChecked := AValue;
  SetCheckedFill(FCheckedFill);
end;

procedure TCWSHelpCommands.SetCheckedFill(AValue: TAlphaColor);
var
  LButton: TCWSFMXButton;
begin
  FCheckedFill := AValue;
  for LButton in FButtons do
    if FChecked[TCWSHelpCommand(LButton.Tag)] then
      LButton.FillColor := AValue
    else
      LButton.FillColor := TAlphaColors.Null;
end;

procedure TCWSHelpCommands.Execute(ACommand: TCWSHelpCommand);
begin
  if FEnabled[ACommand] and Assigned(FOnExecute) then
    FOnExecute(Self, ACommand);
end;

procedure TCWSHelpCommands.Click(Sender: TObject);
begin
  Execute(TCWSHelpCommand((Sender as TComponent).Tag));
end;

procedure TCWSHelpCommands.BarClick(Sender: TObject);
begin
  Execute(TCWSHelpCommand((Sender as TCWSFMXAppBarCommand).Tag));
end;

procedure TCWSHelpCommands.FillMenu(AParent: TFmxObject;
  const ACommands: array of TCWSHelpCommand);
var
  LCommand: TCWSHelpCommand;
  LItem: TShownItem;
begin
  for LCommand in ACommands do
  begin
    LItem := TShownItem.Create(AParent);
    LItem.Tag := Ord(LCommand);
    LItem.Text := Infos[LCommand].Text;
    if not IsTextGlyph(Infos[LCommand].Glyph) then
      LItem.Icon.Glyph := Infos[LCommand].Glyph;
    if Infos[LCommand].Key <> 0 then
      LItem.ShortCut := Infos[LCommand].Key;
    LItem.Enabled := FEnabled[LCommand];
    LItem.IsChecked := FChecked[LCommand];
    if LCommand <> ecLine then
    begin
      LItem.OnClick := Click;
      FItems.Add(LItem);
      LItem.FreeNotification(Self);
    end;
    AParent.AddObject(LItem);
  end;
end;

function TCWSHelpCommands.ItemOf(ACommand: TCWSHelpCommand): TMenuItem;
begin
  for Result in FItems do
    if Result.Tag = Ord(ACommand) then
      Exit;
  Result := nil;
end;

procedure TCWSHelpCommands.FillBar(ABar: TCWSFMXCommandBar;
  const ACommands: array of TCWSHelpCommand);
var
  LCommand: TCWSHelpCommand;
  LItem: TCWSFMXAppBarCommand;
begin
  FBars.Add(ABar);
  for LCommand in ACommands do
  begin
    LItem := ABar.PrimaryCommands.Add;
    LItem.Tag := Ord(LCommand);
    if LCommand = ecLine then
    begin
      LItem.Kind := cbkSeparator;
      Continue;
    end;
    LItem.Text := CWSHelpCommandText(LCommand).Replace('...', '');
    LItem.Icon.Glyph := Infos[LCommand].Glyph;
    LItem.Hint := HintOf(LCommand);
    LItem.Enabled := FEnabled[LCommand];
    LItem.OnClick := BarClick;
  end;
end;

procedure TCWSHelpCommands.SetIcon(ACommand: TCWSHelpCommand; AButton: TCWSFMXButton);
begin
  if IsTextGlyph(Infos[ACommand].Glyph) then
    AButton.Text := Infos[ACommand].Glyph
  else
  begin
    AButton.Icon.Glyph := Infos[ACommand].Glyph;
    AButton.IconSize := IconSize;
  end;
end;

function TCWSHelpCommands.AddButton(AParent: TFmxObject;
  ACommand: TCWSHelpCommand): TCWSFMXButton;
begin
  Result := TIconButton.Create(AParent);
  Result.Tag := Ord(ACommand);
  Result.ButtonStyle := cbsSubtle;
  Result.AutoSize := False;
  Result.SetBounds(0, 0, ButtonWidth, ButtonHeight);
  Result.CanFocus := False;
  Result.TabStop := False;
  SetIcon(ACommand, Result);
  Result.Hint := HintOf(ACommand);
  Result.ShowHint := True;
  Result.Enabled := FEnabled[ACommand];
  Result.OnClick := Click;
  Result.Parent := AParent;
  FButtons.Add(Result);
end;

function TCWSHelpCommands.FindKey(AKey: Word; AShift: TShiftState): TCWSHelpCommand;
begin
  if ssCtrl in AShift then
    AKey := AKey or CtrlKey;
  if ssShift in AShift then
    AKey := AKey or ShiftKey;
  if (AKey <> 0) and not (ssAlt in AShift) then
    for Result := Succ(ecLine) to High(Result) do
      if not Infos[Result].IsLocal and (Infos[Result].Key = AKey) then
        Exit;
  Result := ecLine;
end;

{ TCWSHelpToolRow }

constructor TCWSHelpToolRow.Create(AOwner: TComponent);
begin
  inherited;
  FButtons := TList<TControl>.Create;
  FMoreMenu := TCWSFMXPopupMenu.Create(Self);
  HitTest := False;
  FMore := TIconButton.Create(Self);
  FMore.ButtonStyle := cbsSubtle;
  FMore.AutoSize := False;
  FMore.SetBounds(0, 0, ButtonWidth, ButtonHeight);
  FMore.CanFocus := False;
  FMore.TabStop := False;
  FMore.Icon.Glyph := MoreGlyph;
  FMore.IconSize := IconSize;
  FMore.Hint := 'More';
  FMore.ShowHint := True;
  FMore.Visible := False;
  FMore.OnClick := MoreClick;
  FMore.Parent := Self;
end;

destructor TCWSHelpToolRow.Destroy;
begin
  FreeAndNil(FButtons);
  inherited;
end;

procedure TCWSHelpToolRow.Fill(ACommands: TCWSHelpCommands;
  const AButtons: array of TCWSHelpCommand);
var
  LCommand: TCWSHelpCommand;
begin
  FCommands := ACommands;
  FMoreMenu.Parent := Self;
  for LCommand in AButtons do
    if LCommand = ecLine then
      FButtons.Add(nil)
    else
      FButtons.Add(ACommands.AddButton(Self, LCommand));
  LayoutButtons;
end;

procedure TCWSHelpToolRow.Resize;
begin
  inherited;
  LayoutButtons;
end;

procedure TCWSHelpToolRow.LayoutButtons;
var
  LX, LTop, LNeeded, LRoom: Single;
  LButton: TControl;
  LFits: Boolean;
begin
  if (FButtons = nil) or (FButtons.Count = 0) then
    Exit;
  LNeeded := -ButtonSpace;
  for LButton in FButtons do
    if LButton = nil then
      LNeeded := LNeeded + GapWidth
    else
      LNeeded := LNeeded + ButtonWidth + ButtonSpace;
  LRoom := Width;
  FMore.Visible := LNeeded > LRoom;
  if FMore.Visible then
    LRoom := LRoom - ButtonWidth - ButtonSpace;
  LTop := Round((Height - ButtonHeight) / 2);
  LX := 0;
  LFits := True;
  for LButton in FButtons do
    if LButton = nil then
      LX := LX + GapWidth
    else
    begin
      LFits := LFits and (LX + ButtonWidth <= LRoom);
      LButton.Visible := LFits;
      if LFits then
      begin
        LButton.SetBounds(LX, LTop, ButtonWidth, ButtonHeight);
        LX := LX + ButtonWidth + ButtonSpace;
      end;
    end;
  if FMore.Visible then
    FMore.SetBounds(LX, LTop, ButtonWidth, ButtonHeight);
end;

procedure TCWSHelpToolRow.MoreClick(Sender: TObject);
var
  LButton: TControl;
  LCommands: TArray<TCWSHelpCommand>;
  LIndex: Integer;
begin
  for LIndex := FMoreMenu.ItemsCount - 1 downto 0 do
    FMoreMenu.Items[LIndex].Free;
  LCommands := nil;
  for LButton in FButtons do
    if (LButton <> nil) and not LButton.Visible then
      LCommands := LCommands + [TCWSHelpCommand(LButton.Tag)];
  FCommands.FillMenu(FMoreMenu, LCommands);
  FMoreMenu.PopupUnder(FMore);
end;

end.
