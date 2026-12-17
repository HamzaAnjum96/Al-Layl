shader_type canvas_item;
render_mode unshaded;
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
	float speck = fiber(pt*.77);
	float fleck = fiber(pt*.24);
	float value = speck-.5 + .31 * (fleck-.5);
	COLOR = vec4(mix(vec3(.12,.016,.128),vec3(1.,.86,.67),step(0.,value)),abs(value)*.069);
}
