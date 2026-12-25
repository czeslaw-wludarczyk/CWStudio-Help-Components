@echo off
rem Builds and tests the library for developers (to install the components use Install.bat).
rem Usage: build.bat [target ...] [32 or 64]
rem
rem   core       CWSHelpCore package, the Core units for Linux64 and macOS ARM64 (compiled
rem   (tests)    only), Samples\HelpPack.zip, the console tests and their run
rem   vcl        CWSHelpVcl and dclCWSHelpVcl packages, VclDemo
rem   vclfluent  CWSHelpVclFluent package, VclFluentDemo      (needs CWSVCL_LIB)
rem   fmx        CWSHelpFmx and dclCWSHelpFmx packages, FmxDemo, the FMX units for Linux64
rem              and macOS ARM64 (compiled only)
rem   fmxwinui   CWSHelpFmxWinUI package, FmxWinUIDemo, its unit for macOS ARM64 (compiled
rem              only)                                        (needs CWSFMX_LIB)
rem   editor     the tests of the help editor and their run, its built-in help
rem              (Tools\HelpEditor\MakeHelp.ps1) and the help editor
rem                                                           (the editor needs CWSFMX_LIB)
rem   all        everything in this order (default); stops at the first failure
rem   32, 64     only Win32 or only Win64 (default: both)
rem
rem Output:  core, vcl  build\<platform>       vclfluent  build\VclFluent\<platform>
rem          fmx        build\Fmx\<platform>   fmxwinui   build\FmxWinUI\<platform>
rem          editor     build\Editor\<platform>
rem Targets with different output folders can run at the same time. "core" and "vcl" share
rem build\<platform>: do not run these two at the same time (and "all" with none of them).
rem
rem CWSVCL_LIB = folder of the CWStudio Components Library (VCL), CWSFMX_LIB = folder of the
rem CWStudio FMX Components Library; by default both are searched in the CatalogRepository of
rem the current user.
rem The libraries are only read: they are compiled into our build folder. What needs a
rem library that is not there is skipped with a note, and that is not an error.
setlocal
set ROOT=%~dp0
set TARGETS=
set BITLIST=
:next_arg
if "%~1"=="" goto :args_done
set ARG=
for %%T in (core vcl vclfluent fmx fmxwinui editor) do if /i "%~1"=="%%T" set ARG=%%T
if /i "%~1"=="tests" set ARG=core
if /i "%~1"=="all" set ARG=core vcl vclfluent fmx fmxwinui editor
if "%~1"=="32" set BITLIST=%BITLIST% 32
if "%~1"=="64" set BITLIST=%BITLIST% 64
if not "%~1"=="32" if not "%~1"=="64" if not defined ARG goto :usage
if defined ARG set TARGETS=%TARGETS% %ARG%
shift
goto :next_arg
:args_done
if not defined TARGETS set TARGETS=core vcl vclfluent fmx fmxwinui editor
if not defined BITLIST set BITLIST=32 64

call "C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat"
if not defined CWSVCL_LIB set CWSVCL_LIB=%USERPROFILE%\Documents\Embarcadero\Studio\37.0\CatalogRepository\CWStudio-Components-Library
if not defined CWSFMX_LIB set CWSFMX_LIB=%USERPROFILE%\Documents\Embarcadero\Studio\37.0\CatalogRepository\CWStudio-FMX-Components-Library
set SRC=%ROOT%Source
set FLAGS=-B -Q -W+ -H+
set SKIPPED=

for %%T in (%TARGETS%) do (
  echo ##### %%T #####
  call :%%T || goto :error
)
echo.
if defined SKIPPED echo NOTE: SKIPPED because a library was not found ^(see the notes above^):%SKIPPED%
echo BUILD OK:%TARGETS%
exit /b 0

:usage
echo Unknown argument "%~1".
echo Usage: build.bat [core^|tests^|vcl^|vclfluent^|fmx^|fmxwinui^|editor^|all] [32^|64]
exit /b 2

:error
echo.
echo BUILD FAILED
exit /b 1

rem ------------------------------------------------------------------ targets
:core
set NS=-NSSystem;Winapi;System.Win
set CORE_UNITS=Types Document InlineParser Parser Style Viewer Canvas Layout.Types InlineLayout Highlight Layout Content Project Check Pack Search HelpSystem Texts
for %%B in (%BITLIST%) do call :package %%B "%ROOT%build\Win%%B" CWSHelpCore || exit /b 1
for %%P in (linux64:Linux64 osxarm64:OSXARM64) do for /f "tokens=1,2 delims=:" %%A in ("%%P") do (
  echo === Core units %%B ===
  if not exist "%ROOT%build\%%B" mkdir "%ROOT%build\%%B"
  for %%U in (%CORE_UNITS%) do (
    dcc%%A -Q -W+ -H+ -NSSystem -U"%SRC%\Core" -N0"%ROOT%build\%%B" "%SRC%\Core\CWS.Help.Core.%%U.pas" || exit /b 1
  )
)
echo === Samples\HelpPack.zip ===
if exist "%ROOT%Samples\HelpPack.zip" del "%ROOT%Samples\HelpPack.zip"
powershell -NoProfile -ExecutionPolicy Bypass -Command "Compress-Archive -Path '%ROOT%Samples\Content\*' -DestinationPath '%ROOT%Samples\HelpPack.zip' -Force" || exit /b 1
for %%B in (%BITLIST%) do (
  call :program %%B "%ROOT%build\Win%%B" "" Tests CWSHelpCoreTests "%SRC%\Core" -$C+ || exit /b 1
  "%ROOT%build\Win%%B\CWSHelpCoreTests.exe" || exit /b 1
)
exit /b 0

:vcl
set NS=-NSSystem;Winapi;System.Win;Vcl;Data
for %%B in (%BITLIST%) do (
  for %%P in (CWSHelpCore CWSHelpVcl dclCWSHelpVcl) do call :package %%B "%ROOT%build\Win%%B" %%P || exit /b 1
  call :program %%B "%ROOT%build\Win%%B" \obj Samples\VclDemo VclDemo "%SRC%\Core;%SRC%\Vcl" -DDEBUG || exit /b 1
)
exit /b 0

:vclfluent
if not exist "%CWSVCL_LIB%\CWStudio_ComponentsRT.dpk" (
  echo NOTE: CWStudio Components Library not found in "%CWSVCL_LIB%".
  echo NOTE: The Fluent look and its demo were SKIPPED ^(set CWSVCL_LIB to build them^).
  set SKIPPED=%SKIPPED% vclfluent
  exit /b 0
)
set NS=-NSSystem;Winapi;System.Win;Vcl;Data
set OUT=%ROOT%build\VclFluent
for %%B in (%BITLIST%) do (
  for %%P in (CWSHelpCore CWSHelpVcl) do call :package %%B "%OUT%\Win%%B" %%P || exit /b 1
  call :library %%B "%OUT%\Win%%B" "%CWSVCL_LIB%" CWStudio_ComponentsRT || exit /b 1
  call :package %%B "%OUT%\Win%%B" CWSHelpVclFluent || exit /b 1
  rem the library units come compiled from its package, their warnings are not ours
  call :program %%B "%OUT%\Win%%B" "" Samples\VclFluentDemo VclFluentDemo "%SRC%\Core;%SRC%\Vcl;%SRC%\Vcl\Fluent;%OUT%\Win%%B\pkg" -DDEBUG || exit /b 1
)
exit /b 0

:fmx
set NS=-NSSystem;Winapi;System.Win;Data;Posix
set OUT=%ROOT%build\Fmx
set FMX_UNITS=CWS.Help.Fmx.Canvas.pas CWS.Help.Fmx.Skin.pas CWS.Help.Fmx.EditMenu.pas CWS.Help.Fmx.Viewer.pas CWS.Help.Fmx.Container.pas CWS.Help.Fmx.HelpForm.pas
for %%B in (%BITLIST%) do (
  for %%P in (CWSHelpCore CWSHelpFmx dclCWSHelpFmx) do call :package %%B "%OUT%\Win%%B" %%P || exit /b 1
  call :program %%B "%OUT%\Win%%B" "" Samples\FmxDemo FmxDemo "%SRC%\Core;%SRC%\Fmx" -DDEBUG || exit /b 1
)
set LINUX_UNITS=%FMX_UNITS%
if not exist "%BDS%\lib\linux64\release\FMX.Graphics.dcu" (
  echo NOTE: FMX for Linux64 is not installed ^(FMXLinux add-on^); only the platform unit is compiled.
  set LINUX_UNITS=
)
call :units linux64 "%OUT%\Linux64" "%SRC%\Fmx" "%SRC%\Core" "CWS.Help.Fmx.Platform.pas %LINUX_UNITS%" || exit /b 1
call :units osxarm64 "%OUT%\OSXARM64" "%SRC%\Fmx" "%SRC%\Core" "CWS.Help.Fmx.Platform.pas %FMX_UNITS%" || exit /b 1
exit /b 0

:fmxwinui
if not exist "%CWSFMX_LIB%\Packages\CWSFMXComponents.dpk" (
  echo NOTE: CWStudio FMX Components Library not found in "%CWSFMX_LIB%".
  echo NOTE: The WinUI look and its demo were SKIPPED ^(set CWSFMX_LIB to build them^).
  set SKIPPED=%SKIPPED% fmxwinui
  exit /b 0
)
set NS=-NSSystem;Winapi;System.Win;Data;Posix
set OUT=%ROOT%build\FmxWinUI
for %%B in (%BITLIST%) do (
  for %%P in (CWSHelpCore CWSHelpFmx) do call :package %%B "%OUT%\Win%%B" %%P || exit /b 1
  call :library %%B "%OUT%\Win%%B" "%CWSFMX_LIB%\Packages" CWSFMXComponents || exit /b 1
  call :package %%B "%OUT%\Win%%B" CWSHelpFmxWinUI || exit /b 1
  call :program %%B "%OUT%\Win%%B" "" Samples\FmxWinUIDemo FmxWinUIDemo "%SRC%\Core;%SRC%\Fmx;%SRC%\Fmx\WinUI;%CWSFMX_LIB%\Source" -DDEBUG || exit /b 1
)
call :units osxarm64 "%OUT%\OSXARM64" "%SRC%\Fmx\WinUI" "%SRC%\Core;%SRC%\Fmx;%CWSFMX_LIB%\Source" CWS.Help.Fmx.WinUI.pas || exit /b 1
exit /b 0

:editor
set NS=-NSSystem;Winapi;System.Win;Data
set OUT=%ROOT%build\Editor
for %%B in (%BITLIST%) do (
  call :program %%B "%OUT%\Win%%B" \testobj Tools\HelpEditor CWSHelpEditorTests "%SRC%\Core" -DDEBUG || exit /b 1
  "%OUT%\Win%%B\CWSHelpEditorTests.exe" "%ROOT%Samples\Content" "%ROOT%Tools\HelpEditor\Help" || exit /b 1
)
if not exist "%CWSFMX_LIB%\Source\CWSFMX.WinUI.Form.pas" (
  echo NOTE: CWStudio FMX Components Library not found in "%CWSFMX_LIB%".
  echo NOTE: The help editor was SKIPPED ^(set CWSFMX_LIB to build it^).
  set SKIPPED=%SKIPPED% editor
  exit /b 0
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%Tools\HelpEditor\MakeHelp.ps1" || exit /b 1
for %%B in (%BITLIST%) do (
  call :program %%B "%OUT%\Win%%B" \obj Tools\HelpEditor CWSHelpEditor "%SRC%\Core;%SRC%\Fmx;%SRC%\Fmx\WinUI;%CWSFMX_LIB%\Source" -DDEBUG || exit /b 1
)
exit /b 0

rem ------------------------------------------------------------------ steps
rem :package <bits> <output folder> <name>    one of our packages into <output folder>\pkg
:package
setlocal
echo === Package %3 (Win%1) ===
if not exist "%~2\pkg" mkdir "%~2\pkg"
cd /d "%ROOT%Packages"
dcc%1 %FLAGS% %NS% -N0"%~2\pkg" -LE"%~2\pkg" -LN"%~2\pkg" -U"%~2\pkg" %3.dpk
exit /b %ERRORLEVEL%

rem :library <bits> <output folder> <folder of the .dpk> <name>    a package that is not ours
:library
setlocal
echo === Package %4 (Win%1, library: messages are not ours) ===
cd /d "%~3"
dcc%1 -B -Q -W- -H- %NS% -N0"%~2\pkg" -LE"%~2\pkg" -LN"%~2\pkg" -U"%~2\pkg" %4.dpk
exit /b %ERRORLEVEL%

rem :program <bits> <output folder> <\subfolder for .dcu or ""> <source folder> <name> <unit path> <options>
:program
setlocal
echo === %5 (Win%1) ===
set OBJ=%~2%~3
if not exist "%OBJ%" mkdir "%OBJ%"
cd /d "%ROOT%%~4"
if exist %5.rc (
  rem a %5.res left by the IDE or msbuild would be linked instead of this one; they write it anew
  if exist %5.res del /q %5.res
  brcc32 -fo"%OBJ%\%5.res" %5.rc || exit /b 1
)
dcc%1 %FLAGS% %NS% %7 -U"%~6" -R"%OBJ%" -N0"%OBJ%" -E"%~2" %5.dpr
exit /b %ERRORLEVEL%

rem :units <linux64 or osxarm64> <output folder> <source folder> <unit path> <"units">    no linking
:units
setlocal
echo === Units of %~3 (%1) ===
if not exist "%~2" mkdir "%~2"
cd /d "%~3"
dcc%1 %FLAGS% %NS% -U"%~4;%BDS%\lib\%1\release" -N0"%~2" -NO"%~2" %~5
exit /b %ERRORLEVEL%
