unit CWS.Help.Fmx.WinUI.EditMenu;

{ Context menu of the edit fields in the WinUI 3 look. A TEdit or TMemo without a
  PopupMenu shows the menu of FMX, which is light in every theme.

    TCWSHelpEditMenu.Attach(Self);   // all edit fields of a form, frame or control

  Attach takes the edit fields that exist at the time of the call: AControl itself
  and everything inside it, also the edits of TCWSFMXTextBox, TCWSFMXMemo and of
  the library's other text controls. A PopupMenu of the application is never
  replaced. The menu belongs to its edit and is freed with it. The edits of a
  TCWSHelpContainer are left out: with TCWSHelpWinUISkin the container opens this
  menu itself, in the language of its Texts.

  Colours: those of the WinUI theme around the edit, read when the menu opens. }

interface

uses
  System.Classes, FMX.Types, FMX.Controls, FMX.Menus,
  CWSFMX.WinUI.PopupMenu,
  CWS.Help.Core.Texts;

type
  TCWSHelpEditMenu = class(TCWSFMXPopupMenu)
  private
    FItems: array[TCWSHelpEditCommand] of TMenuItem;
    FUndoLine: TMenuItem;
    procedure AddItem(ACommand: TCWSHelpEditCommand; const AText, AGlyph: string);
    function AddLine: TMenuItem;
    procedure ItemClick(Sender: TObject);
    procedure UpdateItems;
  protected
    procedure DoPopup; override;
  public
    constructor Create(AOwner: TComponent); override;
    /// <summary>Captions of the container in place of those of FMX.</summary>
    procedure SetTexts(ATexts: TCWSHelpTexts);
    /// <summary>Opens the menu for the edit or memo in PopupComponent.</summary>
    procedure Popup(X, Y: Single); override;
    /// <summary>Gives the menu to AControl and to every edit and memo inside it
    /// that has no PopupMenu.</summary>
    class procedure Attach(AControl: TFmxObject); static;
  end;

implementation

uses
  FMX.Consts, FMX.Edit, FMX.Memo,
  CWSFMX.WinUI.TextBox, CWSFMX.WinUI.Memo,
  CWS.Help.Fmx.Container, CWS.Help.Fmx.EditMenu;

type
  /// <summary>Shows its shortcut only: the edit handles the keys itself.</summary>
  TShownItem = class(TCWSFMXMenuItem)
  protected
    procedure DialogKey(var Key: Word; Shift: TShiftState); override;
  end;

{ TShownItem }

procedure TShownItem.DialogKey(var Key: Word; Shift: TShiftState);
begin
  // see the class
end;

{ TCWSHelpEditMenu }

constructor TCWSHelpEditMenu.Create(AOwner: TComponent);
begin
  inherited;
  Stored := False;
  AddItem(hecUndo, SEditUndo, #$E7A7);
  FUndoLine := AddLine;
  AddItem(hecCut, SEditCut, #$E8C6);
  AddItem(hecCopy, SEditCopy, #$E8C8);
  AddItem(hecPaste, SEditPaste, #$E77F);
  AddItem(hecDelete, SEditDelete, #$E74D);
  AddLine;
  AddItem(hecSelectAll, SEditSelectAll, '');
end;

procedure TCWSHelpEditMenu.AddItem(ACommand: TCWSHelpEditCommand; const AText, AGlyph: string);
var
  LItem: TShownItem;
begin
  LItem := TShownItem.Create(Self);
  LItem.Text := Translate(AText);
  LItem.Icon.Glyph := AGlyph;
  LItem.ShortCut := CWSHelpEditShortCut(ACommand);
  LItem.Tag := Ord(ACommand);
  LItem.OnClick := ItemClick;
  AddObject(LItem);
  FItems[ACommand] := LItem;
end;

function TCWSHelpEditMenu.AddLine: TMenuItem;
begin
  Result := TShownItem.Create(Self);
  Result.Text := '-';
  AddObject(Result);
end;

procedure TCWSHelpEditMenu.SetTexts(ATexts: TCWSHelpTexts);
var
  LCommand: TCWSHelpEditCommand;
begin
  for LCommand := Low(LCommand) to High(LCommand) do
    FItems[LCommand].Text := ATexts.EditCommandText(LCommand);
end;

procedure TCWSHelpEditMenu.UpdateItems;
var
  LCommand: TCWSHelpEditCommand;
  LEnabled: TCWSHelpEditCommands;
  LHasUndo: Boolean;
begin
  LEnabled := CWSHelpEditCommands(PopupComponent, LHasUndo);
  FItems[hecUndo].Visible := LHasUndo;
  FUndoLine.Visible := LHasUndo;
  for LCommand := Low(LCommand) to High(LCommand) do
    FItems[LCommand].Enabled := LCommand in LEnabled;
end;

procedure TCWSHelpEditMenu.DoPopup;
begin
  UpdateItems;
  inherited; // OnPopup may change the items
end;

procedure TCWSHelpEditMenu.Popup(X, Y: Single);
var
  LTarget: TControl;
begin
  if not (PopupComponent is TControl) then
    Exit;
  LTarget := TControl(PopupComponent);
  // the library takes the theme from the parents of the menu
  Parent := LTarget;
  try
    inherited;
  finally
    Parent := nil;
  end;
  { FMX sends no release for the right click that opened the menu: the pointer
    stays captured and the next click in the window would go to the edit. }
  if LTarget.Root <> nil then
    LTarget.Root.SetCaptured(nil);
end;

procedure TCWSHelpEditMenu.ItemClick(Sender: TObject);
begin
  CWSHelpRunEditCommand(PopupComponent, TCWSHelpEditCommand(TMenuItem(Sender).Tag));
end;

class procedure TCWSHelpEditMenu.Attach(AControl: TFmxObject);
var
  LIndex: Integer;
  LEdit: TControl;
  LBox: TFmxObject;
begin
  if AControl is TCWSHelpContainer then // gives its edits a menu itself
    Exit;
  if (AControl is TCustomEdit) or (AControl is TCustomMemo) then
  begin
    LEdit := TControl(AControl);
    if LEdit.PopupMenu <> nil then
      Exit;
    // a menu the application gave to the text box around the edit
    LBox := LEdit.Parent;
    while LBox <> nil do
    begin
      if ((LBox is TCWSFMXCustomTextBox) or (LBox is TCWSFMXMemo)) and
        (TControl(LBox).PopupMenu <> nil) then
        Exit;
      LBox := LBox.Parent;
    end;
    LEdit.PopupMenu := TCWSHelpEditMenu.Create(LEdit);
    Exit;
  end;
  for LIndex := 0 to AControl.ChildrenCount - 1 do
    Attach(AControl.Children[LIndex]);
end;

end.
