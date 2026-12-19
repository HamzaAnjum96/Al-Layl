shader_type canvas_item;
render_mode unshaded;

// Alpha on the incident light describes its direction, from left to right.
uniform vec4 lamps = vec4(1.);
uniform float pavement;
uniform float clock;
uniform bool mirror;
uniform bool enamel;
uniform vec2 tears[5];
uniform int punctures = 0;
varying vec2 at;
varying vec2 street;
varying vec2 surface;
varying flat float part;

void vertex() {
	at = VERTEX;
	part = floor(UV.y);
	// Canopy and case UVs are measured in prop space, so rain and damage
	// travel with the object through rotations, including the wet reflection.
	surface = vec2(UV.x, fract(UV.y)*256.-100.);
	if (mirror) {
		float d = pavement - VERTEX.y;
		VERTEX.y = pavement + d * 1.04;
		VERTEX.x += .10*d;
	}
	street = VERTEX;
}

void fragment() {
	vec3 key = lamps.rgb;
	vec3 sky = vec3(.16,.27,.49);
	float exposed = max(key.r, max(key.g, key.b));
	float height = smoothstep(3.,96.,pavement-at.y);
	float wet = smoothstep(.37,1.,sin(at.x*.18 + at.y*.083 - clock*1.94));
	float luminance = dot(COLOR.rgb, vec3(.24,.61,.15));
	float normal = surface.x * sign(dFdx(surface.x));
	float key_side = normal * (2.*lamps.a-1.);
	float edge = smoothstep(.72,1.,abs(normal));
	float light_wrap = smoothstep(-.15,.94,key_side);
	float facing = .7+.21*key_side+.09*height;
	vec3 cloth = COLOR.rgb * (.41 + (.58*key + .19*exposed)*facing);
	// The broad side of a dark overcoat remains in silhouette. A narrow
	// line of sky bounce and the hot edge of the nearest lamp separate it.
	vec3 bounce = mix(sky,key,.08+.92*light_wrap);
	float rim = (.22+.24*wet) * (.51+.49*height);
	cloth += bounce * edge * rim * (.72+.28*light_wrap);
	cloth += key * (luminance*.096+.006) * height;
	if (part == 11. && luminance < .12) {
		cloth = mix(COLOR.rgb*.79,cloth,.45);
	}
	if (part == 9. && enamel) {
		float ripple = .5+.5*sin(at.x*.125-at.y*.06+clock*4.);
		cloth = COLOR.rgb*(.78+.21*exposed+.085*key);
		cloth += vec3(.072,.014,.015)*ripple;
	}
	if (part == 14.) {
		if (enamel) {
			float stripe = abs(fract(.011*surface.x+.007*surface.y-.023*clock)-.5);
			vec3 shine = mix(vec3(1.,.62,.26), key,.3);
			cloth = COLOR.rgb*(.84+.15*exposed+.09*key);
			cloth += shine * (.015+.23*smoothstep(.41,.49,stripe))*COLOR.r;
		} else {
			float wound = 100.;
			float fold = 0.;
			for (int i = 0; i < punctures; i++) {
				vec2 offset = surface - tears[i];
				float slope = offset.y + offset.x*.35;
				float d = abs(offset.x)*.68 + abs(slope)*1.28;
				if (d < 6.) {
					d += .71*sin(offset.x*2.4+offset.y*.94);
					d += .56*sin(offset.y*2.3-offset.x);
				}
				if (d < wound) {
					wound = d;
					fold = slope;
				}
			}
			if (wound < 3.75) discard;
			float pane = .5+.5*sin(at.x*.13 + at.y*.043 - clock*.63);
			float peak = smoothstep(49.,82.,-surface.y);
			vec3 neon = mix(sky, key,.75);
			cloth = COLOR.rgb * (.68+.29*exposed+.15*key);
			float bands = smoothstep(.9,1.,pane);
			cloth += neon * (.026 + .29*bands*peak);
			cloth += neon*.23*peak*peak;
			if (wound < 4.7) {
				cloth = fold < 0. ? vec3(.036,.014,.094) : mix(cloth, key, .66);
				COLOR.a = 1.;
			}
		}
	}
	if (mirror) {
		float rise = street.y - pavement;
		float phase = street.x * .045 + sin(street.y*.37) + clock*1.87;
		float band = floor(rise*1.23+.56*sin(phase));
		float chop = fract(53.8*fract(.36*band+.164*floor(street.x*.035 + 1.36*sin(band*.43+clock))));
		float sheen = smoothstep(.27,.86,chop+.15*sin(phase+band));
		COLOR.a *= mix(.83,.14+.53*sheen,smoothstep(0.,58.,rise)) * (1.-smoothstep(105.,206.,rise));
		cloth *= vec3(.76,.64,.79);
		cloth += mix(sky,key,.68)*.051*sheen;
	}
	COLOR.rgb = cloth;
}
