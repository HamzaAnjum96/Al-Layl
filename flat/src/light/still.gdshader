shader_type canvas_item;
render_mode unshaded, blend_add;
// Shadows of things that stand still, cut once and kept.
global uniform float shade_px;

void vertex() {
	VERTEX += CUSTOM0.xy * (shade_px + CUSTOM0.z);
}

void fragment() {
	COLOR = vec4(COLOR.rgb * COLOR.a, 1.);
}
