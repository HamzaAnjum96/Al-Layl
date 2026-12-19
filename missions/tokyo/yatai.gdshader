shader_type canvas_item;
render_mode unshaded;
uniform vec4 fixtures = vec4(1.);
uniform vec2 pan;
uniform bool outside = false;
uniform float clock;
uniform float ramen = 1.;
uniform float burner = 1.;
uniform vec3 counter = vec3(1.);
uniform int tear_count = 0;
uniform vec2 tears[8];
varying vec2 at;
varying float fabric;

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
	fabric = step(1.5,UV.x);
	if (fabric>.5) {
		float wave = sin(clock*2.1+at.x*.027) + .32*cos(clock*4.1+at.x*.043);
		float angle = smoothstep(595.,644.,at.y);
		VERTEX += vec2(-1.3+2.5*wave,.92*wave)*angle;
		COLOR.rgb *= 1.+.055*wave;
	}
	if (!outside) {
		float rear = smoothstep(1001.,1032.,at.x)*(1.-smoothstep(1198.,1248.,at.x));
		VERTEX += vec2(3.,1.5)*pan*rear;
	}
}

void fragment() {
	vec3 ink = COLOR.rgb;
	float grain = hash(floor(at*1.65))-.5;
	float deep = smoothstep(565.,606.,at.y);
	float light = dot(ink,vec3(.31,.62,.07));
	if (outside && at.y<584.) {
		float mirror = .25 + .48*light + .28*hash(floor(at*vec2(.26,.75)));
		float blue = pool((at-vec2(1455.,568.))/vec2(181.,17.));
		float gold = pool((at-vec2(1118.,580.))/vec2(178.,12.));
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
	float path = smoothstep(592.,706.,at.y);
	vec3 q = (at.x-vec3(1018.,1138.,1258.))/(48.+path*35.);
	vec3 beam = 1. / (1.+q*q*1.34);
	beam *= mix(vec3(.24),vec3(1.),beam);
	float watt = dot(beam,counter)/dot(beam,vec3(1.));
	float spill = min(1.,dot(beam,counter));
	float switched = interior*(1.-watt)*smoothstep(579.,607.,at.y);
	// Lanterns survive a blown strip. Their spill reaches the screen at
	// the back but falls off rapidly under the dark edge of the counter.
	vec3 dusk = vec3(.052,.052,.146) + vec3(.53,.232,.051)*lit;
	ink = mix(ink, ink*vec3(.105,.158,.53)+dusk, switched);
	float x = (at.x-970.)/48.8;
	float kanji = pool((at-vec2(876.,646.))/vec2(61.,112.));
	ink += ramen*kanji*vec3(.295,.02,.108);
	float chill = fixtures.z*pool((at-vec2(1407.,685.))/vec2(66.,83.));
	chill += fixtures.w*pool((at-vec2(1476.,686.))/vec2(69.,80.));
	ink += vec3(.018,.13,.3)*chill;
	if (outside) {
		float spot = pool((at-vec2(1081.,701.))/vec2(16.,4.));
		ink += burner*vec3(.127,.37,.59)*spot*(.85+.15*sin(13.*clock+at.x));
		// Vertical wood grain on the slatted counter.
		float grain_y = hash(floor(at*vec2(2.,.104)))-.5;
		float slats = smoothstep(709.,714.,at.y)*(1.-smoothstep(747.,755.,at.y));
		ink += grain_y*.046*slats;
		float border = min(at.x-939.,1340.-at.x);
		float edge = clamp(1.-border/114.,0.,1.);
		ink *= 1. - (.34*edge+.08)*slats;
		// Light leaks out below the bar. Keep the bright streaks in
		// the lacquer narrow enough to read as contact reflections.
		float toe = pool(vec2(0.,(at.y-758.)/6.));
		float lip = pool(vec2(0.,(at.y-705.)/3.8));
		float stripe = smoothstep(.3,.75,light);
		float lacquer = (lip*(.41+.62*stripe)+toe*.71)*interior*spill;
		ink += vec3(.25,.21,.092)*lacquer;
		ink *= 1. - vec3(.24,.19,.08)*slats;
		float join = 1.-smoothstep(712.,722.,at.y);
		ink *= 1.-.63*join*slats;
		ink += vec3(.12,.067,.019)*slats*spill;
		// Scattered light reaches the pot and tableware from one side.
		// Darken the edges in between the three reflected highlights.
		ink *= 1.-.33*(1.-spill)*lip*interior;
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
		float vent = pool((at-vec2(1267.,663.))/vec2(24.,23.));
		wall *= 1.-.78*vent*(1.-matte);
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
	if (fabric>.5) {
		float cloth = .49+.28*cos(x*6.283)+.24*sin(x*12.56-.78);
		float hem = smoothstep(614.,641.,at.y);
		// Cool cloth stays above the bright slot of the hatch. Warm
		// bounce occurs at each fold and along the lower seam.
		float seam = smoothstep(636.,647.,at.y);
		ink *= 1.-.37*cloth;
		ink *= mix(vec3(.68,.82,.91), vec3(1.),smoothstep(.32,.65,light));
		ink += vec3(.205,.104,.027)*spill*seam;
		ink += (1.-cloth)*watt*vec3(.049,.035,.067)*hem;
		ink += vec3(.072,.039,.021)*spill*hem*hem;
		for(int i=0;i<tear_count;i++) {
			vec2 d = at-tears[i];
			float gap = abs(d.x+.13*d.y) + abs(.59*d.y) + .95*grain;
			if (gap<2.5) discard;
			ink += vec3(.46,.27,.14)*(1.-smoothstep(2.5,3.64,gap));
		}
	}
	vec3 hot = max(ink-vec3(.81),vec3(0.));
	COLOR.rgb = ink-hot+hot/(1.+hot*4.59)+grain*.035;
}
