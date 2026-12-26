shader_type canvas_item;
render_mode unshaded, blend_add;
// A figure's shadow in the mask. Each copy of its outline is thrown away from
// one light, either flat along the ground or back onto a wall.
global uniform float shade_px;

uniform vec2 pts[288];
uniform vec4 lamp[1];      // xy on the stage, depth, reach. No reach is the moon.
uniform vec4 onto[1];      // ground: line, foreshortening, 0. wall: depth, 0, 1. w switches it on
uniform vec3 ink[1];

varying vec3 dye;

vec2 cast(vec2 p, int i) {
	vec4 l = lamp[i];
	vec4 g = onto[i];
	if (g.z > .5) {
		// Onto a wall behind.
		float t = (l.z - g.x) / l.z;
		return l.xy + (p - l.xy) * t;
	}
	float h = max(0., g.x - p.y);
	if (l.w <= 0.) {
		// The moon: every point slides the same way for its height.
		return vec2(p.x + l.x * h, g.x + l.y * h);
	}
	float top = g.x - l.y;
	float t = top / max(top - h, top * .16);
	return vec2(l.x + (p.x - l.x) * t, g.x + (l.z - l.z * t) * g.y);
}

void vertex() {
	int i = int(CUSTOM1.x + .5);
	vec2 p = cast(pts[int(CUSTOM0.x + .5)], i);
	if (CUSTOM0.w != 0.) {
		vec2 d = cast(pts[int(CUSTOM0.z + .5)], i) - cast(pts[int(CUSTOM0.y + .5)], i);
		p += vec2(d.y, -d.x) / max(length(d), .001) * CUSTOM0.w * shade_px;
	}
	VERTEX = p * onto[i].w;
	dye = ink[i];
}

void fragment() {
	COLOR = vec4(dye * COLOR.a, 1.);
}
