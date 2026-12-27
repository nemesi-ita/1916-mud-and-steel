#!/bin/bash
# Partite simulate con gli errori per esteso: tools/godot/partite.sh qualita classe secondi "fronti"
cd "$(dirname "$0")/../.."
G="${GODOT:-/c/Users/$USERNAME/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
. tools/godot/nascosto.sh
for f in ${4:-somme_uk somme_de verdun_de verdun_fr}; do (timeout $((${3:-45}+60)) "$G" --path "$PROJ" --audio-driver Dummy res://dev/test.tscn -- x/ win:320,180 q:${1:-bassa} cls:${2:-fante} go:$f zero:1 speed:${VEL:-6} bot:${3:-45} "x:'resi '+str(g.um.arresi)+' presi '+str(g.um.presi)+' uccisi dopo la resa '+str(g.um.fucilati)+' fuggiti '+str(g.um.fuggiti)+' portati '+str(g.um.fatti)+' colpi '+str(g.cm.batt[0].shells)+str(g.cm.batt[1].shells)" 2>&1 | grep -A3 -E "SCRIPT ERROR|^ERROR: [^B0-9P]|FINE|resi|atk" | grep -v "^--\|RID\|Paged\|static string\|unref" | awk '/atk/{l=$0;next}{print}END{print l}' | awk '!v[$0]++' | cut -c1-260 | head -24 | sed "s/^/$f /") & done; wait
