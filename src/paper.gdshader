shader_type canvas_item;
render_mode unshaded;
uniform vec3 pale = vec3(1.,.86,.67);
uniform vec3 deep = vec3(.12,.016,.128);
uniform float strength = .069;
varying vec2 pt;

void vertex() {
	pt = VERTEX;
}

// Filter four neighbouring paper fibres in drawing coordinates. A partial
// pixel move pans their colour continuously instead of rerolling the grain.
float fiber(vec2 p) {
	vec2 cell = floor(p);
	vec2 u = fract(p);
	vec4 x = cell.x + vec4(0.,1.,0.,1.);
	vec4 y = cell.y + vec4(0.,0.,1.,1.);
	vec4 h = (.31+fract(x*.1031)) * (.31+fract(y*.11369));
	h = fract((h+23.31)*h);
	h = fract((h+37.17)*h);
	vec2 row = mix(h.xz,h.yw,u.x);
	return mix(row.x,row.y,u.y);
}

void fragment() {
	// Introduce the finer pigment only once there are pixels to resolve it.
	float pixel = fwidth(pt.x);
	float close = 1. - smoothstep(.27, .67, pixel);
	float speck = fiber(pt*.54);
	if (close > 0.) {
		speck = mix(speck, fiber(pt*1.87), close*.81);
	}
	float value = (speck-.5) * (1.-.37*smoothstep(1.,2.,pixel));
	COLOR = vec4(mix(deep,pale,step(0.,value)),abs(value)*strength);
}
