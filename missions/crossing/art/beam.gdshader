shader_type canvas_item;
render_mode unshaded;

// Measure the light from the hinge. The mist, in contrast, stays in world
// space so a sweep can illuminate the same drifting bank from either side.
uniform vec2 focus;
uniform vec2 origin;
uniform vec2 wind;
uniform sampler2D grit : repeat_enable, filter_linear;
uniform float radius;
uniform float alert;
uniform float pulse;
uniform float slump;
uniform float search;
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

	// Two wind speeds shear thin bands of spray across the cut of the
	// shutter. Bend the shorter wisps with the first, slower bank.
	vec2 air = point + origin;
	air.y += .112*air.x;
	vec3 mist = texture(grit, (air-wind)*vec2(.00014,.00037)).rgb;
	vec2 veil = air - wind*vec2(1.63,.42) + (mist.rg-.5)*vec2(39.,25.);
	vec3 spray = texture(grit, veil*vec2(.00039,.00118)).rgb;
	float dust = smoothstep(.24,.82,.51*mist.b+.33*spray.r+.16*spray.b);
	float low = smoothstep(.62,.98,t)*(1.-slump);
	float smoke = smoothstep(.38,.72,.43*mist.g+.57*spray.g)*low;
	float shaft = (.14 + .21*core + .28*(1.-t)) * fringe;
	// Two bevels on the polished shutter cut the rays at different angles.
	float glass = 1. - smoothstep(.013, .033 + aa, abs(x - .937));
	float blade = 1. - smoothstep(.095 - aa, .102 + aa, abs(x + .63 + .146*t));
	float glint = 1. - smoothstep(.012, .028 + aa, abs(x + .80 + .13*t));
	float strip = 1. - smoothstep(.14 - aa, .15 + aa, abs(x - .21 - .13*t));
	float direct = .33*glass + .31*blade*(1.-.68*t) + .21*glint + .14*strip*(1.-t);
	float haze = (1.-smoothstep(.42,1.46,edge))*(.045+.095*dust+.138*smoke);
	float scattering = mix(.81,1.21,dust);
	vec3 straw = mix(vec3(1., .61, .17), vec3(1., .18, .055), alert);
	vec3 white = mix(vec3(1., 1., .84), vec3(1., .62, .23), alert);
	vec3 light = mix(straw, white, min(.08 + .56*core + 1.7*direct + .33*(1.-t), 1.));
	float density = ((shaft + direct)*scattering + haze) * (.77 + .23*pulse);
	// An extra centre stop opens when the operator settles on a noise.
	// The same moving spray remains visible through the brighter centre.
	float central = search * (1. - smoothstep(.035,.48,edge)) * core;
	density += central * (.18 + .16*low) * scattering;
	light = mix(light,white,central*.62);
	// The shaft dissolves into its elliptical pool rather than ending on
	// a straight cut across the masonry. A dropped lamp never hits stone.
	float end = focus.y + (1.-slump)*(9.*core-2.);
	float falloff = 1.-smoothstep(end-5.,end+1.,point.y);
	COLOR = vec4(light, min(density,.97)*falloff*(1. - slump*smoothstep(.08,1.,t)));
}
