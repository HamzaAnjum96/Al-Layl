shader_type canvas_item;
render_mode unshaded;
// A cut-paper figure. Its corners look up their places in one shared list,
// and each facet is lit or not by the way it faces. The moon keeps its side
// of a figure while a lamp takes the other.
#include "res://src/paint/light.gdshaderinc"

uniform vec2 pts[256];
uniform vec4 moon_key = vec4(-.72, .30, .0, 1.);   // across, to the viewer, threshold, strength
uniform vec4 lamp_key = vec4(-.7, .3, 0., 0.);     // across, to the viewer, threshold, warmth

varying vec3 ink;

void vertex() {
	vec2 p = pts[int(CUSTOM0.x + .5)];
	vec2 a = p - pts[int(CUSTOM0.y + .5)];
	vec2 b = pts[int(CUSTOM0.z + .5)] - p;
	vec2 m = vec2(0.);
	if (CUSTOM0.w != 0.) {
		m = a / max(length(a), .001) + b / max(length(b), .001);
	}
	m = vec2(m.y, -m.x);
	m /= max(.45, dot(m, m) * .5);
	// The rim is on whichever side the light doesn't reach.
	float from = mix(moon_key.x, lamp_key.x, lamp_key.w);
	float inset = max(0., -CUSTOM1.w * clamp(from * 3., -1., 1.));
	VERTEX = p + m * (CUSTOM0.w * px - inset);
	float by_moon = smoothstep(-.09, .09, dot(CUSTOM1.yz, moon_key.xy) - moon_key.z);
	float by_lamp = smoothstep(-.09, .09, dot(CUSTOM1.yz, lamp_key.xy) - lamp_key.z);
	ink = mix(unpack_paint(UV.y), unpack_paint(CUSTOM1.x), lamp_key.w * .85);
	ink = mix(ink, COLOR.rgb, by_moon * moon_key.w);
	ink = mix(ink, unpack_paint(UV.x), by_lamp * lamp_key.w);
}

void fragment() {
	COLOR = vec4(ink, COLOR.a);
}
