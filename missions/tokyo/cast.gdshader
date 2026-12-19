shader_type canvas_item;
render_mode unshaded;
uniform vec4 lamps = vec4(1.);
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
	float edge = smoothstep(.75, .998, abs(across));
	float face = across * sign(dFdx(across));
	float height = smoothstep(3.,96.,pavement-at.y);
	vec3 key = lamps.rgb;
	vec3 halo = mix(vec3(.13,.27,.48),key,.7);
	float exposed = max(key.r, max(key.g, key.b));
	float glint = .5 + .5*sin(at.x*.22 + at.y*.14 - clock*2.3);
	float wet = smoothstep(.68,1.,glint);
	float luma = dot(COLOR.rgb, vec3(.24,.61,.15));
	vec3 cloth = COLOR.rgb * (.37 + .46*key + .17*exposed);
	cloth += halo * (.085*luma+.014) * (.6+.45*height);
	cloth += key * edge * (.12+.23*wet) * (.56+.54*height) * smoothstep(-.61,.65,face);
	cloth += vec3(.073,.17,.32) * edge * (.21 + .54 * smoothstep(-.8,.5,-face));
	if (part == 11. && luma < .1) cloth *= .78;
	if (part == 9.) {
		float pulse = .5+.5*sin(at.x*.11-at.y*.073+clock*5.1);
		cloth += vec3(.24,.12,.026) * pulse * exposed;
	}
	if (part == 14. && !enamel) {
		float pane = .5+.5*sin(at.x*.20 + at.y*.053 - clock*1.3);
		cloth += halo * (.14 + .35 * smoothstep(.88,1.,pane));
	}
	if (part == 14. && enamel) {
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
