#!/bin/bash
# Una serie di comandi con foto per fronte, in parallelo: tools/godot/scatta.sh cartella qualita "fronti" comandi... (%f diventa la sigla del fronte)
cd "$(dirname "$0")/../.."; O="$(cygpath -m "$PWD")/_confronto/$1/"; mkdir -p "_confronto/$1"; q=$2; F=$3; shift 3
G="${GODOT:-/c/Users/$USERNAME/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
. tools/godot/nascosto.sh
for f in $F; do c=${f/somme_/s}; c=${c/verdun_/v}; a=(); for e in "$@"; do a+=("${e//%f/$c}"); done
(timeout ${T:-80} "$G" --path "$PROJ" --audio-driver Dummy res://dev/test.tscn -- "$O" win:1920,1080 q:$q cls:${CLS:-fante} go:$f "${a[@]}" 2>&1 | grep -A3 -E "SCRIPT ERROR|SHADER ERROR|Parse Error|COMANDO|NOTA|PERISCOPIO|COMPITO|^PEZZO|^CANDEL|^SOLE" | sed "s/^/$c /" | head -${MAXL:-14}) & done; wait
