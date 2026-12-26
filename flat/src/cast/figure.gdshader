shader_type canvas_item;
render_mode unshaded;
// A cut-paper figure. Its corners look up their places in one shared list.
// Every piece knows its paint by moonlight, by lamplight, and in the shade.
#include "res://src/paint/light.gdshaderinc"

uniform vec2 pts[288];
uniform float moon = 1.;       // how much of the moon reaches them
uniform float warmth = 0.;     // how much of a lamp does

varying vec3 ink;
varying float open;

void vertex() {
	vec2 p = pts[int(CUSTOM0.x + .5)];
	vec2 a = p - pts[int(CUSTOM0.y + .5)];
	vec2 b = pts[int(CUSTOM0.z + .5)] - p;
	vec2 m = vec2(0.);
	if (CUSTOM0.w != 0.) {
		m = a / max(length(a), .001) + b / max(length(b), .001);
	}
	m = vec2(m.y, -m.x);
	float sharp = length(m);
	m *= min(2.6, 2. / max(sharp, .001)) / max(sharp, .001);
	VERTEX = p + m * CUSTOM0.w * px;
	open = CUSTOM1.z > .5 ? clamp(distance(pts[int(CUSTOM1.y + .5)], pts[int(CUSTOM1.z + .5)]) / px - .2, 0., 1.) : 1.;
	ink = mix(mix(unpack_paint(UV.y), COLOR.rgb, moon), unpack_paint(UV.x), warmth);
}

void fragment() {
	COLOR = vec4(ink, COLOR.a * open);
}
