#!/bin/bash
# Inquadrature di confronto: tools/godot/foto.sh NN_fase [qualita] [solo_gruppo]
cd "$(dirname "$0")/../.."; O="$(cygpath -m "$PWD")/_confronto/$1/"; mkdir -p "_confronto/$1"; Q=${2:-alta}; K=$3
G="${GODOT:-/c/Users/$USERNAME/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
. tools/godot/nascosto.sh
g(){ local n=$1; shift; [ -n "$K" ] && [ "$K" != "$n" ] && return; timeout 85 "$G" --path "$PROJ" --audio-driver Dummy res://dev/test.tscn -- "$O" win:1920,1080 q:$Q "$@" 2>&1 | grep -A1 -E "SCRIPT ERROR|SHADER ERROR|Parse Error" | head -4; }
g uk cls:fante go:somme_uk run:still w:3 run:view,20,60,1.7,3.0,-.04,65 w:1.6 shot:uk_1_larga run:view,6,L1,1.62,1.57,-.06,66 w:1 shot:uk_2_trincea run:view,-12,50,1.6,2.5,-.03,55 run:mates w:1 shot:uk_3_soldati &
g de cls:fante go:somme_de run:still w:3 run:view,10,40,1.7,3.3,-.04,65 w:1.6 shot:de_1_larga run:view,-14,L1,1.62,1.57,-.05,66 w:1 shot:de_2_trincea run:view,22,30,1.6,2.8,-.03,55 run:mates w:1 shot:de_3_soldati &
wait
g vd cls:fante go:verdun_de run:still w:3 run:view,8,45,1.7,3.2,-.04,65 w:1.6 shot:vd_1_larga run:view,-20,L1,1.62,1.57,-.05,66 w:1 shot:vd_2_trincea run:view,30,40,1.6,2.9,-.03,55 run:mates w:1 shot:vd_3_soldati &
g vf cls:fante go:verdun_fr run:still w:3 run:view,0,30,1.7,3.14,-.05,65 w:1.6 shot:vf_1_larga run:view,-20,L1,1.62,-1.4,-.08,66 w:1 shot:vf_2_trincea run:view,14,34,1.6,2.7,-.03,55 run:mates w:1 shot:vf_3_soldati run:view,0,30,1.2,3.14,-.25,60 run:water,0,2.4,1.5,2.4 w:.8 shot:vf_4_acqua &
wait
g bu cls:fante go:somme_uk run:still w:2 run:view,18,55,1.7,2.9,.02,65 w:.5 run:boomt,1.05,ex_uk,17 &
g bf cls:fante go:verdun_fr run:still w:2 run:view,4,34,1.7,3.0,.03,65 w:.5 run:boomt,1.55,ex_vf,20 &
wait
g gore cls:fante go:somme_uk run:shootgal,2x,1x,0x,7x,3x run:till,6 run:hud0 run:close,1,2,.5,.8,.8 w:.4 shot:go_1_torso run:close,0,4,.35,.5,.75 w:.3 shot:go_2_testa run:boomg run:till,5 run:hud0 w:.2 shot:go_3_granata &
g volti cls:fante go:somme_de run:parade,uk+deS+fr+deP,1.5,.55,-.03,62 run:face,-.47,1.55,1.0,-.02,0,45 w:1 shot:so_1_volto run:face,0,1.25,2.2,-.02,0,62 w:.5 shot:so_2_fila &
wait
g arma cls:fante go:somme_uk run:still pos:0,40,2.2,-.02 w:2.5 shot:ar_1_mano key:aim,1 run:till,1.2 shot:ar_2_mira key:aim,0 run:model,mk1,.75,10.5,2.6 w:.8 shot:ar_3_carro &
g ricovero cls:fante go:verdun_de run:still run:rm,brande,-,0,0,-1.9,0,-.1 w:2 shot:in_1_ricovero run:rm,infermeria,+,0,.2,-1.7,0,-.15 w:1 shot:in_2_infermeria &
wait
ls "_confronto/$1" | wc -l
