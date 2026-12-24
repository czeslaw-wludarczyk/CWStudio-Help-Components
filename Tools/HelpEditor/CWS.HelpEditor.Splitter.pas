unit CWS.HelpEditor.Splitter;

{ Bar between two panes in the WinUI look: a short grip that shows under the
  pointer and while it is dragged. It moves nothing itself: the form gets the way
  of the pointer and sets the sizes. }

interface

uses
  System.Classes, System.Types, System.UITypes, FMX.Types, FMX.Controls, FMX.Graphics,
  CWSFMX.WinUI.Theme;

type
  /// <summary>ADistance: way of the pointer since the bar was pressed.</summary>
  TCWSHelpSplitEvent = procedure(Sender: TObject; ADistance: Single) of object;

  TCWSHelpEditorSplitter = class(TControl, ICWSFMXPaletteClient)
  private
    FVertical: Boolean;
    FPressed: Boolean;
    FStart: Single;
    FOnPress: TNotifyEvent;
    FOnDrag: TCWSHelpSplitEvent;
    procedure SetVertical(AValue: Boolean);
    function PointerPos(X, Y: Single): Single;
    { ICWSFMXPaletteClient }
    procedure PaletteChanged;
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Single); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Single); override;
    procedure DoMouseEnter; override;
    procedure DoMouseLeave; override;
  public
    const Thickness = 8;
    constructor Create(AOwner: TComponent); override;
    /// <summary>A vertical bar between a left and a right pane.</summary>
    property Vertical: Boolean read FVertical write SetVertical;
    property OnPress: TNotifyEvent read FOnPress write FOnPress;
    property OnDrag: TCWSHelpSplitEvent read FOnDrag write FOnDrag;
  end;

implementation

uses
  CWSFMX.WinUI.Graphics;

const
  GripLength = 40;
  GripWidth = 4;

constructor TCWSHelpEditorSplitter.Create(AOwner: TComponent);
begin
  inherited;
  AutoCapture := True;
  CanFocus := False;
  SetVertical(True);
end;

procedure TCWSHelpEditorSplitter.SetVertical(AValue: Boolean);
begin
  FVertical := AValue;
  if FVertical then
  begin
    Cursor := crHSplit;
    Width := Thickness;
  end
  else
  begin
    Cursor := crVSplit;
    Height := Thickness;
  end;
end;

procedure TCWSHelpEditorSplitter.PaletteChanged;
begin
  Repaint;
end;

/// <summary>The bar moves while it is dragged, so its own coordinates are no use.</summary>
function TCWSHelpEditorSplitter.PointerPos(X, Y: Single): Single;
var
  LPoint: TPointF;
begin
  LPoint := LocalToAbsolute(PointF(X, Y));
  if FVertical then
    Result := LPoint.X
  else
    Result := LPoint.Y;
end;

procedure TCWSHelpEditorSplitter.Paint;
var
  LGrip: TRectF;
  LColor: TAlphaColor;
begin
  inherited;
  if not (FPressed or IsMouseOver) then
    Exit;
  if FVertical then
    LGrip := RectF(0, 0, GripWidth, GripLength)
  else
    LGrip := RectF(0, 0, GripLength, GripWidth);
  LGrip.Offset(Round((Width - LGrip.Width) / 2), Round((Height - LGrip.Height) / 2));
  LColor := FindPalette(Self).ControlStrongFillDefault;
  if FPressed then
    LColor := FindPalette(Self).AccentFillDefault;
  FillRoundRect(Canvas, LGrip, GripWidth / 2, LColor, AbsoluteOpacity);
end;

procedure TCWSHelpEditorSplitter.MouseDown(Button: TMouseButton; Shift: TShiftState;
  X, Y: Single);
begin
  inherited;
  if Button <> TMouseButton.mbLeft then
    Exit;
  FPressed := True;
  FStart := PointerPos(X, Y);
  if Assigned(FOnPress) then
    FOnPress(Self);
  Repaint;
end;

procedure TCWSHelpEditorSplitter.MouseMove(Shift: TShiftState; X, Y: Single);
begin
  inherited;
  if FPressed and (ssLeft in Shift) and Assigned(FOnDrag) then
    FOnDrag(Self, PointerPos(X, Y) - FStart);
end;

procedure TCWSHelpEditorSplitter.MouseUp(Button: TMouseButton; Shift: TShiftState;
  X, Y: Single);
begin
  inherited;
  FPressed := False;
  Repaint;
end;

procedure TCWSHelpEditorSplitter.DoMouseEnter;
begin
  inherited;
  Repaint;
end;

procedure TCWSHelpEditorSplitter.DoMouseLeave;
begin
  inherited;
  Repaint;
end;

end.
