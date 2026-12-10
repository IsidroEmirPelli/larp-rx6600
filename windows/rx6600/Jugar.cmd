@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0bin\launch-prueba.ps1" -SeriesS
if errorlevel 1 pause
