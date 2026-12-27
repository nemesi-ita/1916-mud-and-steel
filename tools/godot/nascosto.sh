#!/bin/bash
# Prove che non disturbano: da includere (". tools/godot/nascosto.sh") stando nella radice del progetto.
# La finestra di prova nasce minuscola e senza fuoco, poi dev/test.gd la porta fuori da tutti gli schermi.
# (--position fuori schermo non basta: Godot la riporta sul monitor principale.)
# Si lavora su una copia in build/prove, cosi' override.cfg non tocca mai il gioco vero.
nascondi(){
	[ "$(cd "$1" && pwd)" = "$(cd godot && pwd)" ] && { echo "nascosto.sh: non scrivo override.cfg dentro godot/" >&2; exit 1; }
	printf '[display]\nwindow/size/no_focus=true\nwindow/size/window_width_override=1\nwindow/size/window_height_override=1\n' > "$1/override.cfg"
	# PROFILO=1: ogni secondo Godot scrive quanto dura ciascun passaggio sulla scheda grafica
	[ -n "$PROFILO" ] && printf '\n[debug]\nsettings/stdout/print_gpu_profile=true\n' >> "$1/override.cfg"
	grep -q 'window_set_position' "$1/dev/test.gd" || sed -i 's/^func _ready():\r\?$/&\n\tDisplayServer.window_set_position(Vector2i(-8000,0))/' "$1/dev/test.gd"
}
if [ -z "$PROJ" ]; then
	mkdir -p build/prove
	# /MIR copia solo cio' che e' cambiato; codici di uscita sotto 8 = riuscito
	MSYS_NO_PATHCONV=1 robocopy godot 'build\prove' /MIR /XF override.cfg /NFL /NDL /NJH /NJS /NP >/dev/null
	[ $? -lt 8 ] || { echo "nascosto.sh: copia del progetto non riuscita" >&2; exit 1; }
	PROJ=build/prove
fi
nascondi "$PROJ"
