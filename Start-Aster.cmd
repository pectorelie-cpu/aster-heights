@echo off
cd /d "%~dp0"
"%LOCALAPPDATA%\AsterDev\node.exe" tools\aster.cjs serve
if errorlevel 1 pause
