@echo off
rem Avvia la versione Godot di 1916
set "G=%USERPROFILE%\Downloads\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if not exist "%G%" (
  echo Non trovo Godot in: %G%
  echo Apri questo file con il Blocco note e correggi il percorso nella riga "set G=".
  pause
  exit /b 1
)
start "" "%G%" --path "%~dp0godot"
