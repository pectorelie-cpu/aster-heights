@echo off
cd /d "%~dp0"
"%LOCALAPPDATA%\AsterDev\node.exe" tools\aster.cjs github
if errorlevel 1 pause
