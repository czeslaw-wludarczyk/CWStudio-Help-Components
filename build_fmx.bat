@echo off
rem Builds the FMX part: CWSHelpCore + CWSHelpFmx packages and the FmxDemo app
rem (Win32 + Win64) into build\Fmx\<platform>, the design-time package (Win32),
rem and compiles the FMX units (no linking) for Linux64 and macOS ARM64.
rem Warnings and hints are enabled (-W+ -H+) for our units.
setlocal
call "C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat"
set ROOT=%~dp0
set LIB=C:\Program Files (x86)\Embarcadero\Studio\37.0\lib
set NS=-NSSystem;Winapi;System.Win;Data;Posix
for %%D in (Win32 Win32\pkg Win64 Win64\pkg Linux64 OSXARM64) do if not exist "%ROOT%build\Fmx\%%D" mkdir "%ROOT%build\Fmx\%%D"

pushd "%ROOT%Packages"
for %%P in (Win32:dcc32 Win64:dcc64) do for /f "tokens=1,2 delims=:" %%A in ("%%P") do (
  echo === Packages %%A ===
  %%B -B -Q -W+ -H+ %NS% -N0..\build\Fmx\%%A\pkg -LE..\build\Fmx\%%A\pkg -LN..\build\Fmx\%%A\pkg -U..\build\Fmx\%%A\pkg CWSHelpCore.dpk || goto :error
  %%B -B -Q -W+ -H+ %NS% -N0..\build\Fmx\%%A\pkg -LE..\build\Fmx\%%A\pkg -LN..\build\Fmx\%%A\pkg -U..\build\Fmx\%%A\pkg CWSHelpFmx.dpk || goto :error
)
echo === Design-time package (Win32) ===
dcc32 -B -Q -W+ -H+ %NS% -N0..\build\Fmx\Win32\pkg -LE..\build\Fmx\Win32\pkg -LN..\build\Fmx\Win32\pkg -U..\build\Fmx\Win32\pkg dclCWSHelpFmx.dpk || goto :error
popd

pushd "%ROOT%Samples\FmxDemo"
for %%P in (Win32:dcc32 Win64:dcc64) do for /f "tokens=1,2 delims=:" %%A in ("%%P") do (
  echo === FmxDemo %%A ===
  %%B -B -Q -W+ -H+ -DDEBUG %NS% -U..\..\Source\Core;..\..\Source\Fmx -N0..\..\build\Fmx\%%A -E..\..\build\Fmx\%%A FmxDemo.dpr || goto :error
)
popd

pushd "%ROOT%Source\Fmx"
echo === Units Linux64 ===
dcclinux64 -B -Q -W+ -H+ %NS% -U..\Core;"%LIB%\linux64\release" -N0..\..\build\Fmx\Linux64 -NO..\..\build\Fmx\Linux64 CWS.Help.Fmx.Platform.pas || goto :error
if exist "%LIB%\linux64\release\FMX.Graphics.dcu" (
  dcclinux64 -B -Q -W+ -H+ %NS% -U..\Core;"%LIB%\linux64\release" -N0..\..\build\Fmx\Linux64 -NO..\..\build\Fmx\Linux64 CWS.Help.Fmx.Canvas.pas CWS.Help.Fmx.Skin.pas CWS.Help.Fmx.Viewer.pas CWS.Help.Fmx.Container.pas CWS.Help.Fmx.HelpForm.pas || goto :error
) else (
  echo NOTE: FMX for Linux64 is not installed ^(FMXLinux add-on^); only the platform unit was compiled.
)
echo === Units macOS ARM64 ===
dccosxarm64 -B -Q -W+ -H+ %NS% -U..\Core;"%LIB%\osxarm64\release" -N0..\..\build\Fmx\OSXARM64 -NO..\..\build\Fmx\OSXARM64 CWS.Help.Fmx.Platform.pas CWS.Help.Fmx.Canvas.pas CWS.Help.Fmx.Skin.pas CWS.Help.Fmx.Viewer.pas CWS.Help.Fmx.Container.pas CWS.Help.Fmx.HelpForm.pas || goto :error
popd
echo FMX BUILD OK
exit /b 0

:error
echo FMX BUILD FAILED
exit /b 1

