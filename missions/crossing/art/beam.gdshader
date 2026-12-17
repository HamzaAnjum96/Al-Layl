shader_type canvas_item;
render_mode unshaded;

// Coordinates measured along the inclined beam from hinge to paving.
// The four limits of the mask match the same radii used by reach().
uniform vec2 focus;
uniform float radius;
uniform float alert;
uniform float pulse;
uniform float slump;
varying vec2 point;
void vertex() {
	point = VERTEX;
}

void fragment() {
	float t = clamp(point.y / focus.y, 0., 1.);
	float w = mix(16., radius, t);
	float x = (point.x - focus.x*t) / w;
	float edge = abs(x);
	float aa = max(fwidth(x), .002);
	float fringe = 1. - smoothstep(.92 - aa, 1.02 + aa, edge);
	float core = max(1. - x*x, 0.);
	float shaft = (.21 + .23*core + .27*(1.-t)) * fringe;
	// Two bevels on the polished shutter cut the rays at different angles.
	float glass = 1. - smoothstep(.013, .033 + aa, abs(x - .937));
	float blade = 1. - smoothstep(.095 - aa, .102 + aa, abs(x + .63 + .146*t));
	float glint = 1. - smoothstep(.012, .028 + aa, abs(x + .80 + .13*t));
	float strip = 1. - smoothstep(.14 - aa, .15 + aa, abs(x - .21 - .13*t));
	float direct = .33*glass + .31*blade*(1.-.68*t) + .21*glint + .14*strip*(1.-t);
	float haze = .11 * max(1.-edge*.79, 0.);
	vec3 straw = mix(vec3(1., .78, .29), vec3(1., .22, .12), alert);
	vec3 white = mix(vec3(1., 1., .83), vec3(1., .58, .17), alert);
	vec3 light = mix(straw, white, min(.14 + .36*core + 1.6*direct + .34*(1.-t), 1.));
	float density = (shaft + direct + haze) * (.77 + .23*pulse);
	COLOR = vec4(light, min(density,.97)*(1. - slump*smoothstep(.08,1.,t)));
}
