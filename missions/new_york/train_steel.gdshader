shader_type canvas_item;
render_mode unshaded;

// The local coordinates stay attached to the steel, while each pool of
// light stays on the avenue. The lens is applied later by the stage.
uniform float sign_light;
uniform vec4 travel; // left edge, horizontal scale, scene time, search beam x
uniform vec4 power; // mains, canopy, river, alley
uniform vec4 lights; // marquee, river lamp, alley lamp, lightning
uniform vec4 rooms[6]; // projected x, coloured light from each second-floor room
varying vec2 skin;
varying float panel;

void vertex() {
	// Text and the two headlight textures use ordinary coordinates.
	panel = UV.x > 8. ? floor(UV.y/128.) : 0.;
	skin = VERTEX;
}

float falloff(float d, float width) {
	float u = d/width;
	return 1./(1.+u*u);
}

float hash(vec2 p) {
	return fract(52.982*fract(dot(p,vec2(.06711056,.00583715))));
}

vec3 reflection(vec2 p, vec3 base, float layer, vec2 aa) {
	float x = travel.x+travel.y*p.x;
	float t = travel.z;
	float y = p.y;
	float value = dot(base,vec3(.26,.58,.16));
	float metal = smoothstep(.044,.38,value);
	float roof = 1.-smoothstep(4.,16.,y);
	float skirt = smoothstep(58.,79.,y);
	float roll = roof*.87-skirt*.53;
	float kick = skirt*(1.-smoothstep(85.,100.,y));
	float u = x+.29*(y-39.)+roll*12.;
	float search = falloff(u-travel.w,76.);
	float pearl = falloff(u-travel.w,17.);
	float river = falloff(u-lights.y,97.)*power.z;
	float lane = falloff(u-lights.z,67.)*power.w;
	float door = falloff(u-lights.x,141.)*power.y;
	float arcade = falloff(u-lights.x,293.)*power.x;
	// Each room has a different address. The glass and rolled roof pick
	// up its image at slightly different angles to the fluted skirts.
	float sample_x = u+17.*roll;
	float z = clamp((sample_x-rooms[0].x)/max(1.,rooms[5].x-rooms[0].x),0.,1.);
	int id = int(round(5.*z+z*(1.-z)*.66));
	vec4 lamp = rooms[id];
	float band = 1.-smoothstep(15.,56.,abs(sample_x-lamp.x));
	vec3 window = lamp.yzw*band;
	vec3 cool = vec3(.38,.59,1.);
	vec3 warm = vec3(1.,.48,.14);
	// Raked bands from the trestle, passing from roof to sill.
	float rib = abs(mod(x-y*.42+17.,229.)-114.5);
	float steel = 1.-.52*(1.-smoothstep(6.,18.,rib));
	float sky = 1.-smoothstep(315.,510.,x);
	float shade = .46+.54*steel;
	float overhead = 1.-smoothstep(4.,58.,abs(x-y*.29-1177.));
	float white = lights.w;
	float shine = .14+.43*metal;
	float wax = .25+.65*metal;
	// The pharmacy tubes cross the curved shoulders, reflected as a
	// double red stripe. Their own circuit survives a hotel power cut.
	float sign_x = u-1532.-.18*(y-12.)+roof*19.;
	float tubes = falloff(abs(sign_x)-18.,5.)*.6+falloff(sign_x,61.);
	vec3 neon = vec3(.97,.099,.136)*(.48+.58*roof+.26*kick)*tubes*sign_light;
	vec3 tint = neon+warm*(door*.82+lane*.71+river*.78+arcade*.23);
	vec3 moon = cool*(.26*sky+.55*search+.59*pearl+white*1.68);
	float small = 1.-smoothstep(.43,1.8,max(aa.x,aa.y));
	if (layer == 2.) {
		// The car lights stay on through a hotel outage. Blue reflected
		// glass slides past the warm, stationary straps and racks inside.
		float a = mod(x+.57*y+6.*roll,167.);
		float light = (1.-smoothstep(8.,27.,abs(a-34.)))+.47*(1.-smoothstep(1.,4.,abs(a-58.)));
		vec3 glaze = cool*(.19*light+.115*sky+.29*search+.29*white);
		base = mix(base,glaze+base*.59,.23+.39*light);
		base += (tint*.23+moon*.28+window*.21)*(.26+.55*value);
		// Rain trails move with this pane and catch a moving highlight.
		vec2 bead = p+vec2(0.,-t*6.);
		vec2 tile = floor(bead/vec2(6.,18.));
		vec2 r = fract(bead/vec2(6.,18.))-.5;
		r.x += (hash(tile)-.5)*.63;
		float fleck = 1.-smoothstep(.008,.065,abs(r.x));
		fleck *= smoothstep(-.38,.06,r.y)*(1.-smoothstep(.06,.12,r.y))*smoothstep(.28,.79,hash(tile+2.));
		base += small*fleck*vec3(.38,.51,.75);
		// A double image in the thick glazing. The outer edge catches
		// cold sky. The inner edge reflects the warm block behind us.
		float rolloff = smoothstep(25.,37.,y)*(1.-smoothstep(47.,57.,y));
		float bank = u + (y-38.)*.48;
		float seam = abs(mod(bank,71.)-33.);
		float glint = (1.-smoothstep(1.,4.,seam))+.45*(1.-smoothstep(.5,2.,abs(seam-6.)));
		float frame = 1.-smoothstep(3.,19.,abs(y-43.));
		base *= .72+.24*rolloff;
		base += (cool*.17+neon*.42+tint*.21)*glint*(.44+.55*frame);
		base += vec3(1.,.64,.19)*rolloff*value*.22;
		base += small*(.19*fleck+glint*.12)*(window*.83+moon);
	} else {
		// Steel shoulders receive the sky. Lower rolled sections catch the
		// marquee from below, with tighter flashes on lacquer and brass.
		float bead = 1.-smoothstep(.1,1.25,abs(mod(y+.9,4.)-2.));
		float spec = .38+.38*roof+.6*bead*kick;
		float narrow = falloff(u-lights.x,48.)*power.y;
		vec3 cool_edge = moon*(shine+.33*roof);
		vec3 hot = tint*(.13+.26*kick+.17*roof)+window*(.16+.28*roof+.21*kick);
		hot += (warm+vec3(0.,.19,.3))*.43*narrow*kick*bead;
		// The undercarriage only catches low light. Brake gear interrupts it.
		if (layer == 3.) {
			base *= .72;
			hot *= .78;
			cool_edge *= .36;
		}
		if (layer == 4.) {
			hot *= 1.28;
			cool_edge *= 1.22;
			spec += .24;
		}
		base *= .36+.64*shade+.06*arcade-.24*overhead;
		base += steel*(hot*wax+cool_edge*spec)*.81;
		float stripe = 1.-smoothstep(6.,41.,abs(mod(u+y*.36,212.)-106.));
		base += cool*stripe*(.024+.08*roof+.04*metal)*steel;
		float grain = hash(floor(p*vec2(1.3,4.)));
		base += (grain-.5)*(.022+.062*small)*(.27+.73*metal);
	}
	return base;
}

void fragment() {
	vec2 aa = fwidth(skin);
	if (panel > .5) COLOR.rgb = reflection(skin, COLOR.rgb, panel, aa);
}
