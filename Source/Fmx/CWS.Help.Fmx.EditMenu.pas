unit CWS.Help.Fmx.EditMenu;

{ Context menu of the edits of TCWSHelpContainer (internal). The menu of FMX is
  light in every theme and in the language of the system; this one takes the
  colours of the container and its Texts.

  A TPopupMenu that paints itself, without the style of the application. The
  menu loop of the platform does the mouse, the keys and the closing.

  The commands work for every edit and memo and are used by the menu of the
  WinUI 3 look too. }

interface

uses
  System.Classes, System.Types, System.UITypes,
  FMX.Types, FMX.Controls, FMX.Graphics, FMX.Menus,
  CWS.Help.Core.Texts, CWS.Help.Fmx.Container;

type
  TCWSHelpChromeEditMenu = class(TPopupMenu)
  private
    FPalette: TCWSHelpChromePalette;
    FMenuService: IFMXMenuService;
    procedure ItemClick(Sender: TObject);
    function ShortCutText(AItem: TMenuItem): string;
  public
    /// <summary>A menu for the present state of AEdit, which owns it.</summary>
    constructor CreateFor(AEdit: TControl; ATexts: TCWSHelpTexts;
      const APalette: TCWSHelpChromePalette);
    procedure Popup(X, Y: Single); override;
  end;

/// <summary>The commands that ATarget (an edit or a memo) can do now. AHasUndo = False:
/// its presentation has no undo that could be called.</summary>
function CWSHelpEditCommands(ATarget: TComponent; out AHasUndo: Boolean): TCWSHelpEditCommands;
procedure CWSHelpRunEditCommand(ATarget: TComponent; ACommand: TCWSHelpEditCommand);
/// <summary>The key that does ACommand in an edit, to be shown in a menu.</summary>
function CWSHelpEditShortCut(ACommand: TCWSHelpEditCommand): TShortCut;

implementation

uses
  System.Math, System.Math.Vectors,
  FMX.Forms, FMX.Platform, FMX.Clipboard, FMX.Text.UndoManager, FMX.TextLayout,
  FMX.Edit, FMX.Edit.Style.New, FMX.Memo, FMX.Memo.Style.New,
  CWS.Help.Fmx.Skin;

const
  RowHeight = 26;
  LineRowHeight = 9;
  EdgePadding = 4;
  TextPadding = 12;
  ShortCutGap = 28;
  CornerRadius = 4;

type
  /// <summary>Popup that gets the mouse, as the menus of FMX do.</summary>
  TMenuPopup = class(TPopup)
  private
    procedure FormShow(Sender: TObject);
  protected
    function CreatePopupForm: TFmxObject; override;
  end;

  /// <summary>The visible menu: its items are its children while it is open.</summary>
  TMenuPanel = class(TControl, IMenuView)
  private
    FMenu: TCWSHelpChromeEditMenu;
    FLoop: Boolean;
    FParentView: IMenuView;
    FChildView: IMenuView;
    FSelected: TMenuItem;
    { IMenuView }
    function GetLoop: Boolean;
    procedure SetLoop(const Value: Boolean);
    function GetParentView: IMenuView;
    procedure SetParentView(const Value: IMenuView);
    function GetChildView: IMenuView;
    procedure SetChildView(const Value: IMenuView);
    function GetSelected: TMenuItem;
    procedure SetSelected(const Value: TMenuItem);
    function GetIsMenuBar: Boolean;
    function GetItemsCount: Integer;
    function GetItem(const AIndex: Integer): TFmxObject;
    procedure TakeItems;
    procedure GiveItemsBack;
  protected
    procedure Paint; override;
  end;

  /// <summary>Item without a style.</summary>
  TPaintedItem = class(TMenuItem)
  protected
    procedure Paint; override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
  public
    procedure ApplyStyleLookup; override;
  end;

{ ---- the edit or memo ---- }

function PresentationOf(ATarget: TComponent): TObject;
begin
  Result := nil;
  if ATarget is TCustomEdit then
    Result := TCustomEdit(ATarget).Presentation
  else if ATarget is TCustomMemo then
    Result := TCustomMemo(ATarget).Presentation;
end;

function UndoManagerOf(ATarget: TComponent): TUndoManager;
var
  LPresentation: TObject;
begin
  Result := nil;
  LPresentation := PresentationOf(ATarget);
  // the native presentations of some platforms have no public undo
  if LPresentation is FMX.Edit.Style.New.TStyledEdit then
    Result := FMX.Edit.Style.New.TStyledEdit(LPresentation).UndoManager
  else if LPresentation is FMX.Memo.Style.New.TStyledMemo then
    Result := FMX.Memo.Style.New.TStyledMemo(LPresentation).UndoManager;
end;

procedure UndoIn(ATarget: TComponent);
var
  LPresentation: TObject;
begin
  LPresentation := PresentationOf(ATarget);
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

function CWSHelpEditCommands(ATarget: TComponent; out AHasUndo: Boolean): TCWSHelpEditCommands;
var
  LUndo: TUndoManager;
  LReadOnly, LSecret: Boolean;
  LSelected, LLength: Integer;
begin
  Result := [];
  AHasUndo := False;
  if ATarget is TCustomEdit then
  begin
    LReadOnly := TCustomEdit(ATarget).ReadOnly;
    LSecret := TCustomEdit(ATarget).Password;
    LSelected := TCustomEdit(ATarget).SelLength;
    LLength := Length(TCustomEdit(ATarget).Text);
  end
  else if ATarget is TCustomMemo then
  begin
    LReadOnly := TCustomMemo(ATarget).ReadOnly;
    LSecret := False;
    LSelected := TCustomMemo(ATarget).SelLength;
    LLength := Length(TCustomMemo(ATarget).Text);
  end
  else
    Exit;
  LUndo := UndoManagerOf(ATarget);
  AHasUndo := LUndo <> nil;
  if AHasUndo and not LReadOnly and LUndo.CanUndo then
    Include(Result, hecUndo);
  if LSelected > 0 then
  begin
    if not LSecret then
      Include(Result, hecCopy);
    if not LReadOnly then
    begin
      Include(Result, hecDelete);
      if not LSecret then
        Include(Result, hecCut);
    end;
  end;
  if not LReadOnly and ClipboardHasText then
    Include(Result, hecPaste);
  if LSelected < LLength then
    Include(Result, hecSelectAll);
end;

procedure CWSHelpRunEditCommand(ATarget: TComponent; ACommand: TCWSHelpEditCommand);
var
  LEdit: TCustomEdit;
  LMemo: TCustomMemo;
begin
  if ACommand = hecUndo then
    UndoIn(ATarget)
  else if ATarget is TCustomEdit then
  begin
    LEdit := TCustomEdit(ATarget);
    case ACommand of
      hecCut: LEdit.CutToClipboard;
      hecCopy: LEdit.CopyToClipboard;
      hecPaste: LEdit.PasteFromClipboard;
      hecDelete: LEdit.DeleteSelection;
      hecSelectAll: LEdit.SelectAll;
    end;
  end
  else if ATarget is TCustomMemo then
  begin
    LMemo := TCustomMemo(ATarget);
    case ACommand of
      hecCut: LMemo.CutToClipboard;
      hecCopy: LMemo.CopyToClipboard;
      hecPaste: LMemo.PasteFromClipboard;
      hecDelete: LMemo.DeleteSelection;
      hecSelectAll: LMemo.SelectAll;
    end;
  end;
end;

function CWSHelpEditShortCut(ACommand: TCWSHelpEditCommand): TShortCut;
const
{$IFDEF MACOS}
  Modifier = scCommand;
{$ELSE}
  Modifier = scCtrl;
{$ENDIF}
  ShortCuts: array[TCWSHelpEditCommand] of TShortCut = (Modifier + Ord('Z'), Modifier + Ord('X'),
    Modifier + Ord('C'), Modifier + Ord('V'), vkDelete, Modifier + Ord('A'));
begin
  Result := ShortCuts[ACommand];
end;

{ ---- colours and text ---- }

/// <summary>AColor painted over ABack (opaque).</summary>
function Over(AColor, ABack: TAlphaColor; AOpacity: Single = 1): TAlphaColor;
var
  LAlpha: Single;

  function Mix(AFore, ABackPart: Byte): Byte;
  begin
    Result := Round(ABackPart + (AFore - ABackPart) * LAlpha);
  end;

begin
  LAlpha := TAlphaColorRec(AColor).A / 255 * AOpacity;
  TAlphaColorRec(Result).R := Mix(TAlphaColorRec(AColor).R, TAlphaColorRec(ABack).R);
  TAlphaColorRec(Result).G := Mix(TAlphaColorRec(AColor).G, TAlphaColorRec(ABack).G);
  TAlphaColorRec(Result).B := Mix(TAlphaColorRec(AColor).B, TAlphaColorRec(ABack).B);
  TAlphaColorRec(Result).A := 255;
end;

function TextWidth(AItem: TMenuItem; const AText: string): Single;
var
  LLayout: TTextLayout;
begin
  LLayout := TTextLayoutManager.DefaultTextLayout.Create;
  try
    LLayout.BeginUpdate;
    LLayout.Font := AItem.TextSettings.Font;
    LLayout.WordWrap := False;
    LLayout.Text := AText;
    LLayout.EndUpdate;
    Result := LLayout.TextWidth;
  finally
    LLayout.Free;
  end;
end;

{ TMenuPopup }

function TMenuPopup.CreatePopupForm: TFmxObject;
begin
  Result := inherited;
  if Result is TCustomPopupForm then
    TCustomPopupForm(Result).OnShow := FormShow;
end;

procedure TMenuPopup.FormShow(Sender: TObject);
begin
  TCustomPopupForm(Sender).MouseCapture;
end;

{ TMenuPanel }

function TMenuPanel.GetLoop: Boolean;
begin
  Result := FLoop;
end;

procedure TMenuPanel.SetLoop(const Value: Boolean);
begin
  FLoop := Value;
end;

function TMenuPanel.GetParentView: IMenuView;
begin
  Result := FParentView;
end;

procedure TMenuPanel.SetParentView(const Value: IMenuView);
begin
  FParentView := Value;
end;

function TMenuPanel.GetChildView: IMenuView;
begin
  Result := FChildView;
end;

procedure TMenuPanel.SetChildView(const Value: IMenuView);
begin
  FChildView := Value;
end;

function TMenuPanel.GetSelected: TMenuItem;
begin
  Result := FSelected;
end;

procedure TMenuPanel.SetSelected(const Value: TMenuItem);
begin
  if Value = FSelected then
    Exit;
  // IsSelected of an item sets Selected to that item, also when it becomes False
  if FSelected <> nil then
    FSelected.IsSelected := False;
  FSelected := Value;
  if FSelected <> nil then
    FSelected.IsSelected := True;
  Repaint;
end;

function TMenuPanel.GetIsMenuBar: Boolean;
begin
  Result := False;
end;

function TMenuPanel.GetItemsCount: Integer;
begin
  Result := ChildrenCount;
end;

function TMenuPanel.GetItem(const AIndex: Integer): TFmxObject;
begin
  Result := Children[AIndex];
end;

procedure TMenuPanel.TakeItems;
var
  LItem: TMenuItem;
  LTop, LText, LKeys, LWidth: Single;
  LIndex: Integer;
begin
  LText := 0;
  LKeys := 0;
  while FMenu.ItemsCount > 0 do
  begin
    LItem := FMenu.Items[0];
    if not LItem.IsSeparator then
    begin
      LText := Max(LText, TextWidth(LItem, LItem.Text));
      LKeys := Max(LKeys, TextWidth(LItem, FMenu.ShortCutText(LItem)));
    end;
    LItem.Parent := Self;
  end;
  LWidth := Ceil(LText + LKeys) + ShortCutGap + 2 * TextPadding;
  LTop := EdgePadding;
  for LIndex := 0 to GetItemsCount - 1 do
  begin
    LItem := TMenuItem(GetItem(LIndex));
    if not LItem.Visible then
      Continue;
    LItem.SetBounds(EdgePadding, LTop, LWidth, IfThen(LItem.IsSeparator, LineRowHeight, RowHeight));
    LTop := LTop + LItem.Height;
  end;
  SetBounds(0, 0, LWidth + 2 * EdgePadding, LTop + EdgePadding);
end;

procedure TMenuPanel.GiveItemsBack;
begin
  SetSelected(nil);
  while GetItemsCount > 0 do
    GetItem(0).Parent := FMenu;
end;

procedure TMenuPanel.Paint;
var
  LRect: TRectF;
begin
  LRect := LocalRect;
  Canvas.Fill.Kind := TBrushKind.Solid;
  Canvas.Fill.Color := FMenu.FPalette.Border;
  Canvas.FillRect(LRect, CornerRadius, CornerRadius, AllCorners, AbsoluteOpacity);
  LRect.Inflate(-1, -1);
  Canvas.Fill.Color := FMenu.FPalette.InputBack;
  Canvas.FillRect(LRect, CornerRadius - 1, CornerRadius - 1, AllCorners, AbsoluteOpacity);
end;

{ TPaintedItem }

procedure TPaintedItem.ApplyStyleLookup;
begin
  // no style, see Paint
end;

procedure TPaintedItem.DoMouseEnter;
begin
  inherited;
  if View <> nil then
    View.Selected := Self;
end;

procedure TPaintedItem.DoMouseLeave;
begin
  inherited;
  if (View <> nil) and (View.Selected = Self) then
    View.Selected := nil;
end;

procedure TPaintedItem.Paint;
var
  LMenu: TCWSHelpChromeEditMenu;
  LRect: TRectF;
begin
  if not (Parent is TMenuPanel) then
    Exit;
  LMenu := TMenuPanel(Parent).FMenu;
  LRect := LocalRect;
  Canvas.Fill.Kind := TBrushKind.Solid;
  if IsSeparator then
  begin
    LRect.Top := Floor(LRect.Height / 2);
    LRect.Bottom := LRect.Top + 1;
    Canvas.Fill.Color := LMenu.FPalette.Border;
    Canvas.FillRect(LRect, 0, 0, [], AbsoluteOpacity);
    Exit;
  end;
  if IsSelected then
  begin
    Canvas.Fill.Color := LMenu.FPalette.Hover;
    Canvas.FillRect(LRect, CornerRadius - 1, CornerRadius - 1, AllCorners, AbsoluteOpacity);
  end;
  LRect.Inflate(-TextPadding, 0);
  Canvas.Font.Assign(TextSettings.Font);
  Canvas.Fill.Color := LMenu.FPalette.Text;
  // the text without AbsoluteOpacity, which is lower for a disabled item
  if not Enabled then
    Canvas.Fill.Color := Over(LMenu.FPalette.Text, LMenu.FPalette.InputBack, 0.4);
  Canvas.FillText(LRect, Text, False, 1, [], TTextAlign.Leading, TTextAlign.Center);
  if Enabled then
    Canvas.Fill.Color := LMenu.FPalette.TextDim;
  Canvas.FillText(LRect, LMenu.ShortCutText(Self), False, 1, [], TTextAlign.Trailing,
    TTextAlign.Center);
end;

{ TCWSHelpChromeEditMenu }

constructor TCWSHelpChromeEditMenu.CreateFor(AEdit: TControl; ATexts: TCWSHelpTexts;
  const APalette: TCWSHelpChromePalette);
var
  LCommand: TCWSHelpEditCommand;
  LEnabled: TCWSHelpEditCommands;
  LHasUndo: Boolean;
  LBase: TAlphaColor;
  LItem: TMenuItem;

  function AddItem(const AText: string): TMenuItem;
  begin
    Result := TPaintedItem.Create(Self);
    Result.Text := AText;
    AddObject(Result);
  end;

begin
  inherited Create(AEdit);
  Stored := False;
  PopupComponent := AEdit;
  TPlatformServices.Current.SupportsPlatformService(IFMXMenuService, FMenuService);
  // the colours of a container over a window effect may be translucent, the menu is not
  LBase := TAlphaColorRec.White;
  if not CWSHelpIsDarkColor(APalette.Text) then
    LBase := $FF202020;
  FPalette := APalette;
  FPalette.InputBack := Over(APalette.InputBack, Over(APalette.Panel, LBase));
  FPalette.Border := Over(APalette.Border, FPalette.InputBack);
  FPalette.Hover := Over(APalette.Hover, FPalette.InputBack);
  LEnabled := CWSHelpEditCommands(AEdit, LHasUndo);
  for LCommand := Low(LCommand) to High(LCommand) do
  begin
    if (LCommand = hecUndo) and not LHasUndo then
      Continue;
    if (LCommand = hecSelectAll) or ((LCommand = hecCut) and LHasUndo) then
      AddItem('-');
    LItem := AddItem(ATexts.EditCommandText(LCommand));
    LItem.ShortCut := CWSHelpEditShortCut(LCommand); // only shown, the edit handles the keys
    LItem.Tag := Ord(LCommand);
    LItem.Enabled := LCommand in LEnabled;
    LItem.OnClick := ItemClick;
  end;
end;

function TCWSHelpChromeEditMenu.ShortCutText(AItem: TMenuItem): string;
begin
  Result := '';
  if FMenuService <> nil then
    Result := FMenuService.ShortCutToText(AItem.ShortCut);
end;

procedure TCWSHelpChromeEditMenu.ItemClick(Sender: TObject);
begin
  CWSHelpRunEditCommand(PopupComponent, TCWSHelpEditCommand(TMenuItem(Sender).Tag));
end;

procedure TCWSHelpChromeEditMenu.Popup(X, Y: Single);
var
  LPopup: TMenuPopup;
  LPanel: TMenuPanel;
  LSize: TSizeF;
  LArea: TRectF;
begin
  if (FMenuService = nil) or not (PopupComponent is TControl) then
    Exit;
  DoPopup;
  LPopup := TMenuPopup.Create(nil);
  LPanel := TMenuPanel.Create(nil);
  try
    LPopup.Parent := TControl(PopupComponent);
    LPopup.BorderWidth := 0;
    LPanel.FMenu := Self;
    LPanel.Parent := LPopup;
    LPanel.TakeItems;
    LPopup.SetBounds(0, 0, LPanel.Width, LPanel.Height);
    LSize := TSizeF.Create(LPanel.Width * LPopup.AbsoluteScale.X,
      LPanel.Height * LPopup.AbsoluteScale.Y);
    if Screen.MultiDisplaySupported then
    begin
      LArea := Screen.DisplayFromPoint(TPointF.Create(X, Y)).WorkArea;
      X := Max(LArea.Left, Min(X, LArea.Right - LSize.cx));
      Y := Max(LArea.Top, Min(Y, LArea.Bottom - LSize.cy));
    end;
    LPopup.Placement := TPlacement.Absolute;
    LPopup.PlacementRectangle.Rect := TRectF.Create(TPointF.Create(X, Y), LSize.cx, LSize.cy);
    LPopup.Popup;
    FMenuService.StartMenuLoop(LPanel);
    LPanel.GiveItemsBack;
  finally
    LPopup.IsOpen := False;
    LPanel.Visible := False;
    LPanel.Free;
    LPopup.Free;
  end;
end;

end.
