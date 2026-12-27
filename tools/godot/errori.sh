#!/bin/bash
# Carica il gioco una volta e mostra solo gli errori di script: tools/godot/errori.sh [fronte] [comandi...]
cd "$(dirname "$0")/../.."; f=${1:-somme_uk}; shift
G="${GODOT:-/c/Users/$USERNAME/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
. tools/godot/nascosto.sh
timeout ${T:-60} "$G" --path "$PROJ" --audio-driver Dummy res://dev/test.tscn -- x/ win:320,180 q:${Q:-bassa} cls:${CLS:-fante} go:$f "$@" 2>&1 | grep -A4 -E "SCRIPT ERROR|SHADER ERROR|Parse Error|NOTA" | grep -v "^--\|Failed to compile\|GDScript::reload (res://.*:0)\|Failed to load\|modules/gdscript" | awk '!v[$0]++' | head -${N:-40}
