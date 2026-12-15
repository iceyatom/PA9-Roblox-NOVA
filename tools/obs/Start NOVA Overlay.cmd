@echo off
setlocal
title NOVA - OBS Stream Codes
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0Start.ps1"
if errorlevel 1 pause
