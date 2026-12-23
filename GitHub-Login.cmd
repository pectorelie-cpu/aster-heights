@echo off
"%LOCALAPPDATA%\AsterDev\gh\bin\gh.exe" auth login --hostname github.com --git-protocol https --web
if errorlevel 1 pause
