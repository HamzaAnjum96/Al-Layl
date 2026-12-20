shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform sampler2D grit : repeat_enable, filter_linear;
uniform float seconds;
uniform float drift;
uniform vec4 west;
uniform vec4 east;
uniform vec3 lantern;
uniform vec3 hit;
uniform vec3 prior;
uniform vec3 heel;
uniform vec3 palm;
uniform vec3 toe;
varying vec2 world;

void vertex() { world = VERTEX; }

float pool(float d) {
	return 1./(1.+d*d);
}

vec3 reflection(vec4 beam, float x, float t, float chop) {
	// The reflection tilts back toward the hinge. Keep the near pool
	// centred on the playable footprint even at the ends of a sweep.
	float d = x - beam.x + beam.y*(t-.12)*.081;
	float rim = .36*pool(d/87.) + .58*pool(d/42.) + 1.55*pool(d/13.);
	float flare = pool(d/61.)*pool((t-.19)/.052);
	vec3 tint = mix(vec3(1.,.72,.218),vec3(1.,.14,.035),beam.w);
	vec3 flame = mix(vec3(1.,.95,.68),vec3(1.,.38,.095),beam.w);
	return beam.z*(tint*rim*chop+flame*.42*flare);
}

vec3 footprint(vec4 beam, vec2 p, float grain) {
	// Broad radial spill, an amber bevel, then a fine glint along the
	// front lip. Only the wet facets carry a bright specular.
	vec2 q = (p-vec2(beam.x,684.5))/vec2(119.,10.6);
	float r = dot(q,q);
	float soft = .27*(1.-smoothstep(.02,1.08,r));
	float edge = (1.-smoothstep(.034,.21,abs(r-.92))) * smoothstep(-.45,.22,q.y);
	float glitter = edge * (.11 + grain*.37);
	vec3 tint = mix(vec3(1.,.66,.19),vec3(1.,.14,.035),beam.w);
	return beam.z*tint*(soft+glitter);
}

float wave(vec3 origin, vec2 p) {
	float age = seconds - origin.z;
	if (age < 0. || age > .81) return 0.;
	float r = length((p-origin.xy)*vec2(1.,4.8)) - age*(222.-120.*age);
	return (pool(r*.23)-.54*pool((r+6.)*.26))*(1.-age/.81);
}

void fragment() {
	vec2 p = world;
	float t = clamp((p.y-680.)/43.,0.,1.);
	float plane = smoothstep(673.,686.,p.y)*(1.-smoothstep(717.,724.,p.y));
	vec3 stone = texture(grit,p*vec2(.00135,.0048)).rgb;
	vec3 wet = texture(grit,p*vec2(.00014,.00131)).rgb;
	vec3 ridge = texture(grit,p*vec2(.00052,.0113)-vec2(drift*.00088,seconds*.0024)).rgb;
	float drop = wave(hit,p)+wave(prior,p)+.54*(wave(heel,p)+wave(toe,p)+wave(palm,p));
	float x = p.x + (ridge.g-.5)*22.*t + (stone.g-.5)*3.2 + 17.*drop;
	float island = smoothstep(.17,.62,.49*wet.r+.22*stone.b+.29*ridge.g);
	float edge = (.065+.79*pow(ridge.r,2.)+.31*abs(drop))*(.32+.68*island);
	float mirror = edge*(1.19-.57*t);
	vec2 ripple = p + vec2(1.3*stone.b-.65,ridge.r-.5) + drop*vec2(5.,.83);
	vec3 pool_light = footprint(west,ripple,stone.r)+footprint(east,ripple,stone.r);
	vec3 lights = reflection(west,x,t,mirror)+reflection(east,x,t,mirror);
	// The swinging lantern follows the wet facets down to the paving.
	float fall = smoothstep(443.,662.,lantern.y);
	float d = x-lantern.x-10.*t;
	float flame = 1.61*pool(d/11.)+.64*pool(d/39.);
	lights += mirror*lantern.z*vec3(1.,.46,.087)*flame*(.81+.48*fall);
	pool_light += lantern.z*vec3(.76,.25,.045)*fall*pool(d/64.)*pool((p.y-683.)/9.);
	float door = .58*pool((x-1491.+116.*t)/62.)+.73*pool((x-1432.+124.*t)/24.);
	float gold = .31*pool((x-24.)/24.) + door;
	vec3 amber = vec3(1.,.42,.083);
	lights += mirror*(amber*gold*1.39 + vec3(.31,.58,1.35)*(.15+.72*pool((x-701.)/48.)));
	float shade = (.29+.23*wet.g)*plane;
	vec3 pavement = vec3(.014,.021,.095) + .066*vec3(.4,.6,1.)*island;
	float curb = pool((p.y-726.+.36*ridge.b)*1.92);
	lights += vec3(.18,.34,.68)*pool((p.y-717.)*1.5)*stone.g;
	COLOR = vec4(shade*pavement+plane*lights+curb*ridge.r*vec3(.29,.41,.91)+pool_light,shade);
}
