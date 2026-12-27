#!/bin/bash
# Confronto alternato con un'altra copia del progetto, per quando il computer e' in uso: BASE=copia tools/godot/alterna.sh qualita fronte [giri]
cd "$(dirname "$0")/../.."
G="${GODOT:-/c/Users/$USERNAME/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
. tools/godot/nascosto.sh
nascondi "${BASE:?indica la copia di partenza}"
for i in $(seq 1 ${3:-2}); do for p in "$BASE" "$PROJ"; do n=$([ "$p" = "$PROJ" ] && echo nuova || echo partenza)
timeout 260 "$G" --path "$p" --audio-driver Dummy res://dev/test.tscn -- x/ win:1920,1080 q:$1 cls:fante go:$2 run:still w:1 run:view,10,45,1.7,3.1,-.05,68 w:1 run:bench,ferma,150 run:view,10,L1,1.62,1.57,-.05,68 w:.5 run:bench,trincea,120 2>&1 | grep MISURA | sed "s/^/$1 $2 $n /;s/fisica.*//"; done; done
