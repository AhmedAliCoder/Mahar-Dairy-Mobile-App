@echo off
setlocal
set "PROJECT_ROOT=%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%PROJECT_ROOT%scripts\offline-start.ps1"
if errorlevel 1 (
  echo.
  echo Mahar Dairy Farm could not start. Review the error above and the service terminals.
)
echo.
pause
endlocal
