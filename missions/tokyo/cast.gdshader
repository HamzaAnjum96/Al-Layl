shader_type canvas_item;
render_mode unshaded;
uniform vec3 signs = vec3(1.);
uniform float pavement;
uniform float clock;
uniform bool mirror;
uniform bool enamel;
varying vec2 at;
varying vec2 street;
varying float across;
varying float part;

void vertex() {
	at = VERTEX;
	across = UV.x;
	part = UV.y;
	if (mirror) {
		float d = pavement - VERTEX.y;
		VERTEX.y = pavement + d * 1.04;
		VERTEX.x += .10*d;
	}
	street = VERTEX;
}

void fragment() {
	vec3 dist = vec3(330.,820.,1120.) - at.x;
	vec3 radius = vec3(180.,162.,194.);
	vec3 pool = signs / (1. + dist*dist / (radius*radius));
	float edge = smoothstep(.69, .998, abs(across));
	float face = across * sign(dFdx(across));
	vec3 rim = pool * (.58 + .42 * clamp(face * dist / 65., vec3(-1.), vec3(1.)));
	mat3 row = mat3(vec3(1.,.44,.089), vec3(1.,.055,.34), vec3(.072,.57,1.));
	float height = smoothstep(10.,125.,pavement-at.y);
	vec3 halo = row * pool;
	float exposed = min(1., dot(pool,vec3(.94)));
	float glint = .5 + .5*sin(at.x*.22 + at.y*.14 - clock*2.3);
	float wet = smoothstep(.68,1.,glint);
	float luma = dot(COLOR.rgb, vec3(.24,.61,.15));
	vec3 cloth = COLOR.rgb * mix(vec3(.54,.63,.87),vec3(.92,.89,.95),exposed);
	cloth += halo * (.18*luma+.024) * (.6+.45*height);
	cloth += (row * rim) * edge * (.23+.36*wet) * (.71+.52*height);
	cloth += vec3(.08,.19,.35) * edge * (.35 + .65 * smoothstep(-.8,.5,-face));
	// Retain the folds in the courier’s pale coat beneath the pink tubes.
	cloth *= 1.-.145*smoothstep(.61,.90,luma)*signs.y;
	cloth += vec3(.085,.25,.42)*edge*(1.-signs.z)*smoothstep(745.,980.,at.x);
	if (part == 11. && luma < .1) cloth *= .78;
	if (part == 9.) {
		float pulse = .5+.5*sin(at.x*.11-at.y*.073+clock*5.1);
		cloth += vec3(.24,.12,.026) * pulse * exposed;
	}
	if (part == 14. && !enamel) {
		float pane = .5+.5*sin(at.x*.20 + at.y*.053 - clock*1.3);
		cloth += halo * (.14 + .35 * smoothstep(.88,1.,pane));
	}
	if (enamel) {
		cloth = COLOR.rgb * (.86+.2*exposed);
		cloth += vec3(1.,.26,.01) * (.23*wet+.12) * COLOR.r;
		cloth += halo * edge * (.05 + .23*wet);
	}
	if (mirror) {
		float rise = street.y - pavement;
		float phase = street.x * .045 + sin(street.y*.37) + clock*1.87;
		float band = floor(rise*1.23+.56*sin(phase));
		float chop = fract(53.8*fract(.36*band+.164*floor(street.x*.035 + 1.36*sin(band*.43+clock))));
		float sheen = smoothstep(.27,.86,chop+.15*sin(phase+band));
		COLOR.a *= mix(.83,.14+.53*sheen,smoothstep(0.,58.,rise)) * (1.-smoothstep(105.,206.,rise));
		cloth *= vec3(.76,.64,.79);
		cloth += halo * .051 * sheen;
	}
	COLOR.rgb = cloth;
}
