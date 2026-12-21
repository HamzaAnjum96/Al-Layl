shader_type canvas_item;
render_mode unshaded;

// Alpha on the incident light describes its direction, from left to right.
uniform vec4 lamps = vec4(1.);
// Posed head and near elbow of a seated diner, in street coordinates.
uniform vec4 huddle;
uniform vec4 guard;
// Elbow and wrist of the arm between the camera and the coat.
uniform vec4 sleeve;
uniform float pavement;
uniform float covered;
// Underside rim of a held canopy, tip to tip, in figure space. Clear vinyl
// passes the light that red vinyl blocks.
uniform vec4 canopy;
uniform bool vinyl;
uniform float clock;
uniform bool mirror;
uniform bool enamel;
uniform vec2 tears[5];
uniform int punctures = 0;
varying vec2 at;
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
	float key_side = normal * dot(axis, vec2((2.*lamps.a-1.)*.91,-.39));
	float edge = smoothstep(.68,1.,abs(normal));
	float light_wrap = smoothstep(-.13,.86,key_side);
	float facing = .71+.27*key_side+.11*height;
	vec3 cloth = COLOR.rgb * (.24 + .107*energy + (.63*key + .21*exposed)*facing);
	vec3 bounce = mix(sky,key,.14+.86*light_wrap);
	float rim = (.121+.16*wet+.088*energy) * (.47+.53*height);
	cloth += bounce * edge * rim * (.65+.35*light_wrap);
	cloth += key * (luminance*.062+.006) * height;
	if (sleeve.x > 0. && (part == 10. || part == 8.)) {
		// The bent forearm casts a moving penumbra across the lapel
		// and skirt. Drop it away from the active bay's key light.
		vec2 offset = vec2((.5-lamps.a)*7., 3.2);
		vec2 local = at - sleeve.xy - offset;
		vec2 span = sleeve.zw - sleeve.xy;
		float reach = clamp(dot(local,span)/max(1.,dot(span,span)),0.,1.);
		vec2 gap = local - reach*span;
		float shade = 1. - smoothstep(5.,97.,dot(gap,gap));
		cloth *= vec3(1.) - vec3(.51,.46,.27)*shade*(.44+.56*energy);
	}
	if (huddle.x > 0. && part < 6.) {
		// Most of the trousers are under the counter. The lap sits
		// behind the jacket hem and the knee catches a line of lacquer.
		float above_road = pavement - at.y;
		float under_hem = smoothstep(32.,43.,above_road);
		vec2 knuckle = at - sleeve.zw - vec2(0.,3.);
		float fist = 1.-smoothstep(9.,85.,dot(knuckle,knuckle));
		cloth *= 1.-vec3(.61,.58,.39)*max(under_hem,fist);
		float glint = 1.-smoothstep(1.1,10.,abs(above_road-32.));
		float exposed_edge = edge * (.33+.67*light_wrap) * (1.-fist);
		cloth += key * energy * exposed_edge * (glint*.19 + .046*contact);
	}
	if (huddle.x > 0. && part == 10.) {
		// The lamps above the pass cut a warm rim around each yoke.
		// Break that rim under the chin, then roll the vest into a
		// denser cool shadow where the arm folds across it.
		vec2 chin = at - huddle.xy;
		vec2 cuff = at - huddle.zw;
		float nape = 1.-smoothstep(4.,18.,length(chin*vec2(1.,.56)));
		float arm = 1.-smoothstep(3.,16.,length(cuff));
		float lap = 1.-smoothstep(36.,48.,pavement-at.y);
		float shade = max(arm,max(.64*nape,lap));
		cloth *= 1.-vec3(.47,.49,.29)*shade;
		float gold = smoothstep(47.,68.,pavement-at.y)*edge*(1.-shade);
		cloth += vec3(1.,.52,.24)*gold*energy*.31;
		// Reflected amber from the counter edge falls away as the
		// shoulder rolls down. Only the stall’s live lamps feed it.
		float band = 1.-smoothstep(2.,17.,abs(pavement-at.y-61.));
		cloth += key * vec3(.123,.085,.039) * band * energy *
				(.18+.82*light_wrap) * (1.-shade);
	}
	if (huddle.x > 0. && (part == 6. || part == 7. || part == 12. || part == 13.)) {
		// The turned edge of a cuff skims the lit counter. Shade the
		// inside of each elbow so that the linen reads as one sleeve.
		float distance_up = abs(pavement - at.y - 62.);
		float lacquer = 1. - smoothstep(1., 14., distance_up);
		vec2 to_wrist = at - sleeve.zw;
		float under_hand = 1. - smoothstep(6., 94., dot(to_wrist,to_wrist));
		float piping = smoothstep(.43, .98, abs(normal));
		float near_arm = step(12., part);
		float roll = .21 + .79*light_wrap;
		cloth += key * energy * vec3(.23,.14,.068)*lacquer*roll*(.23+.77*piping);
		cloth *= 1.-(.13+.27*under_hand)*(1.-near_arm);
	}
	if (part == 11. && huddle.x > 0.) {
		// Warm pass light on hair and cap, interrupted as forearms rise.
		vec2 covered_side = at - huddle.zw;
		float open = smoothstep(11.,27.,length(covered_side));
		float crown = smoothstep(3.,11.,huddle.y-at.y);
		cloth += vec3(.29,.13,.045)*energy*crown*open*(.32+.68*edge);
	}
	if (part == 11. && luminance < .12) {
		cloth = mix(COLOR.rgb*.79,cloth,.45);
	}
	if (huddle.x > 0. && guard.x > 0.) {
		if (part == 11.) {
			// The pitch of the bill reveals a sliver of amber under
			// the brim as he looks up. Keep the ambient blue in shadow.
			vec2 shadow = vec2((.5-lamps.a)*12., 3.7);
			vec2 span = guard.zw - guard.xy;
			vec2 local = at - guard.xy - shadow;
			float along = clamp(dot(local, span)/max(1.,dot(span,span)),0.,1.);
			vec2 delta = local - span*along;
			float reach = smoothstep(2.,9.,length(span));
			float blocked = 1.-smoothstep(2.,55.,dot(delta,delta));
			cloth *= vec3(1.) - vec3(.53,.49,.32)*energy*blocked*reach;
		} else if (part == 9. || part == 18.) {
			// The edge catching the pass light moves with the cloth.
			float top = smoothstep(-8.,12.,huddle.y-at.y);
			float shine = (.24+.76*light_wrap)*edge;
			cloth += key * energy * (.08+.23*top) * shine;
		}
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
			// The front plane and recessed side turn past the lantern
			// together. Keep the brass rail sharp at the join.
			float raking = smoothstep(.51,.96,abs(axis.y)*3.2+.23*energy);
			float brushed = smoothstep(16.,20.,surface.x);
			cloth += shine*brushed*raking*energy*vec3(.29,.18,.12);
			cloth += shine*(1.-brushed)*raking*luminance*.24;
			// Crumpled lacquer reveals a crescent of brass. Shade in
			// case space so the rim respects glass, cover and reflections.
			for (int i = 0; i < punctures; i++) {
				vec2 d = surface - tears[i];
				float r = length(d);
				if (r < 4.6) {
					r += .24 * sin(d.x * 3.1 + d.y) * cos(2.6*d.y);
					float lip = smoothstep(-1.5, 1., dot(d,vec2(.35,.84)));
					vec3 brass = shine * (.12 + .88*lip) * (.28+.72*exposed);
					vec3 pit = mix(vec3(.055,.02,.055),brass,smoothstep(2.,2.8,r));
					cloth = mix(pit,cloth,smoothstep(3.22,4.11,r));
				}
			}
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
			// The reflected sign bends more steeply at the outer stays.
			// The vinyl keeps its ribs as the source crosses panels.
			float arc = clamp(surface.x/59.,-1.,1.);
			float rise = -surface.y-36.;
			float curve = rise + 30.*arc*arc;
			float peak = smoothstep(42.,49.,curve);
			float fold_x = fract(surface.x/31.+.11);
			float rib = 1.-smoothstep(.0,.14,min(fold_x,1.-fold_x));
			vec3 neon = mix(sky, key,.75);
			// A broad canopy catches the lamp on its near ribs. The opposite
			// edge stays cool enough to read as wet fabric.
			float side = axis.x*surface.x*(lamps.a-.5);
			float catch_light = smoothstep(-29.,29.,side);
			cloth = COLOR.rgb * (.36+.24*energy+.20*exposed+(.15+.29*catch_light)*key);
			float band = curve - 35. + .088*surface.x - 2.*rib;
			float stripe = 1.-smoothstep(.26,2.7,abs(band));
			float facing_arc = arc * axis.x;
			float key_x = (lamps.a-.5)*2.52;
			float lobes = 1.-smoothstep(.09,.54,abs(facing_arc-key_x));
			float silver = 1.-smoothstep(.12,.91,abs(facing_arc+.69));
			vec3 sheen = neon*(.48+.52*exposed)*lobes+vec3(.15,.28,.52)*silver;
			cloth += neon*(.11+.22*catch_light)*peak*peak;
			cloth += sheen*(.19*peak+.66*stripe+.14*rib)*smoothstep(5.,27.,rise);
			cloth += vec3(.11,.21,.29)*(.24+.41*silver)*smoothstep(.86,.98,abs(arc));
			if (wound < 4.7) {
				cloth = fold < 0. ? vec3(.036,.014,.094) : mix(cloth, key, .66);
				COLOR.a = 1.;
			}
		}
	}
	if (covered > .0 && part!=14.) {
		// Trace each point up toward the key to the canopy's underside.
		// The red vinyl shades the head and shoulders and passes a warm
		// cast into the shade. Clear vinyl lets the light through, leaving
		// a faint ring where the drops collect along the rim. Lift the
		// bounced colour along the wet hem.
		vec2 span = canopy.zw - canopy.xy;
		float unit = max(length(span)/118., .01);
		vec2 down = normalize(vec2(-span.y, span.x));
		down *= sign(down.y + .0001);
		float depth = dot(at - canopy.xy, down) / unit;
		vec2 toward = at + vec2((2.*lamps.a-1.)*.34*depth*unit, 0.) - canopy.xy;
		float along = dot(toward, span) / max(dot(span, span), 1.);
		float under = smoothstep(-.06,.07,along) * (1.-smoothstep(.93,1.06,along));
		float reach = smoothstep(-3.,3.,depth) * (1.-smoothstep(34.,70.,depth));
		if (vinyl) {
			float ring = smoothstep(.3,.5,reach) * (1.-smoothstep(.5,.7,reach));
			cloth *= vec3(1.)-vec3(.1,.08,.05)*covered*under*ring;
		} else {
			float veil = covered*under*reach;
			cloth *= mix(vec3(1.), vec3(.6,.5,.56), veil);
			cloth += vec3(.06,.008,.014)*veil*(.35+luminance);
		}
		float hem = 1.-smoothstep(61.,95.,pavement-at.y);
		cloth += key*(.06+.09*edge)*covered*(vinyl ? .42 : 1.)*contact*hem*energy;
	}
	cloth *= .75+.25*contact;
	if (mirror) {
		// This pass stores reflected ink only. Break it into ripples once,
		// after all the cloth panels and joints have been composited.
		float rise = pavement - at.y;
		if (enamel) COLOR.a *= smoothstep(751.,758.,pavement);
		COLOR.a *= 1.-smoothstep(111.,165.,rise);
	}
	// Keep the warm hue of ivory coats and brass even under a train lamp.
	float peak = max(cloth.r,max(cloth.g,cloth.b));
	float over = max(peak-.81,0.);
	COLOR.rgb = cloth * (1.-over*over/((.22+over)*max(peak,.01)));
}
