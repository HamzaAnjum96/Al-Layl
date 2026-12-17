shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene: hint_screen_texture, repeat_disable, filter_linear;
#include "res://src/optics.gdshaderinc"
