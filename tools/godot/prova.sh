#!/bin/bash
# Un comando del banco di prova su piu' fronti insieme: tools/godot/prova.sh qualita "fronti" filtro comandi...
# PROJ indica un'altra copia del progetto (per confrontare con la versione di partenza)
cd "$(dirname "$0")/../.."; q=$1; F=$2; R=$3; shift 3
G="${GODOT:-/c/Users/$USERNAME/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
. tools/godot/nascosto.sh
for f in $F; do (timeout 240 "$G" --path "$PROJ" --audio-driver ${AUDIO:-Dummy} res://dev/test.tscn -- x/ win:${WIN:-1280,720} q:$q cls:fante go:$f "$@" 2>&1 | grep -E "$R|SCRIPT ERROR|SHADER ERROR" | sed "s/^/$q $f /") & done; wait
