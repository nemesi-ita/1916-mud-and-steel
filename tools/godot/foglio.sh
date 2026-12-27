#!/bin/bash
# Quattro foto in un foglio: tools/godot/foglio.sh cartella uscita a b c d
cd "$(dirname "$0")/../../_confronto/$1"; o=$2; shift 2; ffmpeg -v error -y -i $1.jpg -i $2.jpg -i $3.jpg -i $4.jpg -filter_complex "xstack=inputs=4:layout=0_0|w0_0|0_h0|w0_h0,scale=iw/2:-1" -frames:v 1 -q:v 3 $o.jpg
