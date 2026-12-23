@echo off
rem Builds the Fluent look of the VCL controls and its demo (Win32 + Win64):
rem CWSHelpCore, CWSHelpVcl, CWStudio_ComponentsRT and CWSHelpVclFluent packages
rem and VclFluentDemo into build\VclFluent\<platform>.
rem
rem Needs the CWStudio Components Library (VCL). Its root folder is taken from
rem the environment variable CWSVCL_LIB, by default
rem C:\Projekty\CWStudio-Components-Library. The library is only read: everything
rem is compiled into our build folder. Without it the script does nothing and
rem returns 0.
setlocal
set ROOT=%~dp0
if not defined CWSVCL_LIB set CWSVCL_LIB=C:\Projekty\CWStudio-Components-Library
if not exist "%CWSVCL_LIB%\CWStudio_ComponentsRT.dpk" (
  echo NOTE: CWStudio Components Library not found in "%CWSVCL_LIB%".
  echo NOTE: The Fluent look and its demo were SKIPPED ^(set CWSVCL_LIB to build them^).
  exit /b 0
)
call "C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat"
set NS=-NSSystem;Winapi;System.Win;Vcl;Data
set OUT=%ROOT%build\VclFluent
for %%D in (Win32 Win32\pkg Win64 Win64\pkg) do if not exist "%OUT%\%%D" mkdir "%OUT%\%%D"

for %%P in (32 64) do call :build %%P || goto :error
echo VCL FLUENT BUILD OK
exit /b 0

:build
set PKG=%OUT%\Win%1\pkg
set DCC=dcc%1 -B -Q -W+ -H+ %NS%
set PKGOUT=-N0"%PKG%" -LE"%PKG%" -LN"%PKG%" -U"%PKG%"
pushd "%ROOT%Packages"
echo === Packages Win%1 ===
%DCC% %PKGOUT% CWSHelpCore.dpk || (popd & exit /b 1)
%DCC% %PKGOUT% CWSHelpVcl.dpk || (popd & exit /b 1)
echo --- CWStudio_ComponentsRT (library, messages are not ours) ---
pushd "%CWSVCL_LIB%"
%DCC% -W- -H- %PKGOUT% CWStudio_ComponentsRT.dpk || (popd & popd & exit /b 1)
popd
%DCC% %PKGOUT% CWSHelpVclFluent.dpk || (popd & exit /b 1)
popd
pushd "%ROOT%Samples\VclFluentDemo"
echo === VclFluentDemo Win%1 ===
brcc32 -fo"%OUT%\Win%1\VclFluentDemo.res" VclFluentDemo.rc || (popd & exit /b 1)
rem the library units come compiled from its package, their warnings are not ours
%DCC% -DDEBUG -U..\..\Source\Core;..\..\Source\Vcl;..\..\Source\Vcl\Fluent;"%PKG%" -R"%OUT%\Win%1" -N0"%OUT%\Win%1" -E"%OUT%\Win%1" VclFluentDemo.dpr || (popd & exit /b 1)
popd
exit /b 0

:error
echo VCL FLUENT BUILD FAILED
exit /b 1
