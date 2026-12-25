unit CWS.Help.Vcl.EditMenu;

{ Context menu of the edits of TCWSHelpContainer (internal). The menu of Windows
  is light in every theme and in the language of Windows; this one takes the
  colours of the container and its Texts.

  A standard TPopupMenu, so Windows does the mouse, the keys and the closing.
  With a palette its items are owner drawn; without one Windows (or the VCL
  style of the application) paints it. Nothing outside this menu is changed.

  A chrome painter that has a menu of its own (CreateEditMenu) fills it with
  AddCommands. }

interface

uses
  System.Classes, System.Types,
  Winapi.Windows,
  Vcl.Controls, Vcl.Graphics, Vcl.StdCtrls, Vcl.Menus,
  CWS.Help.Core.Texts, CWS.Help.Vcl.Chrome;

type
  /// <summary>A command for the edit in PopupComponent of its menu.</summary>
  TCWSHelpEditMenuItem = class(TMenuItem)
  private
    FCommand: TCWSHelpEditCommand;
  public
    procedure Click; override;
    property Command: TCWSHelpEditCommand read FCommand;
  end;

  TCWSHelpChromeEditMenu = class(TPopupMenu)
  private
    FPalette: TCWSHelpChromePalette;
    FFont: TFont;
    FPPI: Integer;
    FBackBrush: HBRUSH;
    function Px(AValue: Integer): Integer;
    procedure MeasureRow(Sender: TObject; ACanvas: TCanvas; var AWidth, AHeight: Integer);
    procedure DrawRow(Sender: TObject; ACanvas: TCanvas; ARect: TRect; AState: TOwnerDrawState);
  protected
    procedure DoPopup(Sender: TObject); override;
  public
    /// <summary>A menu for the present state of AEdit, which owns it.</summary>
    constructor CreateFor(AEdit: TCustomEdit; ATexts: TCWSHelpTexts);
    destructor Destroy; override;
    /// <summary>Paints the menu in these colours, for APPI pixels per inch.</summary>
    procedure SetPalette(const APalette: TCWSHelpChromePalette; APPI: Integer);
    /// <summary>Adds the commands to AMenu, enabled as AEdit allows it now, and makes
    /// AEdit its PopupComponent.</summary>
    class procedure AddCommands(AMenu: TPopupMenu; AEdit: TCustomEdit;
      ATexts: TCWSHelpTexts); static;
  end;

implementation

uses
  System.UITypes, System.Math,
  Winapi.Messages,
  Vcl.Forms,
  CWS.Help.Vcl.Canvas;

const
  // logical pixels
  RowPadding = 5;
  LineHeight = 9;
  TextLeft = 14;
  TextRight = 14;
  ShortCutGap = 28;

/// <summary>The commands that AEdit can do now.</summary>
function EnabledCommands(AEdit: TCustomEdit): TCWSHelpEditCommands;
var
  LStyle: NativeInt;
  LStart, LEnd: Integer;
  LReadOnly: Boolean;
begin
  Result := [];
  LStyle := GetWindowLong(AEdit.Handle, GWL_STYLE);
  LReadOnly := LStyle and ES_READONLY <> 0;
  SendMessage(AEdit.Handle, EM_GETSEL, WPARAM(@LStart), LPARAM(@LEnd));
  if not LReadOnly and (SendMessage(AEdit.Handle, EM_CANUNDO, 0, 0) <> 0) then
    Include(Result, hecUndo);
  if LEnd > LStart then
  begin
    if LStyle and ES_PASSWORD = 0 then
      Include(Result, hecCopy);
    if not LReadOnly then
    begin
      Include(Result, hecDelete);
      if hecCopy in Result then
        Include(Result, hecCut);
    end;
  end;
  if not LReadOnly and IsClipboardFormatAvailable(CF_UNICODETEXT) then
    Include(Result, hecPaste);
  if LEnd - LStart < GetWindowTextLength(AEdit.Handle) then
    Include(Result, hecSelectAll);
end;

{ TCWSHelpEditMenuItem }

procedure TCWSHelpEditMenuItem.Click;
var
  LEdit: TCustomEdit;
begin
  inherited;
  if not Enabled or not (GetParentMenu is TPopupMenu) or
    not (TPopupMenu(GetParentMenu).PopupComponent is TCustomEdit) then
    Exit;
  LEdit := TCustomEdit(TPopupMenu(GetParentMenu).PopupComponent);
  case FCommand of
    hecUndo: LEdit.Undo;
    hecCut: LEdit.CutToClipboard;
    hecCopy: LEdit.CopyToClipboard;
    hecPaste: LEdit.PasteFromClipboard;
    hecDelete: LEdit.ClearSelection;
    hecSelectAll: LEdit.SelectAll;
  end;
end;

{ TCWSHelpChromeEditMenu }

constructor TCWSHelpChromeEditMenu.CreateFor(AEdit: TCustomEdit; ATexts: TCWSHelpTexts);
begin
  inherited Create(AEdit);
  FFont := TFont.Create;
  AddCommands(Self, AEdit, ATexts);
end;

destructor TCWSHelpChromeEditMenu.Destroy;
begin
  inherited;
  FFont.Free;
  if FBackBrush <> 0 then
    DeleteObject(FBackBrush);
end;

class procedure TCWSHelpChromeEditMenu.AddCommands(AMenu: TPopupMenu; AEdit: TCustomEdit;
  ATexts: TCWSHelpTexts);
const
  ShortCuts: array[TCWSHelpEditCommand] of TShortCut = (scCtrl + Ord('Z'), scCtrl + Ord('X'),
    scCtrl + Ord('C'), scCtrl + Ord('V'), VK_DELETE, scCtrl + Ord('A'));
var
  LCommand: TCWSHelpEditCommand;
  LEnabled: TCWSHelpEditCommands;
  LItem: TCWSHelpEditMenuItem;
begin
  AMenu.PopupComponent := AEdit;
  LEnabled := EnabledCommands(AEdit);
  for LCommand := Low(LCommand) to High(LCommand) do
  begin
    if LCommand in [hecCut, hecSelectAll] then
      AMenu.Items.Add(NewLine);
    LItem := TCWSHelpEditMenuItem.Create(AMenu);
    LItem.FCommand := LCommand;
    LItem.Caption := ATexts.EditCommandText(LCommand);
    // only shown: the menu is no PopupMenu of the edit, which handles the keys itself
    LItem.ShortCut := ShortCuts[LCommand];
    LItem.Enabled := LCommand in LEnabled;
    AMenu.Items.Add(LItem);
  end;
end;

procedure TCWSHelpChromeEditMenu.SetPalette(const APalette: TCWSHelpChromePalette; APPI: Integer);
var
  LItem: TMenuItem;
begin
  FPalette := APalette;
  FPPI := APPI;
  FFont.Assign(Screen.MenuFont);
  FFont.Height := MulDiv(FFont.Height, APPI, Screen.PixelsPerInch);
  if FBackBrush <> 0 then
    DeleteObject(FBackBrush);
  FBackBrush := CreateSolidBrush(ColorToRGB(FPalette.InputBack));
  OwnerDraw := True;
  for LItem in Items do
  begin
    LItem.OnMeasureItem := MeasureRow;
    LItem.OnAdvancedDrawItem := DrawRow;
  end;
end;

function TCWSHelpChromeEditMenu.Px(AValue: Integer): Integer;
begin
  Result := MulDiv(AValue, FPPI, 96);
end;

procedure TCWSHelpChromeEditMenu.DoPopup(Sender: TObject);
var
  LInfo: TMenuInfo;
begin
  inherited;
  if FBackBrush = 0 then
    Exit;
  // the edge around the items
  FillChar(LInfo, SizeOf(LInfo), 0);
  LInfo.cbSize := SizeOf(LInfo);
  LInfo.fMask := MIM_BACKGROUND;
  LInfo.hbrBack := FBackBrush;
  SetMenuInfo(Items.Handle, LInfo);
end;

procedure TCWSHelpChromeEditMenu.MeasureRow(Sender: TObject; ACanvas: TCanvas;
  var AWidth, AHeight: Integer);
var
  LItem: TMenuItem;
begin
  LItem := TMenuItem(Sender);
  AWidth := 0;
  AHeight := Px(LineHeight);
  if LItem.IsLine then
    Exit;
  ACanvas.Font := FFont;
  AHeight := ACanvas.TextHeight('Ag') + 2 * Px(RowPadding);
  // Windows adds the width of a check mark
  AWidth := Px(TextLeft) + ACanvas.TextWidth(StripHotkey(LItem.Caption)) + Px(ShortCutGap) +
    ACanvas.TextWidth(ShortCutToText(LItem.ShortCut)) + Px(TextRight) -
    GetSystemMetrics(SM_CXMENUCHECK);
end;

procedure TCWSHelpChromeEditMenu.DrawRow(Sender: TObject; ACanvas: TCanvas; ARect: TRect;
  AState: TOwnerDrawState);
var
  LItem: TMenuItem;
  LText: string;
  LRect: TRect;
  LFlags: Cardinal;
begin
  LItem := TMenuItem(Sender);
  ACanvas.Brush.Style := bsSolid;
  ACanvas.Brush.Color := FPalette.InputBack;
  if odSelected in AState then
    ACanvas.Brush.Color := FPalette.Hover;
  ACanvas.FillRect(ARect);
  LRect := ARect;
  if LItem.IsLine then
  begin
    LRect.Top := (ARect.Top + ARect.Bottom) div 2;
    LRect.Bottom := LRect.Top + Max(1, Px(1));
    ACanvas.Brush.Color := FPalette.Border;
    ACanvas.FillRect(LRect);
    Exit;
  end;
  Inc(LRect.Left, Px(TextLeft));
  Dec(LRect.Right, Px(TextRight));
  ACanvas.Brush.Style := bsClear;
  ACanvas.Font := FFont;
  ACanvas.Font.Color := FPalette.Text;
  if not LItem.Enabled then
    ACanvas.Font.Color := CWSHelpBlend(FPalette.Text, FPalette.InputBack, 0.4);
  LFlags := DT_SINGLELINE or DT_VCENTER;
  if odNoAccel in AState then
    LFlags := LFlags or DT_HIDEPREFIX;
  LText := LItem.Caption;
  DrawText(ACanvas.Handle, PChar(LText), Length(LText), LRect, LFlags or DT_LEFT);
  if LItem.Enabled then
    ACanvas.Font.Color := FPalette.TextDim;
  LText := ShortCutToText(LItem.ShortCut);
  DrawText(ACanvas.Handle, PChar(LText), Length(LText), LRect, LFlags or DT_RIGHT);
end;

end.
