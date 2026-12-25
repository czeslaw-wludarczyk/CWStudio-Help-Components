unit CWS.HelpEditor.Settings;

{ Settings of the help editor, stored in %APPDATA%\CWSHelpEditor\settings.ini.
  Sizes are kept for 96 dpi. No UI. }

interface

uses
  System.Classes, System.Types;

type
  TCWSHelpEditorSettings = class
  private
    FFileName: string;
    FRecent: TStringList;
  public
    WordWrap: Boolean;
    Maximized: Boolean;
    /// Empty = default place.
    Bounds: TRect;
    TreeWidth: Integer;
    PropertiesHeight: Integer;
    /// Language of the built-in help: 'en', 'pl' or '' = that of Windows.
    Language: string;
    /// Part of editor and preview that belongs to the preview, in percent.
    PreviewPercent: Integer;
    /// <summary>AFileName = '': the settings file of the current user.</summary>
    constructor Create(const AFileName: string = '');
    destructor Destroy; override;
    procedure Load;
    /// <summary>A file that cannot be written is no error.</summary>
    procedure Save;
    /// <summary>Puts AFolder at the top of Recent.</summary>
    procedure AddRecent(const AFolder: string);
    procedure RemoveRecent(const AFolder: string);
    property Recent: TStringList read FRecent;
    property FileName: string read FFileName;
  end;

implementation

uses
  System.SysUtils, System.IOUtils, System.IniFiles, System.Math;

const
  MaxRecent = 8;
  WindowSection = 'Window';
  RecentSection = 'Recent';
  HelpSection = 'Help';

constructor TCWSHelpEditorSettings.Create(const AFileName: string);
begin
  inherited Create;
  FRecent := TStringList.Create;
  FRecent.CaseSensitive := False;
  FFileName := AFileName;
  if FFileName = '' then
    FFileName := TPath.Combine(TPath.GetHomePath, 'CWSHelpEditor\settings.ini')
  else
    FFileName := TPath.GetFullPath(FFileName);
  WordWrap := True;
  TreeWidth := 290;
  PropertiesHeight := 292;
  PreviewPercent := 50;
end;

destructor TCWSHelpEditorSettings.Destroy;
begin
  FRecent.Free;
  inherited;
end;

procedure TCWSHelpEditorSettings.Load;
var
  LIni: TMemIniFile;
  LIndex: Integer;
  LFolder: string;
begin
  LIni := TMemIniFile.Create(FFileName, TEncoding.UTF8);
  try
    WordWrap := LIni.ReadBool('Editor', 'WordWrap', WordWrap);
    Language := LowerCase(LIni.ReadString(HelpSection, 'Language', ''));
    if (Language <> 'en') and (Language <> 'pl') then
      Language := '';
    Maximized := LIni.ReadBool(WindowSection, 'Maximized', Maximized);
    Bounds.Left := LIni.ReadInteger(WindowSection, 'Left', 0);
    Bounds.Top := LIni.ReadInteger(WindowSection, 'Top', 0);
    Bounds.Width := LIni.ReadInteger(WindowSection, 'Width', 0);
    Bounds.Height := LIni.ReadInteger(WindowSection, 'Height', 0);
    TreeWidth := EnsureRange(LIni.ReadInteger(WindowSection, 'TreeWidth', TreeWidth), 100, 2000);
    PropertiesHeight := EnsureRange(LIni.ReadInteger(WindowSection, 'PropertiesHeight',
      PropertiesHeight), 100, 2000);
    PreviewPercent := EnsureRange(LIni.ReadInteger(WindowSection, 'PreviewPercent',
      PreviewPercent), 10, 90);
    FRecent.Clear;
    for LIndex := 1 to MaxRecent do
    begin
      LFolder := LIni.ReadString(RecentSection, 'Folder' + LIndex.ToString, '');
      if (LFolder <> '') and (FRecent.IndexOf(LFolder) < 0) then
        FRecent.Add(LFolder);
    end;
  finally
    LIni.Free;
  end;
end;

procedure TCWSHelpEditorSettings.Save;
var
  LIni: TMemIniFile;
  LIndex: Integer;
begin
  try
    ForceDirectories(ExtractFilePath(FFileName));
    LIni := TMemIniFile.Create(FFileName, TEncoding.UTF8);
    try
      LIni.WriteBool('Editor', 'WordWrap', WordWrap);
      LIni.WriteString(HelpSection, 'Language', Language);
      LIni.WriteBool(WindowSection, 'Maximized', Maximized);
      LIni.WriteInteger(WindowSection, 'Left', Bounds.Left);
      LIni.WriteInteger(WindowSection, 'Top', Bounds.Top);
      LIni.WriteInteger(WindowSection, 'Width', Bounds.Width);
      LIni.WriteInteger(WindowSection, 'Height', Bounds.Height);
      LIni.WriteInteger(WindowSection, 'TreeWidth', TreeWidth);
      LIni.WriteInteger(WindowSection, 'PropertiesHeight', PropertiesHeight);
      LIni.WriteInteger(WindowSection, 'PreviewPercent', PreviewPercent);
      LIni.EraseSection(RecentSection);
      for LIndex := 0 to FRecent.Count - 1 do
        LIni.WriteString(RecentSection, 'Folder' + (LIndex + 1).ToString, FRecent[LIndex]);
      LIni.UpdateFile;
    finally
      LIni.Free;
    end;
  except
    // a profile without write access: the editor works without stored settings
    on E: EFileStreamError do;
    on E: EInOutError do;
  end;
end;

procedure TCWSHelpEditorSettings.AddRecent(const AFolder: string);
begin
  RemoveRecent(AFolder);
  FRecent.Insert(0, AFolder);
  while FRecent.Count > MaxRecent do
    FRecent.Delete(FRecent.Count - 1);
end;

procedure TCWSHelpEditorSettings.RemoveRecent(const AFolder: string);
var
  LIndex: Integer;
begin
  LIndex := FRecent.IndexOf(AFolder);
  if LIndex >= 0 then
    FRecent.Delete(LIndex);
end;

end.
