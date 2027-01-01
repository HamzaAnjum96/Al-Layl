shader_type canvas_item;
render_mode unshaded;
// A cut-paper figure. Its corners look up their places in one shared list.
// Every piece knows its paint by moonlight, by lamplight, and in the shade.
#include "res://src/paint/light.gdshaderinc"

uniform vec2 pts[335];
uniform float moon = 1.;       // how much of the moon reaches them
uniform float warmth = 0.;     // how much of a lamp does

varying vec3 ink;
varying float open;
varying vec3 gap;              // how far inside each edge of a sliver, in pixels

// The way out across an edge.
vec2 out_of(vec2 edge, float way) {
	return vec2(edge.y, -edge.x) / max(length(edge), .001) * way;
}

void vertex() {
	vec2 p = pts[int(CUSTOM0.x + .5)];
	vec2 a = p - pts[int(CUSTOM0.y + .5)];
	vec2 b = pts[int(CUSTOM0.z + .5)] - p;
	ink = mix(mix(unpack_paint(UV.y), COLOR.rgb, moon), unpack_paint(UV.x), warmth);
	open = 1.;
	gap = vec3(9.);
	vec2 m = vec2(0.);
	if (CUSTOM0.w != 0.) {
		m = a / max(length(a), .001) + b / max(length(b), .001);
	}
	m = vec2(m.y, -m.x);
	float sharp = length(m);
	m *= min(2.6, 2. / max(sharp, .001)) / max(sharp, .001);
	float turn = 1.;
	if (CUSTOM1.w > 1.5) {
		// A sliver, drawn a pixel wide of its three edges.
		float way = a.x * b.y < a.y * b.x ? -1. : 1.;
		vec2 before = out_of(a, way);
		vec2 after = out_of(b, way);
		vec2 over = out_of(-a - b, way);
		vec2 to = CUSTOM0.w < 0. ? before : after;
		// From here to the edge before, the one after, and the one across.
		float near = -dot(to, before);
		float next = -dot(to, after);
		float far = dot(b, over) / px - dot(to, over);
		gap = CUSTOM1.y < .5 ? vec3(next, far, near) : CUSTOM1.y < 1.5 ? vec3(near, next, far) : vec3(far, near, next);
		m = to * CUSTOM0.w;
	} else if (CUSTOM1.w < -.5) {
		// A shape that can be turned over keeps its soft edge outside.
		vec2 o = pts[int(CUSTOM1.y + .5)];
		vec2 along = pts[int(CUSTOM1.z + .5)] - o;
		vec2 up = pts[int(CUSTOM1.y - CUSTOM1.w + .5)] - o;
		turn = along.x * up.y < along.y * up.x ? -1. : 1.;
	} else if (CUSTOM1.z > .5) {
		float wide = distance(pts[int(CUSTOM1.y + .5)], pts[int(CUSTOM1.z + .5)]) / px;
		open = clamp(wide - .3, 0., 1.);
	}
	VERTEX = p + m * CUSTOM0.w * turn * px;
}

void fragment() {
	// Between two edges closer than a pixel, this leaves just the width.
	vec3 within = clamp(gap + .5, 0., 1.);
	COLOR = vec4(ink, COLOR.a * open * max(0., within.x + within.y + within.z - 2.));
}
