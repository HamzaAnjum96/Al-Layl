shader_type canvas_item;
render_mode unshaded;
uniform vec4 fixtures = vec4(1.);
uniform vec2 pan;
uniform vec2 fan_at;
uniform bool outside = false;
uniform bool furniture = false;
uniform vec4 seats = vec4(1.,0.,1.,0.);
uniform vec3 diners = vec3(1020.,1170.,1290.);
uniform vec3 elbows;
uniform vec3 pressure;
uniform vec3 hands;
uniform vec3 heights;
uniform vec3 heels = vec3(1.);
uniform float clock;
uniform float ramen = 1.;
uniform float burner = 1.;
uniform vec3 counter = vec3(1.);
varying vec2 at;

float hash(vec2 p) {
	vec3 h = fract(p.xyx*vec3(.1031,.1030,.0973));
	h += dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}

float pool(vec2 delta) {
	float d = dot(delta,delta);
	return (1.-smoothstep(.14,5.,d))/(1.+1.2*d);
}

void vertex() {
	at = VERTEX;
	if (furniture) {
		// Only loose stools pivot. Evaluate the live lamp at each moving
		// vertex so a tipped stool never takes its old pool of light along.
		float pivot = at.x<1150. ? 1106. : 1218.;
		vec2 turn = at.x<1150. ? seats.xy : seats.zw;
		if (abs(at.x-pivot)<30.) {
			vec2 foot = vec2(pivot,765.);
			at = foot + mat2(turn,vec2(-turn.y,turn.x))*(at-foot);
		}
	}
	if (!outside) {
		float rear = smoothstep(1001.,1032.,at.x)*(1.-smoothstep(1198.,1248.,at.x));
		VERTEX += vec2(3.,1.5)*pan*rear;
	}
}

// The varnish reflects a soft impression of an empty seat. Use the
// same foot pivots as the street but let the grain spread it vertically.
float seat_return(vec2 p, vec2 axis, float side) {
	vec2 d = mat2(vec2(axis.x,-axis.y),axis.yx)*p + vec2(14.*side,0.);
	float cushion = pool((d+vec2(0.,35.))/vec2(14.,6.));
	float legs = pool(vec2((abs(d.x)-14.-.15*d.y)/3.8,(d.y+15.)/17.));
	return max(cushion,.82*legs);
}

void fragment() {
	vec3 ink = COLOR.rgb;
	float grain = hash(floor(at*1.65))-.5;
	float deep = smoothstep(565.,606.,at.y);
	float light = dot(ink,vec3(.31,.62,.07));
	// The lip of the roof sees the same strip as the bar below.
	float path = smoothstep(592.,706.,at.y);
	vec3 q = (at.x-vec3(1018.,1138.,1258.))/(48.+path*35.);
	vec3 beam = 1. / (1.+q*q*1.34);
	beam *= mix(vec3(.24),vec3(1.),beam);
	float watt = dot(beam,counter)/dot(beam,vec3(1.));
	if (outside && at.y<584.) {
		float mirror = .25 + .48*light + .28*hash(floor(at*vec2(.26,.75)));
		float blue = pool((at-vec2(1455.,568.))/vec2(181.,17.));
		float gold = pool((at-vec2(1118.,580.))/vec2(178.,12.))*watt;
		blue *= .33 + .67*mix(fixtures.z, fixtures.w, smoothstep(1408.,1474.,at.x));
		// A raised tile catches the moon where a bead breaks against the glaze.
		vec2 tile = vec2((at.x-913.)/14.2,(at.y-557.)/7.);
		vec2 cell = floor(tile);
		float h = hash(cell);
		float bead = max(0.,1. - 8.*fract(clock*.53 + h*23.));
		vec2 offset = (fract(tile) - vec2(.23+.63*h,.7)) * vec2(5.9,9.5);
		ink += vec3(.61,.69,.91)*bead*pool(offset);
		ink += (vec3(.075,.18,.32)*blue + vec3(.28,.106,.046)*gold) * mirror;
	}
	vec2 paper = vec2(pool((at-vec2(965.,633.))/vec2(62.,103.)),pool((at-vec2(1330.,633.))/vec2(63.,102.)));
	float lit = dot(paper,fixtures.xy);
	float shade = dot(paper,vec2(1.)-fixtures.xy);
	ink *= 1.-shade*vec3(.84,.73,.49)*deep;
	ink += deep*lit*vec3(.21,.094,.022);
	float interior = smoothstep(924.,960.,at.x) * (1.-smoothstep(1321.,1366.,at.x));
	// Three hoods cast separate cones. Retain a little bounce from neighbours
	// in a broken circuit but let the pool directly underneath drop to night.
	float spill = min(1.,dot(beam,counter));
	float switched = interior*(1.-watt)*smoothstep(575.,589.,at.y);
	// Lanterns survive a blown strip. Their spill reaches the screen at
	// the back but falls off rapidly under the dark edge of the counter.
	float screen = 1.-smoothstep(695.,728.,at.y);
	vec3 dusk = vec3(.036,.042,.119) + vec3(.53,.232,.051)*lit*(.24+.76*screen);
	ink = mix(ink, ink*vec3(.105,.158,.53)+dusk, switched);
	float kanji = pool((at-vec2(876.,646.))/vec2(61.,112.));
	ink += ramen*kanji*vec3(.295,.02,.108);
	float chill = fixtures.z*pool((at-vec2(1407.,685.))/vec2(66.,83.));
	chill += fixtures.w*pool((at-vec2(1476.,686.))/vec2(69.,80.));
	ink += vec3(.018,.13,.3)*chill;
	if (furniture) {
		// The uncovered rails borrow the warm kick light and a thin ribbon
		// of cool sky. Keep both in world space as a loose stool turns.
		float brass = smoothstep(.27,.67,light);
		float edge = smoothstep(.12,.36,light);
		float bounce = pool(vec2(0.,(at.y-758.)/7.));
		float sky = (1.-watt)*(.33+.67*smoothstep(712.,735.,at.y));
		float band = fract((at.x+at.y*.34+3.*pan.x)/23.);
		float skim = 1.-smoothstep(.015,.24,abs(band-.78));
		ink += vec3(.26,.128,.046)*bounce*spill*brass;
		ink += vec3(.074,.152,.264)*sky*edge*(.46+skim);
		ink += vec3(.29,.22,.12)*brass*spill*skim;
		ink *= .77+.23*edge;
		if (at.y > 719. && at.y < 740.) {
			// The leading edge of the cushion emerges when the guest
			// leans forward. Empty seats keep the full lacquer highlight.
			vec3 seat = mix(diners,vec3(1020.,1170.,1290.),.72);
			vec3 masked = 1.-smoothstep(vec3(4.),vec3(16.),abs(at.x-seat));
			float contact = dot(masked,vec3(1.))*(1.-smoothstep(723.,738.,at.y));
			ink *= 1.-vec3(.75,.82,.52)*contact;
		}
		if (at.y > 741. && at.y < 749.) {
			vec3 heel = abs(at.x-vec3(1018.,1180.,1279.));
			float sole = dot(heels,1.-smoothstep(vec3(5.),vec3(10.),heel));
			ink *= 1.-vec3(.68,.72,.51)*sole;
		}
	} else if (outside) {
		if (burner>.0 && at.y>693. && at.y<709. && abs(at.x-1082.)<34.) {
			// Individual jets flicker. Pick them up both in the
			// rolled base of the pot and in the strip of wet lacquer.
			float jet = floor((at.x-1070.)*.25);
			float strength = .79+.16*sin(13.*clock+2.31*jet)+.05*sin(19.*clock+.72*jet);
			float spot = pool((at-vec2(1082.,701.))/vec2(15.,3.4));
			float blue = pool(vec2((at.x-1082.)/11.,(at.y-704.7)/1.05));
			ink += vec3(.104,.39,.67)*strength*(spot+blue*.71);
		}
		if (at.y >= 697. && at.y < 716.) {
			vec3 arm = 1.-smoothstep(vec3(1.5),vec3(13.),abs(at.x-elbows));
			float seat = dot(arm,pressure)*pool(vec2(0.,(at.y-705.)/5.));
			// Trace the far hand away from its nearest hood onto the
			// lacquer. A raised wrist casts a broad, faint interruption
			// in the gold line. The hard edge returns at contact.
			vec3 reach = clamp(heights / 112., vec3(0.), vec3(.5));
			vec3 projected = hands + (hands-vec3(1018.,1138.,1258.))*reach;
			vec3 blur = abs(at.x-projected)/(5.5 + .4*heights);
			vec3 shade_width = 1.-smoothstep(vec3(.24), vec3(1.43), blur);
			vec3 close_by = 1.-smoothstep(vec3(2.),vec3(32.),heights);
			float hand = dot(shade_width*(.14+.86*close_by), counter);
			float bevel = pool(vec2(0., (at.y-703.)/3.6));
			ink *= 1.-vec3(.70,.76,.56)*max(seat, hand*bevel);
		}
		if (at.y >= 703. && interior > .0) {
			// Stools and their occupants interrupt the reflection of the
			// bar lights. A cool recess is left behind the three pairs of
			// knees. The edge of each pool is visible between the seats.
			float height = smoothstep(704.,759.,at.y);
			vec3 offset = at.x - mix(diners,vec3(1020.,1170.,1290.),height);
			offset -= vec3(-7.,3.,10.)*height;
			vec3 silhouette = 1.-smoothstep(vec3(10.),vec3(29.+height*7.),abs(offset));
			float occlusion = dot(silhouette,vec3(1.))*smoothstep(704.,717.,at.y);
			vec3 rays = (at.x-vec3(1037.,1138.,1266.)+pan.x*4.)/vec3(38.,48.,39.);
			vec3 lobes = 1./(1.+rays*rays);
			float gleam = dot(lobes,counter);
			float slats = smoothstep(710.,716.,at.y)*(1.-smoothstep(748.,752.,at.y));
			float toe = pool(vec2(0.,(at.y-758.)/6.));
			float lip = pool(vec2(0.,(at.y-705.)/3.8));
			float stripe = smoothstep(.3,.75,light);
			float edge = clamp(1.-min(at.x-939.,1340.-at.x)/94.,0.,1.);
			// Low grazing light in the vertical grain. Bend the fibres a
			// little as they descend beneath the overhanging ledge.
			float curl = (at.y-733.)*.047;
			float fibre = hash(floor(at*vec2(1.7,.055)+vec2(curl*curl,0.)))-.5;
			ink += fibre*.062*slats*(.32+.68*spill);
			ink *= 1.-vec3(.32,.31,.20)*slats;
			ink *= 1.-.38*edge*slats;
			ink *= 1.-.50*(1.-smoothstep(712.,726.,at.y))*slats;
			ink += vec3(.195,.064,.009)*slats*gleam*height;
			// Shape the highlights on the polished front bevel and the
			// brass skirt separately. Each can lose its own light source.
			float stain = hash(floor(at*vec2(.18,.55)));
			float polish = (.72+.28*stain)*(.18*spill+.82*gleam);
			ink *= 1.-.34*lip*(1.-stripe*spill);
			ink += vec3(.36,.245,.123)*lip*polish*(.11+.89*stripe);
			ink += vec3(.35,.156,.047)*toe*polish;
			ink += vec3(.12,.052,.025)*lit*slats;
			ink *= 1.-vec3(.63,.65,.34)*occlusion;
			ink += vec3(.011,.014,.05)*occlusion;
			if (at.x>1058. && at.x<1268. && at.y>710.) {
				bool left = at.x<1162.;
				vec2 p = at-vec2(left ? 1106. : 1218.,764.);
				p.x += (left ? 4. : -4.) + pan.x*2.;
				float seat = seat_return(p, left ? seats.xy : seats.zw, left ? 1. : -1.);
				ink *= 1.-vec3(.61,.72,.42)*seat;
				ink += vec3(.017,.013,.042)*seat;
			}
		}
	} else if (interior>.0 && at.y>621. && at.y<708.) {
		// Diffused amber paper across the rear wall. The fan side has
		// a second, smaller pool that separates the last diner's head.
		float opening = smoothstep(621.,650.,at.y)*(1.-smoothstep(701.,708.,at.y));
		float key = interior*opening*watt;
		float paper_key = pool((at-vec2(1131.,664.))/vec2(67.,23.));
		float side = pool((at-vec2(1302.,682.))/vec2(34.,29.));
		float pot_shadow = pool((at-vec2(1075.,654.))/vec2(32.,38.));
		float occlusion = smoothstep(641.,651.,at.y);
		// The menu tickets behind the plume and shelves behind each
		// diner sit in shade. Preserve contrast in the large silhouettes.
		vec3 wall = mix(ink,vec3(.63,.268,.091),.115);
		wall *= vec3(.77,.67,.58) + vec3(.29)*occlusion;
		wall *= 1.-vec3(.53,.62,.33)*pot_shadow;
		wall += vec3(.194,.141,.044)*(paper_key + .95*side);
		float matte = smoothstep(.08,.45,light);
		wall += vec3(.147,.079,.012)*spill*(.28+.72*matte);
		// Keep occlusion in the vent and in the joints between shelves.
		float vent = pool((at-fan_at)/vec2(24.,23.));
		wall *= 1.-.78*vent*(1.-matte);
		// Keep each shelf in its own recess. Light passing the paper
		// lantern glances off glazed rims but leaves the backing cool.
		float cabinet = smoothstep(979.,985.,at.x)*(1.-smoothstep(1039.,1047.,at.x))
			+ smoothstep(1195.,1204.,at.x)*(1.-smoothstep(1251.,1255.,at.x));
		cabinet *= smoothstep(636.,644.,at.y)*(1.-smoothstep(679.,684.,at.y));
		float recess = cabinet*(1.-smoothstep(.12,.58,light));
		wall *= 1.-vec3(.42,.45,.25)*recess;
		wall += vec3(.015,.012,.05)*recess;
		// The paper transmits the backlight. Blotchy pigment absorbs it.
		float print = smoothstep(1088.,1101.,at.x)*(1.-smoothstep(1172.,1192.,at.x));
		print *= smoothstep(638.,646.,at.y)*(1.-smoothstep(671.,681.,at.y));
		wall *= 1.-vec3(.25,.41,.12)*print*(1.-smoothstep(.23,.56,light));
		// Warm light bounced from the work surface catches the lower
		// recess, leaving a contact shadow just underneath the sill.
		float apron = smoothstep(681.,687.,at.y);
		float bounce = apron*smoothstep(683.,704.,at.y);
		wall *= 1.-.34*apron;
		wall += vec3(.31,.178,.042)*bounce*(.17+.83*spill);
		// Tangential pools reflected up from the lacquered worktop.
		vec3 rem = (at.x-vec3(1024.,1152.,1251.))/vec3(38.,54.,32.);
		vec3 lobes = 1./(1.+rem*rem);
		wall += vec3(.34,.237,.056)*bounce*dot(lobes,counter);
		ink = mix(ink,wall,key);
	}
	vec3 hot = max(ink-vec3(.81),vec3(0.));
	COLOR.rgb = ink-hot+hot/(1.+hot*4.59)+grain*.035;
}
