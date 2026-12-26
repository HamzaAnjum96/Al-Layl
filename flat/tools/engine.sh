#!/bin/bash
# Builds a web engine with only what this game uses: 21 MB instead of 38.
#   tools/engine.sh path/to/godot/source
# The source must be the same version as the editor, with emsdk 4.0.20 active
# and scons on the path. It takes a few minutes. The engine is the .zip that's
# named at the end: ENGINE=that.zip tools/web.sh
set -eu
cd "$1"
scons -j"$(nproc)" platform=web target=template_release threads=no scu_build=yes lto=none debug_symbols=no \
	deprecated=no brotli=no minizip=no disable_3d=yes disable_advanced_gui=yes disable_physics_2d=yes \
	disable_navigation_2d=yes disable_xr=yes modules_enabled_by_default=no module_gdscript_enabled=yes \
	module_freetype_enabled=yes module_text_server_adv_enabled=yes module_ogg_enabled=yes \
	module_vorbis_enabled=yes module_interactive_music_enabled=yes module_webp_enabled=yes
ls -l "$PWD"/bin/*.zip
