shader_type canvas_item;
render_mode unshaded;
uniform vec3 pale = vec3(1.,.86,.67);
uniform vec3 deep = vec3(.12,.016,.128);
uniform float strength = .069;
varying vec2 pt;

void vertex() {
	pt = VERTEX;
}

// Grain is anchored in the illustration so a paused scope remains still.
float fiber(vec2 p) {
	vec3 seed = fract(floor(p).xyx * vec3(.1031,.1030,.0973));
	seed += dot(seed,seed.yzx+33.33);
	return fract((seed.x+seed.y)*seed.z);
}

void fragment() {
	// A second grain keeps the pigment fine in the scope. Both sets of
	// fibres move with the stage, including through recoil.
	float close = 1. - smoothstep(.25, .85, fwidth(pt.x));
	float speck = mix(fiber(pt*.83), fiber(pt*2.92), close*.84);
	float fleck = fiber(pt*.24);
	float value = speck-.5 + .31 * (fleck-.5);
	COLOR = vec4(mix(deep,pale,step(0.,value)),abs(value)*strength);
}
