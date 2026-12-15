@echo off
setlocal
title NOVA - TikTok LIVE Studio Link
node "%~dp0tiktok.cjs"
if errorlevel 1 pause
