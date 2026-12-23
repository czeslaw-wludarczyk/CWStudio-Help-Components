@echo off
rem Builds the WinUI 3 look of the FMX controls and its demo (Win32 + Win64):
rem CWSHelpCore, CWSHelpFmx, CWSFMXComponents and CWSHelpFmxWinUI packages and
rem FmxWinUIDemo into build\FmxWinUI\<platform>, and compiles the unit
rem CWS.Help.Fmx.WinUI with the units it uses for macOS ARM64 (no linking).
rem
rem Needs the CWStudio FMX Components Library. Its root folder (with Source and
rem Packages) is taken from the environment variable CWSFMX_LIB, by default the
rem CatalogRepository of the current user. The library is only read: everything
rem is compiled into our build folder. Without it the script does nothing and
rem returns 0.
setlocal
set ROOT=%~dp0
if not defined CWSFMX_LIB set CWSFMX_LIB=%USERPROFILE%\Documents\Embarcadero\Studio\37.0\CatalogRepository\CWStudio-FMX-Components-Library
if not exist "%CWSFMX_LIB%\Packages\CWSFMXComponents.dpk" (
  echo NOTE: CWStudio FMX Components Library not found in "%CWSFMX_LIB%".
  echo NOTE: The WinUI look and its demo were SKIPPED ^(set CWSFMX_LIB to build them^).
  exit /b 0
)
call "C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat"
set LIB=C:\Program Files (x86)\Embarcadero\Studio\37.0\lib
set NS=-NSSystem;Winapi;System.Win;Data;Posix
set OUT=%ROOT%build\FmxWinUI
for %%D in (Win32 Win32\pkg Win64 Win64\pkg OSXARM64) do if not exist "%OUT%\%%D" mkdir "%OUT%\%%D"

for %%P in (32 64) do call :build %%P || goto :error

pushd "%ROOT%Source\Fmx\WinUI"
echo === Unit macOS ARM64 ===
dccosxarm64 -B -Q -W+ -H+ %NS% -U..\..\Core;..;"%CWSFMX_LIB%\Source";"%LIB%\osxarm64\release" -N0"%OUT%\OSXARM64" -NO"%OUT%\OSXARM64" CWS.Help.Fmx.WinUI.pas || (popd & goto :error)
popd
echo FMX WINUI BUILD OK
exit /b 0

:build
set PKG=%OUT%\Win%1\pkg
set DCC=dcc%1 -B -Q -W+ -H+ %NS%
set PKGOUT=-N0"%PKG%" -LE"%PKG%" -LN"%PKG%" -U"%PKG%"
pushd "%ROOT%Packages"
echo === Packages Win%1 ===
%DCC% %PKGOUT% CWSHelpCore.dpk || (popd & exit /b 1)
%DCC% %PKGOUT% CWSHelpFmx.dpk || (popd & exit /b 1)
echo --- CWSFMXComponents (library, messages are not ours) ---
pushd "%CWSFMX_LIB%\Packages"
%DCC% -W- -H- %PKGOUT% CWSFMXComponents.dpk || (popd & popd & exit /b 1)
popd
%DCC% %PKGOUT% CWSHelpFmxWinUI.dpk || (popd & exit /b 1)
popd
pushd "%ROOT%Samples\FmxWinUIDemo"
echo === FmxWinUIDemo Win%1 ===
%DCC% -DDEBUG -U..\..\Source\Core;..\..\Source\Fmx;..\..\Source\Fmx\WinUI;"%CWSFMX_LIB%\Source" -N0"%OUT%\Win%1" -E"%OUT%\Win%1" FmxWinUIDemo.dpr || (popd & exit /b 1)
popd
exit /b 0

:error
echo FMX WINUI BUILD FAILED
exit /b 1
