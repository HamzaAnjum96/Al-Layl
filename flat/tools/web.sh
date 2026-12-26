#!/bin/bash
# Builds the web version into build/web.
#   ENGINE=path/to/engine.zip tools/web.sh [pieces]
# ENGINE is a smaller engine from tools/engine.sh; without it the official one
# is used. With a number, the engine is cut into that many pieces, for hosts
# that limit the size of a file.
set -eu
cd "$(dirname "$0")/.."
pieces=${1:-1}
if [ -n "${ENGINE:-}" ]; then
	data=$(mktemp -d)
	trap 'rm -rf "$data"' EXIT
	home="$data/godot/export_templates/$(godot --version | cut -d. -f1-4)"
	mkdir -p "$home"
	cp "$ENGINE" "$home/web_nothreads_release.zip"
	export XDG_DATA_HOME=$data
fi
rm -rf build/web && mkdir -p build/web
godot --headless --export-release Web build/web/game.html
cp web/index.html build/web/index.html
rm -f build/web/game.png
if [ "$pieces" -gt 1 ]; then
	size=$(stat -c %s build/web/game.wasm)
	split -b $(( (size + pieces - 1) / pieces )) -d -a 1 --additional-suffix=.bin build/web/game.wasm build/web/game.
	rm build/web/game.wasm
	sed -i "s/^const PIECES = 1;/const PIECES = $pieces;/" build/web/game.html
fi
ls -l build/web
