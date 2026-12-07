@echo off
rem Doppelklick-faehiger Installer fuer Windows.
rem Startet install.ps1 im gleichen Verzeichnis.
cd /d "%~dp0"
powershell -ExecutionPolicy Bypass -File "%~dp0install.ps1"
pause
