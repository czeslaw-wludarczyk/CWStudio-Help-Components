@echo off
rem Builds and installs the CWSHelp components into RAD Studio (see Install.ps1). Pass -Uninstall to remove them.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install.ps1" %*
set RC=%ERRORLEVEL%
pause
exit /b %RC%
