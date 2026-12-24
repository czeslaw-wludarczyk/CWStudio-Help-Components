@echo off
rem Builds the help editor (Tools\HelpEditor) and its console test for Win32 and
rem Win64 and runs the test. Output goes to build\Editor\<platform>.
rem Usage: build_editor.bat [32 or 64]   (default: both)
rem
rem The editor needs the CWStudio FMX Components Library. Its root folder is taken
rem from the environment variable CWSFMX_LIB, by default the CatalogRepository of
rem the current user. The library is only read: everything is compiled into our
rem build folder. Without it the script builds the test only and returns 0.
setlocal
call "C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat"
set ROOT=%~dp0
if not defined CWSFMX_LIB set CWSFMX_LIB=%USERPROFILE%\Documents\Embarcadero\Studio\37.0\CatalogRepository\CWStudio-FMX-Components-Library
set HASLIB=1
if not exist "%CWSFMX_LIB%\Source\CWSFMX.WinUI.Form.pas" set HASLIB=
set NS=-NSSystem;Winapi;System.Win;Data
set BITLIST=32 64
if not "%1"=="" set BITLIST=%1

for %%P in (%BITLIST%) do call :build %%P || goto :error

if not defined HASLIB (
  echo NOTE: CWStudio FMX Components Library not found in "%CWSFMX_LIB%".
  echo NOTE: The help editor was SKIPPED ^(set CWSFMX_LIB to build it^).
  exit /b 0
)
echo EDITOR BUILD OK
exit /b 0

:build
set BITS=%1
set PLAT=Win%BITS%
set OUT=%ROOT%build\Editor\%PLAT%
for %%D in (obj testobj) do if not exist "%OUT%\%%D" mkdir "%OUT%\%%D"
set DCC=dcc%BITS% -B -Q -DDEBUG %NS%
pushd "%ROOT%Tools\HelpEditor"
echo === CWSHelpEditorTests (%PLAT%) ===
%DCC% -W+ -H+ -U"%ROOT%Source\Core" -N0"%OUT%\testobj" -E"%OUT%" CWSHelpEditorTests.dpr || (popd & exit /b 1)
"%OUT%\CWSHelpEditorTests.exe" "%ROOT%Samples\Content" || (popd & exit /b 1)
if not defined HASLIB (popd & exit /b 0)
echo === CWSHelpEditor (%PLAT%) ===
brcc32 -fo"%OUT%\obj\CWSHelpEditor.res" CWSHelpEditor.rc || (popd & exit /b 1)
%DCC% -W+ -H+ -U"%ROOT%Source\Core;%ROOT%Source\Fmx;%ROOT%Source\Fmx\WinUI;%CWSFMX_LIB%\Source" -R"%OUT%\obj" -N0"%OUT%\obj" -E"%OUT%" CWSHelpEditor.dpr || (popd & exit /b 1)
popd
exit /b 0

:error
echo EDITOR BUILD FAILED
exit /b 1
