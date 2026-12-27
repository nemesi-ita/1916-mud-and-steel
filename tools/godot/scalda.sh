#!/bin/bash
# Compila gli shader una volta sola, un fronte per volta, cosi' il gioco parte subito: tools/godot/scalda.sh "qualita..." "fronti..."
# Non interrompere: Godot salva la cache soltanto quando si chiude da solo
cd "$(dirname "$0")/../.."
G="${GODOT:-/c/Users/$USERNAME/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
. tools/godot/nascosto.sh
for q in ${1:-massima}; do for f in ${2:-somme_uk somme_de verdun_de verdun_fr}; do s=$(date +%s)
timeout 600 "$G" --path "$PROJ" --audio-driver Dummy res://dev/test.tscn -- x/ win:1920,1080 q:$q cls:fante go:$f run:still w:2 run:view,0,30,1.7,3.14,-.05,65 w:1 2>&1 | grep -A2 -E "SCRIPT ERROR|SHADER ERROR|Parse Error"; echo "$q $f pronto in $(( $(date +%s)-s )) s"; done; done
