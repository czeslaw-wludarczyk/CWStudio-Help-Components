unit CWS.Help.Fmx.WinUI.EditMenu;

{ Context menu of the edit fields in the WinUI 3 look. A TEdit or TMemo without a
  PopupMenu shows the menu of FMX, which is light in every theme.

    TCWSHelpEditMenu.Attach(Self);   // all edit fields of a form, frame or control

  Attach takes the edit fields that exist at the time of the call: AControl itself
  and everything inside it, also the edits of TCWSFMXTextBox, TCWSFMXMemo and of
  the library's other text controls. A PopupMenu of the application is never
  replaced. The menu belongs to its edit and is freed with it.

  Colours: those of the WinUI theme around the edit, read when the menu opens. }

interface

uses
  System.Classes, FMX.Types, FMX.Controls, FMX.Menus,
  CWSFMX.WinUI.PopupMenu;

type
  TCWSHelpEditCommand = (hecUndo, hecCut, hecCopy, hecPaste, hecDelete, hecSelectAll);

  TCWSHelpEditMenu = class(TCWSFMXPopupMenu)
  private
    FItems: array[TCWSHelpEditCommand] of TMenuItem;
    FUndoLine: TMenuItem;
    procedure AddItem(ACommand: TCWSHelpEditCommand; const AText, AGlyph: string;
      AKey: TShortCut);
    function AddLine: TMenuItem;
    procedure ItemClick(Sender: TObject);
    procedure UpdateItems;
  protected
    procedure DoPopup; override;
  public
    constructor Create(AOwner: TComponent); override;
    /// <summary>Opens the menu for the edit or memo in PopupComponent.</summary>
    procedure Popup(X, Y: Single); override;
    /// <summary>Gives the menu to AControl and to every edit and memo inside it
    /// that has no PopupMenu.</summary>
    class procedure Attach(AControl: TFmxObject); static;
  end;

implementation

uses
  System.UITypes, FMX.Consts, FMX.Platform, FMX.Clipboard, FMX.Text.UndoManager,
  FMX.Edit, FMX.Edit.Style.New, FMX.Memo, FMX.Memo.Style.New,
  CWSFMX.WinUI.TextBox, CWSFMX.WinUI.Memo;

type
  /// <summary>Shows its shortcut only: the edit handles the keys itself.</summary>
  TShownItem = class(TCWSFMXMenuItem)
  protected
    procedure DialogKey(var Key: Word; Shift: TShiftState); override;
  end;

const
  CtrlKey = $4000; // scCtrl

{ TShownItem }

procedure TShownItem.DialogKey(var Key: Word; Shift: TShiftState);
begin
  // see the class
end;

{ ---- the edit or memo ---- }

function UndoManagerOf(ATarget: TObject): TUndoManager;
var
  LPresentation: TObject;
begin
  Result := nil;
  if ATarget is TCustomEdit then
    LPresentation := TCustomEdit(ATarget).Presentation
  else if ATarget is TCustomMemo then
    LPresentation := TCustomMemo(ATarget).Presentation
  else
    Exit;
  // the native presentations of some platforms have no public undo
  if LPresentation is FMX.Edit.Style.New.TStyledEdit then
    Result := FMX.Edit.Style.New.TStyledEdit(LPresentation).UndoManager
  else if LPresentation is FMX.Memo.Style.New.TStyledMemo then
    Result := FMX.Memo.Style.New.TStyledMemo(LPresentation).UndoManager;
end;

procedure UndoIn(ATarget: TObject);
var
  LPresentation: TObject;
begin
  if ATarget is TCustomEdit then
    LPresentation := TCustomEdit(ATarget).Presentation
  else
    LPresentation := TCustomMemo(ATarget).Presentation;
  if LPresentation is FMX.Edit.Style.New.TStyledEdit then
    FMX.Edit.Style.New.TStyledEdit(LPresentation).Undo
  else if LPresentation is FMX.Memo.Style.New.TStyledMemo then
    FMX.Memo.Style.New.TStyledMemo(LPresentation).Undo;
end;

function ClipboardHasText: Boolean;
var
  LService: IFMXExtendedClipboardService;
begin
  Result := TPlatformServices.Current.SupportsPlatformService(IFMXExtendedClipboardService,
    LService) and LService.HasText;
end;

{ TCWSHelpEditMenu }

constructor TCWSHelpEditMenu.Create(AOwner: TComponent);
begin
  inherited;
  Stored := False;
  AddItem(hecUndo, SEditUndo, #$E7A7, CtrlKey + Ord('Z'));
  FUndoLine := AddLine;
  AddItem(hecCut, SEditCut, #$E8C6, CtrlKey + Ord('X'));
  AddItem(hecCopy, SEditCopy, #$E8C8, CtrlKey + Ord('C'));
  AddItem(hecPaste, SEditPaste, #$E77F, CtrlKey + Ord('V'));
  AddItem(hecDelete, SEditDelete, #$E74D, vkDelete);
  AddLine;
  AddItem(hecSelectAll, SEditSelectAll, '', CtrlKey + Ord('A'));
end;

procedure TCWSHelpEditMenu.AddItem(ACommand: TCWSHelpEditCommand; const AText, AGlyph: string;
  AKey: TShortCut);
var
  LItem: TShownItem;
begin
  LItem := TShownItem.Create(Self);
  LItem.Text := Translate(AText);
  LItem.Icon.Glyph := AGlyph;
  LItem.ShortCut := AKey;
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

procedure TCWSHelpEditMenu.UpdateItems;
var
  LEdit: TCustomEdit;
  LMemo: TCustomMemo;
  LUndo: TUndoManager;
  LReadOnly, LSecret, LSelected, LAll: Boolean;
begin
  if PopupComponent is TCustomEdit then
  begin
    LEdit := TCustomEdit(PopupComponent);
    LReadOnly := LEdit.ReadOnly;
    LSecret := LEdit.Password;
    LSelected := LEdit.SelLength > 0;
    LAll := LEdit.SelLength >= Length(LEdit.Text);
  end
  else if PopupComponent is TCustomMemo then
  begin
    LMemo := TCustomMemo(PopupComponent);
    LReadOnly := LMemo.ReadOnly;
    LSecret := False;
    LSelected := LMemo.SelLength > 0;
    LAll := LMemo.SelLength >= Length(LMemo.Text);
  end
  else
    Exit;
  LUndo := UndoManagerOf(PopupComponent);
  FItems[hecUndo].Visible := LUndo <> nil;
  FUndoLine.Visible := LUndo <> nil;
  FItems[hecUndo].Enabled := (LUndo <> nil) and not LReadOnly and LUndo.CanUndo;
  FItems[hecCut].Enabled := LSelected and not LReadOnly and not LSecret;
  FItems[hecCopy].Enabled := LSelected and not LSecret;
  FItems[hecPaste].Enabled := not LReadOnly and ClipboardHasText;
  FItems[hecDelete].Enabled := LSelected and not LReadOnly;
  FItems[hecSelectAll].Enabled := not LAll;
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
var
  LCommand: TCWSHelpEditCommand;
  LEdit: TCustomEdit;
  LMemo: TCustomMemo;
begin
  LCommand := TCWSHelpEditCommand(TMenuItem(Sender).Tag);
  if PopupComponent is TCustomEdit then
  begin
    LEdit := TCustomEdit(PopupComponent);
    case LCommand of
      hecUndo: UndoIn(LEdit);
      hecCut: LEdit.CutToClipboard;
      hecCopy: LEdit.CopyToClipboard;
      hecPaste: LEdit.PasteFromClipboard;
      hecDelete: LEdit.DeleteSelection;
      hecSelectAll: LEdit.SelectAll;
    end;
  end
  else if PopupComponent is TCustomMemo then
  begin
    LMemo := TCustomMemo(PopupComponent);
    case LCommand of
      hecUndo: UndoIn(LMemo);
      hecCut: LMemo.CutToClipboard;
      hecCopy: LMemo.CopyToClipboard;
      hecPaste: LMemo.PasteFromClipboard;
      hecDelete: LMemo.DeleteSelection;
      hecSelectAll: LMemo.SelectAll;
    end;
  end;
end;

class procedure TCWSHelpEditMenu.Attach(AControl: TFmxObject);
var
  LIndex: Integer;
  LEdit: TControl;
  LBox: TFmxObject;
begin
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
