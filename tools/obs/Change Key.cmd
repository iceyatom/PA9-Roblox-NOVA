@echo off
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0Start.ps1" -ChangeKey
if errorlevel 1 pause
