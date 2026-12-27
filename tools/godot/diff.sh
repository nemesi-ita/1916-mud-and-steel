#!/bin/bash
# Quanto differiscono le foto di abfoto dal riferimento: tools/godot/diff.sh cartella  (ssim 1 = uguale)
cd "$(dirname "$0")/../../_confronto/$1" || exit 1
for r in *_rif.jpg; do p=${r%_rif.jpg}; for f in ${p}_*.jpg; do [ "$f" = "$r" ] && continue
s=$(ffmpeg -i "$r" -i "$f" -lavfi ssim -f null - 2>&1 | grep -o "All:[0-9.]*"); d=$(ffmpeg -i "$r" -i "$f" -lavfi psnr -f null - 2>&1 | grep -o "average:[0-9.a-z]*"); echo "$f ssim ${s#All:} psnr ${d#average:}"; done; done
