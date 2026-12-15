@echo off
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0Start.ps1" -Preview
if errorlevel 1 pause
