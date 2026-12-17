shader_type canvas_item;
render_mode unshaded;
#include "res://missions/new_york/reveal.gdshaderinc"

// One material over the cached paint. Guests and glass are independent.
uniform vec4 state = vec4(1., 0., 0., 0.); // mains, lightning, sweep, match
uniform vec2 bulb;
uniform vec2 flame;
uniform vec2 phase; // local flicker, picture roll
uniform vec4 view; // lens drift (xy), guest head in aperture space (zw)
varying vec2 xy;
varying float cast_pass;

void vertex() {
	cast_pass=step(2.5,UV.x);
	if (UV.x>1.5 && UV.x<2.5) {
		// Slight overscan behind the jambs keeps the painted edge hidden.
		VERTEX=(VERTEX-vec2(54.,44.))*1.052+vec2(54.,44.)+view.xy*vec2(2.3,1.8);
	}
	pane = local_point(MODEL_MATRIX * vec4(VERTEX,0.,1.));
	xy = pane;
}

void fragment() {
	if(covered(pane)) discard;
	if (cast_pass>.5) {
		// The practical light casts up and away from the guest. The softer,
		// broader shadow is visible only on the far wall, behind the desk.
		vec2 cast = view.zw + clamp((view.zw-bulb)*vec2(.55,.34),vec2(-23.,-18.),vec2(23.,12.));
		vec2 a = xy-cast;
		float head = 1.-smoothstep(.58,1.44,length(a/vec2(11.,13.)));
		float shoulder=1.-smoothstep(.56,1.46,length(vec2(a.x,max(21.-a.y,0.))/vec2(22.,13.)));
		float density=max(head,shoulder)*.39*state.x;
		density *= 1.-smoothstep(85.,96.,view.w);
		COLOR=vec4(.035,.013,.064,density);
	} else {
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
	// Haze settles towards the jambs, leaving one clear pool around the source.
	float edge = smoothstep(.28,.57,abs(xy.x/108.-.5));
	float shade_top = 1.-smoothstep(0.,33.,xy.y);
	paint *= 1.-.23*edge-.21*shade_top;
	paint += state.x * (1.-enamel) * (1.-edge) * vec3(.11,.044,.012)*warmth;
	COLOR.rgb = paint;
	}
}
