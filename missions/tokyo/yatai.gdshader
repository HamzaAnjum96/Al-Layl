shader_type canvas_item;
render_mode unshaded;
uniform vec4 fixtures = vec4(1.);
uniform vec2 pan;
uniform bool outside = false;
uniform float clock;
uniform float ramen = 1.;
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
	ink += deep*lit*vec3(.159,.051,.012);
	float kanji = pool((at-vec2(876.,646.))/vec2(61.,112.));
	ink += ramen*kanji*vec3(.295,.02,.108);
	float chill = fixtures.z*pool((at-vec2(1407.,685.))/vec2(66.,83.));
	chill += fixtures.w*pool((at-vec2(1476.,686.))/vec2(69.,80.));
	ink += vec3(.018,.13,.3)*chill;
	if (outside) {
		float spot = pool((at-vec2(1081.,701.))/vec2(16.,4.));
		ink += vec3(.127,.37,.59)*spot*(.85+.15*sin(13.*clock+at.x));
		// Vertical wood grain on the slatted counter.
		float grain_y = hash(floor(at*vec2(2.,.104)))-.5;
		float slats = smoothstep(708.,726.,at.y)*(1.-smoothstep(747.,755.,at.y));
		ink += grain_y*.046*slats;
		float border = min(at.x-939.,1340.-at.x);
		float edge = clamp(1.-border/114.,0.,1.);
		ink *= 1. - (.38*edge+.11)*slats;
	} else {
		vec2 heat = (at-vec2(1107.,674.))/vec2(105.,61.);
		ink += vec3(.136,.067,.014)*pool(heat);
		float ledge = pool((at-vec2(1110.,686.))/vec2(83.,16.));
		ink *= 1. - vec3(.33,.42,.18)*ledge;
	}
	if (fabric>.5) {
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
