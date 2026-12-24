@echo off
rem Builds the CWSHelpCore runtime package and the console test runner
rem (Win32 + Win64), packs Samples\Content into Samples\HelpPack.zip,
rem compiles the Core units for Linux64 and macOS ARM64 (units only, no
rem linking) and runs the tests. Output goes to build\<platform>.
setlocal
call "C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat"
set ROOT=%~dp0
set NS=-NSSystem;Winapi;System.Win
set CORE_UNITS=Types Document InlineParser Parser Style Viewer Canvas Layout.Types InlineLayout Highlight Layout Content Project Check Pack Search HelpSystem
for %%D in (Win32 Win32\pkg Win64 Win64\pkg Linux64 OSXARM64) do if not exist "%ROOT%build\%%D" mkdir "%ROOT%build\%%D"

pushd "%ROOT%Packages"
echo === Package CWSHelpCore (Win32) ===
dcc32 -B -Q -W+ -H+ %NS% -N0..\build\Win32\pkg -LE..\build\Win32\pkg -LN..\build\Win32\pkg CWSHelpCore.dpk || goto :error
echo === Package CWSHelpCore (Win64) ===
dcc64 -B -Q -W+ -H+ %NS% -N0..\build\Win64\pkg -LE..\build\Win64\pkg -LN..\build\Win64\pkg CWSHelpCore.dpk || goto :error
popd

pushd "%ROOT%Source\Core"
echo === Core units (Linux64) ===
for %%U in (%CORE_UNITS%) do (
  dcclinux64 -Q -W+ -H+ -NSSystem -N0..\..\build\Linux64 CWS.Help.Core.%%U.pas || goto :error_core
)
echo === Core units (macOS ARM64) ===
for %%U in (%CORE_UNITS%) do (
  dccosxarm64 -Q -W+ -H+ -NSSystem -N0..\..\build\OSXARM64 CWS.Help.Core.%%U.pas || goto :error_core
)
popd

echo === Samples\HelpPack.zip ===
if exist "%ROOT%Samples\HelpPack.zip" del "%ROOT%Samples\HelpPack.zip"
powershell -NoProfile -ExecutionPolicy Bypass -Command "Compress-Archive -Path '%ROOT%Samples\Content\*' -DestinationPath '%ROOT%Samples\HelpPack.zip' -Force" || goto :error

pushd "%ROOT%Tests"
echo === Tests (Win32) ===
dcc32 -B -Q -W+ -H+ %NS% -$C+ -U..\Source\Core -N0..\build\Win32 -E..\build\Win32 CWSHelpCoreTests.dpr || goto :error
echo === Tests (Win64) ===
dcc64 -B -Q -W+ -H+ %NS% -$C+ -U..\Source\Core -N0..\build\Win64 -E..\build\Win64 CWSHelpCoreTests.dpr || goto :error
popd

echo === Run Win32 ===
"%ROOT%build\Win32\CWSHelpCoreTests.exe" || goto :error
echo === Run Win64 ===
"%ROOT%build\Win64\CWSHelpCoreTests.exe" || goto :error
echo BUILD AND TESTS OK
exit /b 0

:error_core
popd
:error
echo BUILD OR TESTS FAILED
exit /b 1
