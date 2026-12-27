#!/bin/bash
# Foto rapide dei quattro fronti in parallelo e foglio unico: tools/godot/rapide.sh cartella [qualita] [gruppi: vedute interni]
cd "$(dirname "$0")/../.."; O="$(cygpath -m "$PWD")/_confronto/$1/"; mkdir -p "_confronto/$1"; Q=${2:-massima}; K=${3:-vedute}
G="${GODOT:-/c/Users/$USERNAME/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
. tools/godot/nascosto.sh
g(){ timeout 240 "$G" --path "$PROJ" --audio-driver Dummy res://dev/test.tscn -- "$O" win:1920,1080 q:$Q "$@" 2>&1 | grep -A2 -E "SCRIPT ERROR|SHADER ERROR|Parse Error|error\(" | head -12; }
if [ $K = vedute ]; then
g cls:fante go:somme_uk run:still w:2.5 run:view,20,60,1.7,3.0,-.04,65 w:1.6 shot:uk_1_larga run:view,6,L1,1.62,1.57,-.06,66 w:1 shot:uk_2_trincea run:view,-12,50,1.6,2.5,-.03,55 run:mates w:1 shot:uk_3_soldati run:view,0,20,1.9,1.2,.02,60 w:1 shot:uk_4_fianco &
g cls:fante go:somme_de run:still w:2.5 run:view,10,40,1.7,3.3,-.04,65 w:1.6 shot:de_1_larga run:view,-14,L1,1.62,1.57,-.05,66 w:1 shot:de_2_trincea run:view,22,30,1.6,2.8,-.03,55 run:mates w:1 shot:de_3_soldati run:view,0,20,1.9,1.2,.02,60 w:1 shot:de_4_fianco &
g cls:fante go:verdun_de run:still w:2.5 run:view,8,45,1.7,3.2,-.04,65 w:1.6 shot:vd_1_larga run:view,-20,L1,1.62,1.57,-.05,66 w:1 shot:vd_2_trincea run:view,30,40,1.6,2.9,-.03,55 run:mates w:1 shot:vd_3_soldati run:view,0,20,1.9,1.2,.02,60 w:1 shot:vd_4_fianco &
g cls:fante go:verdun_fr run:still w:2.5 run:view,0,30,1.7,3.14,-.05,65 w:1.6 shot:vf_1_larga run:view,-20,L1,1.62,-1.4,-.08,66 w:1 shot:vf_2_trincea run:view,14,34,1.6,2.7,-.03,55 run:mates w:1 shot:vf_3_soldati run:view,0,20,1.9,1.2,.02,60 w:1 shot:vf_4_fianco &
wait; F="uk_1_larga de_1_larga vd_1_larga vf_1_larga uk_2_trincea de_2_trincea vd_2_trincea vf_2_trincea uk_3_soldati de_3_soldati vd_3_soldati vf_3_soldati uk_4_fianco de_4_fianco vd_4_fianco vf_4_fianco"
else
g cls:fante go:verdun_de run:still run:rm,brande,-,0,0,-1.9,0,-.1 w:2 shot:in_1_ricovero run:rm,infermeria,+,0,.2,-1.7,0,-.15 w:1 shot:in_2_infermeria run:rm,cucina,-,0,0,-1.5,0,-.12 w:1 shot:in_3_cucina &
g cls:fante go:somme_uk run:still w:2 run:view,18,55,1.7,2.9,.02,65 w:.5 run:boomt,1.05,ex_uk,17 run:view,0,30,.75,2.9,-.12,45 w:1 shot:uk_5_papaveri &
g cls:fante go:verdun_fr run:still w:2 run:view,4,34,1.7,3.0,.03,65 w:.5 run:boomt,1.55,ex_vf,20 &
g cls:fante go:somme_de run:still w:2 run:rm,brande,-,0,0,-1.9,0,-.1 w:1 shot:in_4_somme pos:0,40,3.2,-.02 w:1.5 shot:de_5_arma &
wait; F="in_1_ricovero in_2_infermeria in_3_cucina in_4_somme ex_uk_007 ex_uk_030 ex_uk_090 ex_uk_240 ex_vf_007 ex_vf_030 ex_vf_090 ex_vf_240 uk_5_papaveri de_5_arma"
fi
# foglio a quattro colonne, un file ogni otto foto
cd "_confronto/$1"; set -- $F; n=0; while [ $# -gt 0 ]; do n=$((n+1)); L=("${@:1:4}"); shift $(($#>4?4:$#)); a=(); for q in "${L[@]}"; do a+=(-i $q.jpg); done
[ ${#L[@]} = 4 ] && l="0_0|w0_0|0_h0|w0_h0" || l="0_0|w0_0"; ffmpeg -v error -y "${a[@]}" -filter_complex "xstack=inputs=${#L[@]}:layout=$l,scale=iw/2:-1" -frames:v 1 -q:v 3 foglio_${K}_$n.jpg & done; wait
