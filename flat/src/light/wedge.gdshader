shader_type canvas_item;
render_mode unshaded, blend_add;
// The one flat shape a person's shadow makes along the ground, for up to two
// lights. The corners are worked out afresh every frame.
global uniform float shade_px;

uniform vec2 pts[40];
uniform vec3 ink[2];

varying vec3 dye;

void vertex() {
	vec2 p = pts[int(CUSTOM0.x + .5)];
	vec2 d = pts[int(CUSTOM0.z + .5)] - pts[int(CUSTOM0.y + .5)];
	VERTEX = p + vec2(d.y, -d.x) / max(length(d), .001) * CUSTOM0.w * shade_px;
	dye = ink[int(CUSTOM1.x + .5)];
}

void fragment() {
	COLOR = vec4(dye * COLOR.a, 1.);
}
