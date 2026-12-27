#!/bin/bash
# Unisce le foto di una cartella a gruppi di quattro (salta quelle che mancano): tools/godot/fogli.sh cartella prefisso nomi...
cd "$(dirname "$0")/../../_confronto/$1"; o=$2; shift 2; L=(); for q in "$@"; do [ -f $q.jpg ] && L+=("$q") || echo "manca $q"; done
n=0; while [ $n -lt ${#L[@]} ]; do G=("${L[@]:$n:4}"); a=(); for q in "${G[@]}"; do a+=(-i $q.jpg); done
case ${#G[@]} in 4) l="0_0|w0_0|0_h0|w0_h0";; 3) l="0_0|w0_0|0_h0";; 2) l="0_0|w0_0";; esac
if [ ${#G[@]} = 1 ]; then cp ${G[0]}.jpg ${o}_$((n/4+1)).jpg; else ffmpeg -v error -y "${a[@]}" -filter_complex "xstack=inputs=${#G[@]}:layout=$l:fill=black,scale=iw/2:-1" -frames:v 1 -q:v 3 ${o}_$((n/4+1)).jpg; fi; n=$((n+4)); done
