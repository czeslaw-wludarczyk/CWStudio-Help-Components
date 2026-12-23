@echo off
rem Builds and tests everything: Core (+ tests), VCL and FMX libraries and demos, and
rem the Fluent and WinUI looks when the CWStudio component libraries are installed.
setlocal
set ROOT=%~dp0

echo ##### Core + tests #####
call "%ROOT%build.bat" || goto :error
echo ##### VCL #####
call "%ROOT%build_vcl.bat" || goto :error
echo ##### VCL Fluent look #####
call "%ROOT%build_vcl_fluent.bat" || goto :error
echo ##### FMX #####
call "%ROOT%build_fmx.bat" || goto :error
echo ##### FMX WinUI look #####
call "%ROOT%build_fmx_winui.bat" || goto :error

echo.
echo ALL BUILDS OK
exit /b 0

:error
echo.
echo BUILD FAILED
exit /b 1
