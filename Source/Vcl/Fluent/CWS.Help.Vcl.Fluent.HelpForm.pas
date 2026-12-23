unit CWS.Help.Vcl.Fluent.HelpForm;

{ The F1 window of the Fluent look: the native frame, with its caption in the
  colour of the toolbar below it.

  The caption stays native: move, size, snap layouts, the system menu and
  accessibility are those of Windows. DWM colours it (Windows 11) or at least
  switches it between light and dark (Windows 10 20H1 and later).

  There is no Mica on purpose. It shows only where a window paints transparent
  pixels, which the GDI controls below the caption cannot do: the caption alone
  would have another colour than the toolbar it belongs to. }

interface

uses
  System.Classes,
  CWS.Help.Vcl.HelpForm;

type
  /// <summary>Help window with a caption in the colours of the theme
  /// (TCWSHelpManager.FormClass).</summary>
  TCWSHelpFluentForm = class(TCWSHelpForm)
  private
    procedure ThemeChanged(Sender: TObject);
    procedure ApplyFrame;
  protected
    procedure CreateWnd; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

implementation

uses
  Winapi.Windows, Winapi.DwmApi, Vcl.Graphics,
  CWS.Help.Vcl.Fluent.Theme;

const
  // attributes of newer Windows versions; older ones refuse them
  DWMWA_DARK_MODE = 20;
  DWMWA_CAPTION_BACK = 35;
  DWMWA_CAPTION_TEXT = 36;

{ TCWSHelpFluentForm }

constructor TCWSHelpFluentForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  StyleElements := []; // no frame of a VCL style around the Fluent controls
  TCWSHelpFluentTheme.Instance.AddListener(ThemeChanged);
  ApplyFrame;
end;

destructor TCWSHelpFluentForm.Destroy;
begin
  TCWSHelpFluentTheme.RemoveListener(ThemeChanged);
  inherited;
end;

procedure TCWSHelpFluentForm.ThemeChanged(Sender: TObject);
begin
  ApplyFrame;
end;

procedure TCWSHelpFluentForm.CreateWnd;
begin
  inherited;
  ApplyFrame;
end;

procedure TCWSHelpFluentForm.ApplyFrame;
var
  LPalette: TCWSHelpFluentPalette;
  LDark: BOOL;
  LColor: COLORREF;
begin
  LPalette := TCWSHelpFluentTheme.Instance.Palette;
  Color := LPalette.Panel; // seen for a moment while the window grows
  if not HandleAllocated then
    Exit;
  LDark := LPalette.IsDark;
  DwmSetWindowAttribute(Handle, DWMWA_DARK_MODE, @LDark, SizeOf(LDark));
  LColor := ColorToRGB(LPalette.Panel);
  DwmSetWindowAttribute(Handle, DWMWA_CAPTION_BACK, @LColor, SizeOf(LColor));
  LColor := ColorToRGB(LPalette.Text);
  DwmSetWindowAttribute(Handle, DWMWA_CAPTION_TEXT, @LColor, SizeOf(LColor));
end;

end.
