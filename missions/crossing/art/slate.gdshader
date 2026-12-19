shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform sampler2D grit : repeat_enable, filter_linear;
uniform float seconds;
uniform float drift;
uniform vec3 jars;
uniform vec4 west;
uniform vec4 east;
uniform vec3 hit;
uniform vec3 prior;
varying vec2 world;

void vertex() { world = VERTEX; }

float pool(float d) {
	return 1./(1.+d*d);
}

vec3 reflection(vec4 beam, float x, float t, float chop) {
	// The incandescent core travels over a wider, dimmer reflected shaft.
	float d = x - beam.x - beam.y*t*.073;
	float rim = .42*pool(d/82.)+.50*pool(d/40.) + 1.36*pool(d/13.);
	float flare = pool(d/61.)*pool((t-.19)/.053);
	vec3 tint = mix(vec3(1.,.83,.35),vec3(1.,.16,.045),beam.w);
	return beam.z*(tint*rim*chop+vec3(1.,.91,.59)*.38*flare);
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
	float plane = smoothstep(676.,688.,p.y)*(1.-smoothstep(717.,724.,p.y));
	vec3 stone = texture(grit,p*vec2(.00135,.0048)).rgb;
	vec3 wet = texture(grit,p*vec2(.00014,.00131)).rgb;
	vec3 ridge = texture(grit,p*vec2(.00052,.0113)-vec2(drift*.00088,seconds*.0024)).rgb;
	float drop = wave(hit,p)+wave(prior,p);
	float x = p.x + (ridge.g-.5)*22.*t + (stone.g-.5)*3.2 + 17.*drop;
	float island = smoothstep(.17,.62,.49*wet.r+.22*stone.b+.29*ridge.g);
	float edge = (.065+.79*pow(ridge.r,2.)+.31*abs(drop))*(.32+.68*island);
	float mirror = edge*(1.1-.52*t);
	vec3 lights = reflection(west,x,t,mirror)+reflection(east,x,t,mirror);
	float door = .58*pool((x-1491.+116.*t)/62.)+.73*pool((x-1432.+124.*t)/24.);
	float gold = .31*pool((x-24.)/24.) + door;
	vec3 amber = vec3(1.,.42,.083);
	lights += mirror*(amber*gold*1.39 + vec3(.31,.58,1.35)*(.15+.72*pool((x-701.)/48.)));
	// Warm bands reflected from the intact shoulders of the three jars.
	vec3 pottery = (vec3(x)-vec3(225.,826.,1348.))/vec3(21.,34.,23.);
	float jar = dot(jars,vec3(1.)-smoothstep(vec3(.67),vec3(1.18),abs(pottery)));
	lights *= 1.-.85*jar;
	lights += jar*amber*mirror*.47*pool((t-.36)*9.);
	float shade = (.29+.23*wet.g+.28*jar)*plane;
	vec3 pavement = vec3(.014,.021,.095) + .066*vec3(.4,.6,1.)*island;
	float curb = pool((p.y-726.+.36*ridge.b)*1.92);
	lights += vec3(.18,.34,.68)*pool((p.y-717.)*1.5)*stone.g;
	COLOR = vec4(shade*pavement+plane*lights+curb*ridge.r*vec3(.29,.41,.91),shade);
}
