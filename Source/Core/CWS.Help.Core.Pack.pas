unit CWS.Help.Core.Pack;

{ Packs a content folder (help.json, topics, images) into a zip archive for
  TCWSHelpZipSource / TCWSHelpResourceSource. RTL only. }

interface

uses
  System.SysUtils, System.Classes, System.Zip;

type
  TCWSHelpPacker = class
  public
    /// <summary>Zips the files of AFolder with paths relative to it ('/'
    /// separators, UTF-8 names). Skipped: names starting with '.', __history,
    /// __recovery, *.bak, *.tmp and AZipFile itself. The archive is written to
    /// a temporary file which then replaces AZipFile. Raises
    /// ECWSHelpContentError when AFolder does not exist.</summary>
    class procedure PackFolder(const AFolder, AZipFile: string); static;
  end;

implementation

uses
  {$IFDEF POSIX}
  Posix.Unistd,
  {$ENDIF}
  System.IOUtils,
  CWS.Help.Core.Content;

function IsSkippedName(const AName: string): Boolean;
begin
  Result := AName.StartsWith('.') or SameText(AName, '__history') or
    SameText(AName, '__recovery');
end;

procedure AddFolder(AZip: TZipFile; const AFolder, APrefix, AZipFile: string);
var
  LPath, LName, LExtension: string;
begin
  for LPath in TDirectory.GetFiles(AFolder) do
  begin
    LName := ExtractFileName(LPath);
    LExtension := ExtractFileExt(LName);
    if IsSkippedName(LName) or SameText(LExtension, '.bak') or SameText(LExtension, '.tmp') or
      SameFileName(LPath, AZipFile) then
      Continue;
    AZip.Add(LPath, APrefix + LName);
  end;
  for LPath in TDirectory.GetDirectories(AFolder) do
  begin
    LName := ExtractFileName(LPath);
    if not IsSkippedName(LName) then
      AddFolder(AZip, LPath, APrefix + LName + '/', AZipFile);
  end;
end;

class procedure TCWSHelpPacker.PackFolder(const AFolder, AZipFile: string);
var
  LFolder, LTarget, LTemp: string;
  LZip: TZipFile;
begin
  LFolder := TPath.GetFullPath(AFolder);
  LTarget := TPath.GetFullPath(AZipFile);
  if not TDirectory.Exists(LFolder) then
    raise ECWSHelpContentError.CreateFmt('Help folder "%s" not found', [AFolder]);
  LTemp := CWSHelpTempFileName(LTarget);
  try
    LZip := TZipFile.Create;
    try
      LZip.Open(LTemp, zmWrite);
      AddFolder(LZip, LFolder, '', LTarget);
      LZip.Close;
    finally
      LZip.Free;
    end;
    CWSHelpReplaceFile(LTemp, LTarget);
  finally
    System.SysUtils.DeleteFile(LTemp); // only left after a failure
  end;
end;

end.
