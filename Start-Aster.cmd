@echo off
cd /d "%~dp0"
node tools\aster.cjs serve
if errorlevel 1 pause
