@echo off
cd /d "%~dp0"
node tools\aster.cjs github
if errorlevel 1 pause
