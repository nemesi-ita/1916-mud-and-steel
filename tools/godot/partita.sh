#!/bin/bash
# Una partita simulata per fronte: tools/godot/partita.sh NN_fase [qualita]
cd "$(dirname "$0")/../.."; mkdir -p "_confronto/$1"; F="_confronto/$1/partite.txt"; : > "$F"
G="${GODOT:-/c/Users/$USERNAME/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
for f in somme_uk somme_de verdun_de verdun_fr; do (timeout 80 "$G" --path "${PROJ:-godot}" --position -3000,0 --audio-driver Dummy res://dev/test.tscn -- x/ win:320,180 q:${2:-bassa} cls:fante go:$f zero:1 speed:6 bot:45 > "_confronto/$1/p_$f.log" 2>&1; echo "$f errori $(grep -cE 'SCRIPT ERROR|SHADER ERROR' "_confronto/$1/p_$f.log") $(grep -h 'atk' "_confronto/$1/p_$f.log" | tail -1 | sed 's/.*|//') $(grep -h FINE "_confronto/$1/p_$f.log")" >> "$F"; rm -f "_confronto/$1/p_$f.log") & done; wait; cat "$F"
