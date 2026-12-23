unit CWS.Help.Fmx.WinUI.HelpForm;

{ The F1 window as a WinUI 3 window: title bar, frame and Mica of the CWStudio
  FMX Components Library around the container of TCWSHelpForm.

  TCWSFMXFormWinUI cannot be used: the window has to stay a TCWSHelpForm (its
  public class and the parameter of TCWSHelpFormEvent). The parts of the
  library work with any form that implements their host interfaces, so this
  class does what TCWSFMXFormWinUI does with them. It has no theme of its own:
  TCWSHelpWinUISkin sets the palette of the form that owns the manager.

  Where there is no custom window frame (other platforms than Windows) the
  native title bar stays. }

interface

uses
  System.Classes, System.Types, System.UITypes,
  FMX.Types, FMX.Forms, FMX.Graphics,
  CWSFMX.WinUI.Theme, CWSFMX.WinUI.TitleBar, CWSFMX.WinUI.WindowChrome, CWSFMX.WinUI.SystemMenu,
  CWS.Help.Fmx.HelpForm;

type
  /// <summary>Help window with a WinUI title bar and backdrop
  /// (TCWSHelpManager.FormClass).</summary>
  TCWSHelpWinUIForm = class(TCWSHelpForm, ICWSFMXTitleBarHost, ICWSFMXWindowChromeClient,
    ICWSFMXSystemMenuHost, ICWSFMXPaletteSource)
  private
    FTitleBar: TCWSFMXTitleBar;
    FChrome: ICWSFMXWindowChrome;
    FPalette: TCWSFMXPalette;
    FBackdrop: TCWSFMXBackdrop;
    procedure SetPalette(const AValue: TCWSFMXPalette);
    procedure SetBackdrop(const AValue: TCWSFMXBackdrop);
    procedure AttachChrome;
    procedure ApplyPalette;
    { ICWSFMXTitleBarHost }
    function GetWindowCaption: string;
    procedure MinimizeWindow;
    procedure ToggleMaximizeWindow;
    procedure CloseWindow;
    procedure TitleBarAttach(const ABar: TCWSFMXTitleBar);
    procedure TitleBarDetach(const ABar: TCWSFMXTitleBar);
    { ICWSFMXWindowChromeClient }
    function ChromeHitTest(const AClientPoint: TPointF): TCWSFMXHitArea;
    procedure ChromeActiveChanged(const AActive: Boolean);
    procedure ChromeMaximizedChanged(const AMaximized: Boolean);
    procedure ChromeMaxButtonState(const AHover, APressed: Boolean);
    procedure ChromeMaxButtonClick;
    procedure ChromeCaptionChanged;
    procedure ChromeSystemThemeChanged;
    function ChromeSystemMenuRequest(const ASource: TCWSFMXSysMenuSource;
      const AScreenPoint: TPoint): Boolean;
    { ICWSFMXSystemMenuHost }
    function GetSystemMenuChrome: ICWSFMXWindowChrome;
    function GetSystemMenuPalette: TCWSFMXPalette;
    function GetSystemMenuAnchor: TPointF;
    { ICWSFMXPaletteSource }
    function GetPalette: TCWSFMXPalette;
  protected
    procedure CreateHandle; override;
  public
    constructor CreateNew(AOwner: TComponent; Dummy: NativeInt = 0); override;
    destructor Destroy; override;
    /// <summary>True when Windows draws the backdrop behind the window.</summary>
    function IsBackdropActive: Boolean;
    property TitleBar: TCWSFMXTitleBar read FTitleBar;
    /// <summary>Colours of the frame; set by the skin.</summary>
    property Palette: TCWSFMXPalette read FPalette write SetPalette;
    /// <summary>Material behind the window (default Mica); a solid colour on
    /// systems without it.</summary>
    property Backdrop: TCWSFMXBackdrop read FBackdrop write SetBackdrop;
  end;

implementation

{$IFDEF MSWINDOWS}
uses
  // makes partial repaints of the Direct2D canvas cost the dirty area only
  CWSFMX.WinUI.CanvasD2D;
{$ENDIF}

{ TCWSHelpWinUIForm }

constructor TCWSHelpWinUIForm.CreateNew(AOwner: TComponent; Dummy: NativeInt);
begin
  inherited;
  FBackdrop := wbdMica;
  FPalette := FindPalette(nil);
  FChrome := CreateWindowChrome(Self, Self);
  FTitleBar := TCWSFMXTitleBar.Create(Self);
  FTitleBar.Stored := False;
  FTitleBar.Parent := Self; // calls TitleBarAttach
  FTitleBar.SetHostHidden(FChrome = nil);
end;

destructor TCWSHelpWinUIForm.Destroy;
begin
  // the frame stays until the native window is gone, only the callbacks end
  if FTitleBar <> nil then
    FTitleBar.SystemMenu.DisconnectHost;
  if FChrome <> nil then
    FChrome.DisconnectClient;
  inherited;
  FChrome := nil;
end;

procedure TCWSHelpWinUIForm.CreateHandle;
begin
  inherited;
  AttachChrome;
end;

procedure TCWSHelpWinUIForm.AttachChrome;
begin
  if (FChrome <> nil) and (FTitleBar <> nil) and IsHandleAllocated then
  begin
    FChrome.Attach;
    FTitleBar.SetHostHidden(not FChrome.IsAttached);
    ApplyPalette;
  end;
end;

function TCWSHelpWinUIForm.IsBackdropActive: Boolean;
begin
  Result := (FBackdrop <> wbdNone) and (FChrome <> nil) and
    FChrome.IsBackdropSupported(FBackdrop);
end;

procedure TCWSHelpWinUIForm.SetPalette(const AValue: TCWSFMXPalette);
begin
  FPalette := AValue;
  ApplyPalette;
end;

procedure TCWSHelpWinUIForm.SetBackdrop(const AValue: TCWSFMXBackdrop);
begin
  if AValue <> FBackdrop then
  begin
    FBackdrop := AValue;
    ApplyPalette;
    // the chrome of the container is transparent over a backdrop only
    NotifyPaletteClients(Self);
  end;
end;

procedure TCWSHelpWinUIForm.ApplyPalette;
var
  LBar: TCWSFMXPalette;
begin
  LBar := FPalette;
  Fill.Kind := TBrushKind.Solid;
  Fill.Color := FPalette.WindowBackground;
  if IsBackdropActive then
  begin
    LBar.TitleBarBackground := TAlphaColors.Null;
    LBar.TitleBarInactiveBackground := TAlphaColors.Null;
    Fill.Color := TAlphaColors.Null;
  end;
  if FTitleBar <> nil then
    FTitleBar.ApplyPalette(LBar);
  if FChrome <> nil then
  begin
    FChrome.SetDarkMode(FPalette.IsDark);
    FChrome.SetBackdrop(FBackdrop);
  end;
end;

{ ---- ICWSFMXTitleBarHost ---- }

function TCWSHelpWinUIForm.GetWindowCaption: string;
begin
  Result := Caption;
end;

procedure TCWSHelpWinUIForm.MinimizeWindow;
begin
  if FChrome <> nil then
    FChrome.Minimize;
end;

procedure TCWSHelpWinUIForm.ToggleMaximizeWindow;
begin
  if FChrome <> nil then
    FChrome.ToggleMaximize;
end;

procedure TCWSHelpWinUIForm.CloseWindow;
begin
  Close;
end;

procedure TCWSHelpWinUIForm.TitleBarAttach(const ABar: TCWSFMXTitleBar);
begin
  FTitleBar := ABar;
  FTitleBar.LayoutContent;
  AttachChrome;
end;

procedure TCWSHelpWinUIForm.TitleBarDetach(const ABar: TCWSFMXTitleBar);
begin
  if FTitleBar <> ABar then
    Exit;
  FTitleBar := nil;
  if not (csDestroying in ComponentState) and (FChrome <> nil) then
    FChrome.Detach;
end;

{ ---- ICWSFMXWindowChromeClient ---- }

function TCWSHelpWinUIForm.ChromeHitTest(const AClientPoint: TPointF): TCWSFMXHitArea;
begin
  Result := whaNone;
  if FTitleBar <> nil then
    Result := FTitleBar.HitTestArea(AClientPoint);
end;

procedure TCWSHelpWinUIForm.ChromeActiveChanged(const AActive: Boolean);
begin
  if FTitleBar <> nil then
    FTitleBar.SetWindowActive(AActive);
end;

procedure TCWSHelpWinUIForm.ChromeMaximizedChanged(const AMaximized: Boolean);
begin
  if FTitleBar <> nil then
  begin
    FTitleBar.SetWindowMaximized(AMaximized);
    FTitleBar.SetMaxButtonNonClientState(False, False);
  end;
end;

procedure TCWSHelpWinUIForm.ChromeMaxButtonState(const AHover, APressed: Boolean);
begin
  if FTitleBar <> nil then
    FTitleBar.SetMaxButtonNonClientState(AHover, APressed);
end;

procedure TCWSHelpWinUIForm.ChromeMaxButtonClick;
begin
  ToggleMaximizeWindow;
end;

procedure TCWSHelpWinUIForm.ChromeCaptionChanged;
begin
  if FTitleBar <> nil then
    FTitleBar.Repaint;
end;

procedure TCWSHelpWinUIForm.ChromeSystemThemeChanged;
begin
  // the skin resolves the palette of the owning form again
  NotifyPaletteClients(Self);
end;

function TCWSHelpWinUIForm.ChromeSystemMenuRequest(const ASource: TCWSFMXSysMenuSource;
  const AScreenPoint: TPoint): Boolean;
begin
  Result := (FTitleBar <> nil) and FTitleBar.SystemMenu.HandleRequest(ASource, AScreenPoint);
end;

{ ---- ICWSFMXSystemMenuHost, ICWSFMXPaletteSource ---- }

function TCWSHelpWinUIForm.GetSystemMenuChrome: ICWSFMXWindowChrome;
begin
  Result := FChrome;
end;

function TCWSHelpWinUIForm.GetSystemMenuPalette: TCWSFMXPalette;
begin
  Result := FPalette;
end;

function TCWSHelpWinUIForm.GetSystemMenuAnchor: TPointF;
begin
  Result := PointF(0, 0);
  if FTitleBar <> nil then
    Result.Y := FTitleBar.Height;
end;

function TCWSHelpWinUIForm.GetPalette: TCWSFMXPalette;
begin
  Result := FPalette;
end;

end.
