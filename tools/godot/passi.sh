#!/bin/bash
# Quanto pesa ogni gruppo di oggetti in ciascun passaggio della scheda grafica: tools/godot/passi.sh qualita fronte x,z,alt,dir,incl,campo [gruppi...]
cd "$(dirname "$0")/../.."
G="${GODOT:-/c/Users/$USERNAME/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
export PROFILO=1; . tools/godot/nascosto.sh
q=$1; f=$2; vi=$3; shift 3; s=$(IFS=,; echo "$*")
timeout ${T:-85} "$G" --path "$PROJ" --audio-driver Dummy res://dev/test.tscn -- x/ win:1920,1080 q:$q cls:fante go:$f run:still w:1 run:view,$vi w:1.5 "run:passi,x${s:+,$s}" 2>&1 | awk -v q="$q $f" '
/SCRIPT ERROR|SHADER ERROR/{print}
/^PASSO/{if(n)out();n=$2;p=$4;d=$6;b=0;t="";delete a;next}
/GPU PROFILE/{b++;if(b==2){t=$4;sub("ms.*","",t)};next}
b==2&&/^[ \t]*-/{x=$0;sub(/^[ \t]*-/,"",x);i=match(x,/: [0-9.]+ms/);v=substr(x,i+2)+0;x=substr(x,1,i-1);a[x]=v}
function out(){printf "%-13s tot %5.2f | prof %4.2f col %4.2f mov %4.2f lamp %4.2f sole %4.2f fsr %4.2f sss %4.2f ssr %4.2f trasp %4.2f tela %4.2f | tri %d dis %d\n",n,t,a["Render Depth Pre-Pass"],a["Render Opaque Pass"],a["Render Motion Pass"],a["Render OmniLight Shadows"],a["Render Directional/SpotLight Shadows"],a["FSR2"],a["Sub-Surface Scattering"],a["Process SSR"],a["Render 3D Transparent Pass"],a["Render CanvasItems"],p,d}
END{out()}'
