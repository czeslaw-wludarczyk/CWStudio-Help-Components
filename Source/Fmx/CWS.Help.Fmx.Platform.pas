unit CWS.Help.Fmx.Platform;

{ Platform specific helpers (kept in one place so the UI units stay free of IFDEFs). }

interface

/// <summary>Opens a URL or file with the system default handler.
/// Returns False when the platform is not supported or the call failed.</summary>
function CWSHelpOpenUrl(const AUrl: string): Boolean;

implementation

uses
  System.SysUtils,
  {$IF Defined(MSWINDOWS)}
  Winapi.Windows, Winapi.ShellAPI
  {$ELSEIF Defined(MACOS) and not Defined(IOS)}
  Macapi.AppKit, Macapi.Foundation, Macapi.Helpers
  {$ELSEIF Defined(LINUX)}
  Posix.Stdlib
  {$ENDIF};

function CWSHelpOpenUrl(const AUrl: string): Boolean;
{$IF Defined(MSWINDOWS)}
begin
  Result := ShellExecute(0, 'open', PChar(AUrl), nil, nil, SW_SHOWNORMAL) > 32;
end;
{$ELSEIF Defined(MACOS) and not Defined(IOS)}
var
  LUrl: NSURL;
begin
  LUrl := TNSURL.Wrap(TNSURL.OCClass.URLWithString(StrToNSStr(AUrl)));
  Result := (LUrl <> nil) and TNSWorkspace.Wrap(TNSWorkspace.OCClass.sharedWorkspace).openURL(LUrl);
end;
{$ELSEIF Defined(LINUX)}
var
  LCommand: UTF8String;
begin
  // Single-quote the URL for the shell; run detached.
  LCommand := UTF8String('xdg-open ''' + AUrl.Replace('''', '''\''''') + ''' >/dev/null 2>&1 &');
  Result := _system(MarshaledAString(LCommand)) = 0;
end;
{$ELSE}
begin
  Result := False;
end;
{$ENDIF}

end.
