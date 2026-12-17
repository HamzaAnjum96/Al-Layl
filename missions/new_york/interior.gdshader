shader_type canvas_item;
render_mode unshaded;

// One material over the cached paint. Guests and glass are independent.
uniform vec4 state = vec4(1., 0., 0., 0.); // mains, lightning, sweep, match
uniform vec2 bulb;
uniform vec2 flame;
uniform vec2 phase; // local flicker, picture roll
varying vec2 xy;

void vertex() {
	xy = VERTEX;
}

void fragment() {
	vec3 lit = COLOR.rgb;
	float value = dot(lit, vec3(.32,.53,.15));
	vec2 q = (xy - bulb) * vec2(.024,.023);
	float warmth = max(0.,1. - dot(q,q));
	lit *= 1. + phase.x*warmth;
	float gleam = min(1.25,state.y + .86*state.z);
	float bounce = smoothstep(.0,.76,value);

	// Preserve the green shade under direct, reflected and emergency light.
	// The opaque glass also casts a short, deep shadow on the plaster.
	float bank = 1. - step(.5,abs(bulb.x-18.)+abs(bulb.y-58.));
	float enamel = bank * smoothstep(.11,.34,lit.g-max(lit.r,lit.b));
	vec2 shadow = (xy - bulb + vec2(0.,6.)) * vec2(.034,.05);
	float shade = bank * (1. - smoothstep(.22,1.23,dot(shadow,shadow)));
	lit *= 1. - shade * (1. - enamel) * .43 * (1. - step(.91,value));

	vec3 dark = vec3(.013,.019,.058) + vec3(.12,.161,.30)*value;
	vec3 sheen = mix(vec3(.38,.55,.82), vec3(.10,.18,.28), state.x);
	vec3 paint = mix(dark,lit,state.x) + gleam * bounce * sheen * (1.-enamel);
	paint += enamel * vec3(.0,.75,.36) * gleam * (1.-state.x) * value;

	// Light reflected on the wall behind the hand.
	vec2 m = (xy - flame) * vec2(.017,.018);
	float halo = max(0.,1. - dot(m,m));
	paint += state.w * vec3(1.,.39,.073) * halo*halo * (.15+.72*bounce);
	if (phase.y >= 0.) {
		float bar = 1. - smoothstep(.0,4.,abs(xy.y - phase.y));
		paint += vec3(.048,.083,.12)*bar*warmth*bounce*state.x;
	}

	// The fine surface grain stays fixed to the paint and vanishes at distance.
	float close_up = 1. - smoothstep(.14,.38,fwidth(xy.x));
	if (close_up > .0) {
		float noise = fract(52.982 * fract(dot(floor(xy*4.),vec2(.06711,.00584))));
		paint += (noise-.5) * (.014+.026*bounce) * close_up;
	}
	COLOR.rgb = paint;
}
