shader_type canvas_item;
render_mode unshaded;

// A single pass over the room paint. The guest and front glazing are
// separate layers, so no change of lighting can alter the picking mask.
uniform vec4 state = vec4(1., 0., 0., 0.); // house light, sheet lightning, sweep, match
uniform vec2 bulb;
uniform vec2 phase; // local flicker, picture roll
varying vec2 xy;

void vertex() {
	xy = VERTEX;
}

void fragment() {
	vec3 day = COLOR.rgb;
	float value = dot(day, vec3(.32,.53,.15));
	vec2 q = (xy - bulb) * vec2(.024,.023);
	float warmth = max(0.,1. - dot(q,q));
	day *= 1. + phase.x*warmth;
	float gleam = state.y + .86*state.z;
	float window = smoothstep(.0,.76,value);
	vec3 night = vec3(.019,.026,.079) + vec3(.116,.154,.29)*value;
	night += vec3(.39,.53,.74)*window*gleam;
	// Let the enamel keep its green when the moving beam crosses the desk.
	// The shade casts a short shadow on a wall that would otherwise clip white.
	float enamel = smoothstep(.14,.32,day.g-day.r);
	float bank = 1. - step(.5,length(bulb - vec2(18.,58.)));
	vec2 shadow = (xy - bulb + vec2(0.,6.)) * vec2(.035,.05);
	float shade = bank*(1. - smoothstep(.28,1.2,dot(shadow,shadow)));
	day *= 1. - shade * (1. - enamel) * .47 * (1. - step(.91,value));
	vec3 splash = vec3(.14,.22,.31)*gleam*window*(1. - enamel);
	vec3 paint = mix(night, day + splash, state.x);
	// Pool reflected from the wall behind a hand holding the match.
	vec2 m = (xy - vec2(67.,39.)) * vec2(.017,.018);
	float halo = max(0.,1. - dot(m,m));
	paint += state.w * vec3(1.,.39,.073) * halo*halo * (.15+.62*window);
	if (phase.y >= 0.) {
		float bar = 1. - smoothstep(.0,4.,abs(xy.y - phase.y));
		paint += vec3(.048,.083,.12)*bar*warmth*window*state.x;
	}
	COLOR.rgb = paint;
}
