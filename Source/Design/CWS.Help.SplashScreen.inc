{ Logo of the packages on the splash screen of the IDE and in Help > About, included
  by the Reg units of both design-time packages (see CWS.Help.DesignEditors.inc).
  Needs in the uses clause: System.SysUtils, Vcl.Graphics and ToolsAPI, and before the
  include the constants CWSHelpPluginCaption and CWSHelpPluginDescription. The bitmap
  CWSHELP_SPLASH is in CWS.Help.Palette.dcr. }

const
  /// <summary>Version shown by the IDE; keep it equal to the version of the packages.</summary>
  CWSHelpPluginVersion = '1.0.0';
  CWSHelpPluginCopyright = 'Copyright (c) 2026 Czes'#$0142'aw W'#$0142'udarczyk, CWStudio';

var
  GAboutBoxIndex: Integer = -1;
  // The About box keeps the handle, so the bitmap lives until the finalization
  GAboutBitmap: Vcl.Graphics.TBitmap = nil;

function LoadPluginBitmap: Vcl.Graphics.TBitmap;
begin
  Result := Vcl.Graphics.TBitmap.Create;
  try
    Result.LoadFromResourceName(HInstance, 'CWSHELP_SPLASH');
  except
    Result.Free;
    raise;
  end;
end;

procedure RegisterSplashScreen;
var
  LBitmap: Vcl.Graphics.TBitmap;
begin
  // Assigned only while the IDE starts; a package installed later skips it
  if not Assigned(SplashScreenServices) then
    Exit;
  LBitmap := LoadPluginBitmap;
  try
    SplashScreenServices.AddPluginBitmap(CWSHelpPluginCaption + ' ' + CWSHelpPluginVersion,
      LBitmap.Handle, False, 'V' + CWSHelpPluginVersion);
  finally
    LBitmap.Free;
  end;
end;

procedure RegisterAboutBox;
var
  LServices: IOTAAboutBoxServices;
begin
  if not Supports(BorlandIDEServices, IOTAAboutBoxServices, LServices) then
    Exit;
  GAboutBitmap := LoadPluginBitmap;
  GAboutBoxIndex := LServices.AddPluginInfo(CWSHelpPluginCaption + ' ' + CWSHelpPluginVersion,
    CWSHelpPluginDescription + sLineBreak + CWSHelpPluginCopyright,
    GAboutBitmap.Handle, False, 'V' + CWSHelpPluginVersion);
end;

procedure UnregisterAboutBox;
var
  LServices: IOTAAboutBoxServices;
begin
  if (GAboutBoxIndex <> -1) and Supports(BorlandIDEServices, IOTAAboutBoxServices, LServices) then
    LServices.RemovePluginInfo(GAboutBoxIndex);
  GAboutBoxIndex := -1;
  FreeAndNil(GAboutBitmap);
end;
