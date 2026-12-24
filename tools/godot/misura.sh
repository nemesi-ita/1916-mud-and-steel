#!/bin/bash
# Prestazioni a 1920x1080, vsync spento: tools/godot/misura.sh NN_fase "qualita..." "fronti..."
cd "$(dirname "$0")/../.."; mkdir -p "_confronto/$1"; F="_confronto/$1/misure.txt"
G="${GODOT:-/c/Users/$USERNAME/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
for q in ${2:-bassa media alta massima}; do for f in ${3:-somme_uk somme_de verdun_de verdun_fr}; do
# dalla copia: stesse condizioni del gioco vero in bassa e media
if [ -n "$PROJ" ]; then case $q in bassa|media) printf "[rendering]\n\nlights_and_shadows/contact_shadow/enabled=false\n" > "$PROJ/override.cfg";; *) rm -f "$PROJ/override.cfg";; esac; fi
timeout 60 "$G" --path "${PROJ:-godot}" --position -3000,0 --audio-driver Dummy res://dev/test.tscn -- x/ win:1920,1080 q:$q cls:fante go:$f run:still w:1.5 run:view,10,45,1.7,3.1,-.05,68 w:1.5 run:bench,ferma,200 run:view,10,L1,1.62,1.57,-.05,68 w:.5 run:bench,trincea,140 "x:m.set('frozen',false)" zero:.5 run:view,10,40,2.2,3.1,-.06,68 speed:3 run:till,15 speed:1 run:till,1 run:bench,battaglia,260 2>&1 | grep -E "MISURA|SCRIPT ERROR|SHADER ERROR" | sed "s/^/$q $f /" | tee -a "$F"
done; done
