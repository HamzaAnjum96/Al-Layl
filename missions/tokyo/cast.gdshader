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
varying float panel;

void vertex() {
	at = VERTEX;
	part = floor(UV.y);
	panel = fract(UV.y) / .9375; // PANEL_MASK in cast_ink.gd
	// Canopy and case UVs are measured in prop space, so rain and damage
	// travel with the object through rotations, including the wet reflection.
	surface = vec2(UV.x, fract(UV.y)*256.-100.);
	if (mirror) {
		float d = pavement - VERTEX.y;
		VERTEX.y = pavement + d * 1.04;
		float ripple = sin(VERTEX.y*.37 + clock*2.7 + sin(VERTEX.x*.092 + clock));
		VERTEX.x += .02*d + ripple * smoothstep(0.,46.,d) * 1.78;
	}
	street = VERTEX;
}

void fragment() {
	vec3 key = lamps.rgb;
	vec3 sky = vec3(.16,.27,.49);
	float exposed = max(key.r, max(key.g, key.b));
	float height = smoothstep(3.,96.,pavement-at.y);
	// Keep painted blacks. Only the material facing a live source takes
	// the brighter bounce. The lower hem sits in the shadow at the kerb.
	float energy = smoothstep(.28,.99,max(key.r,key.g));
	float contact = smoothstep(0.,19.,pavement-at.y);
	float wet = smoothstep(.37,1.,sin(at.x*.18 + at.y*.083 - clock*1.94));
	float luminance = dot(COLOR.rgb, vec3(.24,.61,.15));
	// Only broad cloth panels wrap light around their edges. Piping,
	// creases and buttons keep the values painted on their own cels.
	// Project the light on the across-sleeve axis. A sleeve turning
	// through horizontal must not flip its lit side in a single frame.
	vec2 axis = vec2(dFdx(surface.x), dFdy(surface.x));
	axis /= max(length(axis), .0001);
	float normal = surface.x * panel;
	float key_side = normal * dot(axis, vec2((2.*lamps.a-1.)*.91,mirror ? .39 : -.39));
	float edge = smoothstep(.68,1.,abs(normal));
	float light_wrap = smoothstep(-.13,.86,key_side);
	float facing = .71+.27*key_side+.11*height;
	vec3 cloth = COLOR.rgb * (.24 + .107*energy + (.63*key + .21*exposed)*facing);
	vec3 bounce = mix(sky,key,.14+.86*light_wrap);
	float rim = (.121+.16*wet+.088*energy) * (.47+.53*height);
	cloth += bounce * edge * rim * (.65+.35*light_wrap);
	cloth += key * (luminance*.062+.006) * height;
	if (part == 11. && luminance < .12) {
		cloth = mix(COLOR.rgb*.79,cloth,.45);
	}
	if (part == 9. && enamel) {
		// Warp runs from knot to tip, so the satin rolls with the folds
		// instead of sliding through world-space stripes as he walks.
		float ripple = sin(4.5*clock-8.5*surface.x);
		float light = smoothstep(-.55,.95,ripple);
		cloth = COLOR.rgb * (.42+.16*energy+.17*exposed+.15*key+.19*light);
		cloth += mix(vec3(.018,.008,.056),vec3(.084,.01,.003),light);
		cloth += mix(sky,key,.7)*.16*light*(1.-smoothstep(0.,.19,panel));
	}
	if (part == 14.) {
		if (enamel) {
			float stripe = abs(fract(.015*surface.x+.009*surface.y-.042*clock)-.5);
			vec3 shine = mix(vec3(1.,.62,.26),key,.42);
			cloth = COLOR.rgb*(.55+.16*energy+.16*exposed+.14*key);
			float bevel = smoothstep(.31,.42,stripe) * (1.-smoothstep(.42,.45,stripe));
			cloth += shine * (.016+.21*bevel)*COLOR.r*exposed;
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
			// A broad canopy catches the lamp on its near ribs. The opposite
			// edge stays cool enough to read as wet fabric.
			float side = axis.x*surface.x*(lamps.a-.5);
			float catch_light = smoothstep(-29.,29.,side);
			cloth = COLOR.rgb * (.36+.24*energy+.20*exposed+(.15+.29*catch_light)*key);
			float bands = smoothstep(.9,1.,pane);
			cloth += neon * (.026 + .29*bands*peak);
			cloth += neon*(.11+.22*catch_light)*peak*peak;
			if (wound < 4.7) {
				cloth = fold < 0. ? vec3(.036,.014,.094) : mix(cloth, key, .66);
				COLOR.a = 1.;
			}
		}
	}
	cloth *= .75+.25*contact;
	if (mirror) {
		float rise = street.y - pavement;
		// The courier enters the wet plane from the last stair. His
		// reflection begins on the pavement, never on the riser.
		if (enamel) COLOR.a *= smoothstep(751.,758.,pavement) * smoothstep(756.,761.,street.y);
		// A continuous cross swell breaks the echo apart. Evaluate
		// in street space so the puddle stays put beneath moving feet.
		float phase = street.x*.094 + .78*sin(street.y*.39 + clock*1.2);
		float swell = sin(phase + clock*1.03) + .46*sin(phase*2.4 - clock*.94);
		float y = street.y + .79*swell;
		float chop = .57*sin(y*1.84 + clock*1.56)
			+ .34*sin(y*3.37 - phase*.63 - clock*2.08)
			+ .26*sin(y*6.21 + phase*.85);
		float sheen = smoothstep(-.28,.57,chop + .21*swell);
		float fade = smoothstep(0.,59.,rise);
		COLOR.a *= mix(.84,.032+.54*sheen,fade) * (1.-smoothstep(109.,205.,rise));
		cloth *= vec3(.76,.64,.79);
		cloth += mix(sky,key,.68)*.051*sheen;
	}
	// Keep the warm hue of ivory coats and brass even under a train lamp.
	float peak = max(cloth.r,max(cloth.g,cloth.b));
	float over = max(peak-.81,0.);
	COLOR.rgb = cloth * (1.-over*over/((.22+over)*max(peak,.01)));
}
