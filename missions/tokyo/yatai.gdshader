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
	// Three pools of tungsten light recede up to the underside of the eave.
	// The lanterns are on a separate circuit, so a surviving red rim can
	// still pick out the edge of the store when all the bars are dark.
	float interior = smoothstep(924.,960.,at.x) * (1.-smoothstep(1321.,1366.,at.x));
	float spread = 45. + smoothstep(598.,702.,at.y)*38.;
	vec3 q = (at.x-vec3(1018.,1138.,1258.))/spread;
	vec3 beam = 1. / (1.+q*q*1.45);
	float watt = dot(beam,counter)/dot(beam,vec3(1.));
	float spill = min(1.,.82*dot(beam,counter));
	float switched = interior*(1.-watt)*smoothstep(579.,607.,at.y);
	vec3 dusk = vec3(.043,.044,.126) + vec3(.47,.19,.043)*lit;
	ink = mix(ink, ink*vec3(.085,.124,.48)+dusk, switched);
	float belt = interior*pool(vec2((at.x-1130.)/205., (at.y-667.)/71.));
	float warmth = (1.-smoothstep(714.,739.,at.y))*smoothstep(607.,652.,at.y);
	ink += belt*warmth*spill*vec3(.082,.069,.023);
	ink.g += ink.r*.047*spill*deep*interior;
	float x = (at.x-970.)/48.8;
	// Slight scalloped shadow from the moving lower edge of each flag.
	if (!outside && interior > .0) {
		float tip = 649.+2.7*sin(floor(x)*7.63) -1.5*fract(x);
		float slit = smoothstep(.012,.095,abs(fract(x)-.5)-.391);
		float shadow = 1.-smoothstep(tip-2.,tip+2.,at.y);
		ink *= 1.-interior*shadow*(1.-slit)*vec3(.15,.28,.12);
		float half_light = 1. - smoothstep(0.,1.,abs(fract(x)-.52)*1.93);
		ink += interior*vec3(.046,.033,.011)*spill*warmth*half_light;
	}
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
		float slats = smoothstep(708.,726.,at.y)*(1.-smoothstep(747.,755.,at.y));
		ink += grain_y*.046*slats;
		float border = min(at.x-939.,1340.-at.x);
		float edge = clamp(1.-border/114.,0.,1.);
		ink *= 1. - (.34*edge+.08)*slats;
		float lip = pool(vec2((at.x-1148.)/218.,(at.y-705.)/4.));
		ink += vec3(.105,.166,.062)*lip*spill;
		float ash = hash(floor(at*vec2(.62,.039)))-.5;
		ink += ash*vec3(.073,.046,.02)*slats;
		float base = pool(vec2((at.x-1150.)/181.,(at.y-756.)/7.));
		ink += vec3(.158,.098,.018)*base*spill;
	} else {
		vec2 heat = (at-vec2(1107.,674.))/vec2(105.,61.);
		ink += vec3(.145,.065,.025)*pool(heat)*watt;
		float copper = interior*pool(vec2((at.x-1139.)/215.,(at.y-683.)/17.));
		ink += vec3(.114,.056,.022)*watt*copper;
		// Matte timber keeps the amber hot spots from flattening the service hatch.
		ink *= 1.-interior*warmth*(1.-smoothstep(.28,.69,light))*vec3(.13,.21,.08);
		float ledge = pool((at-vec2(1110.,686.))/vec2(83.,16.));
		ink *= 1. - vec3(.33,.42,.18)*ledge;
	}
	if (fabric>.5) {
		float cloth = .49+.28*cos(x*6.283)+.24*sin(x*12.56-.78);
		float hem = smoothstep(614.,641.,at.y);
		ink *= 1.-.29*cloth;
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
