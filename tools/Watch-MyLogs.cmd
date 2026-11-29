@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\Import-MyCombatLogs.ps1" -Watch
set "watchExitCode=%ERRORLEVEL%"
if not "%watchExitCode%"=="0" pause
exit /b %watchExitCode%
