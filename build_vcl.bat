@echo off
rem Builds CWSHelpCore + CWSHelpVcl (+ design-time package) and the VclDemo
rem application for Win32 and Win64. Output goes to build\<platform>.
setlocal
call "C:\Program Files (x86)\Embarcadero\Studio\37.0\bin\rsvars.bat"
set ROOT=%~dp0
set NS=-NSSystem;Winapi;System.Win;Vcl;Data
for %%D in (Win32 Win32\pkg Win32\obj Win64 Win64\pkg Win64\obj) do if not exist "%ROOT%build\%%D" mkdir "%ROOT%build\%%D"

for %%P in (32 64) do call :build %%P || goto :error

echo VCL BUILD OK
exit /b 0

:build
set BITS=%1
set PLAT=Win%BITS%
set OUT=%ROOT%build\%PLAT%
pushd "%ROOT%Packages"
echo === Package CWSHelpCore (%PLAT%) ===
dcc%BITS% -B -Q -W+ -H+ %NS% -N0"%OUT%\pkg" -LE"%OUT%\pkg" -LN"%OUT%\pkg" CWSHelpCore.dpk || (popd & exit /b 1)
echo === Package CWSHelpVcl (%PLAT%) ===
dcc%BITS% -B -Q -W+ -H+ %NS% -N0"%OUT%\pkg" -LE"%OUT%\pkg" -LN"%OUT%\pkg" CWSHelpVcl.dpk || (popd & exit /b 1)
echo === Package dclCWSHelpVcl (%PLAT%) ===
dcc%BITS% -B -Q -W+ -H+ %NS% -N0"%OUT%\pkg" -LE"%OUT%\pkg" -LN"%OUT%\pkg" dclCWSHelpVcl.dpk || (popd & exit /b 1)
popd
pushd "%ROOT%Samples\VclDemo"
echo === VclDemo (%PLAT%) ===
brcc32 -fo"%OUT%\obj\VclDemo.res" VclDemo.rc || (popd & exit /b 1)
dcc%BITS% -B -Q -W+ -H+ -DDEBUG %NS% -U"%ROOT%Source\Core;%ROOT%Source\Vcl" -R"%OUT%\obj" -N0"%OUT%\obj" -E"%OUT%" VclDemo.dpr || (popd & exit /b 1)
popd
exit /b 0

:error
echo VCL BUILD FAILED
exit /b 1
