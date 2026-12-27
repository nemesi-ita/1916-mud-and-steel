#!/bin/bash
# Una serie di foto su un solo fronte, con gli errori: tools/godot/foto1.sh cartella qualita fronte comandi...
cd "$(dirname "$0")/../.."; O="$(cygpath -m "$PWD")/_confronto/$1/"; mkdir -p "_confronto/$1"; q=$2; f=$3; shift 3
G="${GODOT:-/c/Users/$USERNAME/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
. tools/godot/nascosto.sh
timeout ${T:-75} "$G" --path "$PROJ" --audio-driver Dummy res://dev/test.tscn -- "$O" win:${WIN:-1920,1080} q:$q cls:${CLS:-fante} go:$f "$@" 2>&1 | grep -E -A4 "SCRIPT ERROR|SHADER ERROR|ERROR: R|NOTA|Parse|CRASH" | grep -v "^--\|leaked" | awk '!v[$0]++' | head -${N:-26}
