shader_type canvas_item;
render_mode unshaded, blend_disabled;

// All colours in the painted scene use the same sRGB palette as the vector art.
uniform float seconds = 0.;
uniform vec2 sun_center = vec2(423.,250.);
uniform float horizon = 500.;
varying vec2 plane;

void vertex() {
	plane = VERTEX;
}

float haze(vec2 p) { return exp(-dot(p,p)); }

vec3 sky(vec2 p) {
	vec2 d = p-sun_center;
	float y = p.y - 0.037*d.x;
	vec3 c = mix(vec3(.083,.071,.251),vec3(.507,.13,.32),smoothstep(-73.,214.,y));
	c = mix(c,vec3(.951,.23,.193),smoothstep(67.,295.,y));
	c = mix(c,vec3(1.,.619,.303),smoothstep(230.,490.,y));
	c += vec3(.364,.103,.041)*haze(d/vec2(472.,250.));
	c += vec3(.27,.167,.026)*haze(d/vec2(200.,174.));
	c = mix(c,vec3(1.,.82,.46),.28*haze(d/vec2(152.,204.)));
	float sun = 1.-smoothstep(104.58,105.42,length(d));
	vec3 disc = mix(vec3(1.,.666,.256),vec3(1.,.897,.496),smoothstep(-117.,104.,d.y));
	return mix(c,disc,sun);
}

float seed(float x) { return fract(fract(x*.1031)*(x+19.591)*7.317); }

// Oar-length shards across the sun's path. Each band gets an independent
// current, tilt, and phase, with sharper, shorter facets near the horizon.
vec2 ripple(vec2 p, float t) {
	float j = floor(p.y);
	float a = seed(j+68.);
	float b = seed(j+17.);
	float z = p.x/(.7+b*.63)+a*7.31 + .143*sin(t+a*11.);
	float i = floor(z);
	float s = seed(j*15.1+i);
	float v = fract(p.y)-.5;
	float u = fract(z)-.5;
	float blade = abs(u)*(.77+.27*b) + abs(v+u*(a-.5)*1.18)*(.67+.64*s);
	float peak = .358+.072*sin(t*1.363+s*38.+i);
	return vec2(1.-smoothstep(peak-.04,peak,blade),s);
}

vec3 sea(vec2 p) {
	float depth = max(0.,p.y-horizon);
	float t = seconds*.876;
	float x = p.x-sun_center.x;
	float u = x+.14*depth+sin(depth*.387+t)*21.+sin(.077*depth+t*.68)*31.;
	float ray = exp(-abs(u)*.00433);
	vec3 c = mix(vec3(.462,.264,.456),vec3(.15,.149,.337),smoothstep(0.,236.,depth));
	vec3 bronze = mix(vec3(.987,.451,.264),vec3(.904,.193,.242),smoothstep(0.,114.,depth));
	c = mix(c,bronze,ray);
	float scale = .9+depth*.00614;
	float row = log2(1.+.0078*depth);
	vec2 front = ripple(vec2(x/(127.*scale),row*11.1-.235*t),t);
	vec2 back = ripple(vec2(x/(231.*scale),row*21.1-.132*t),t*.547);
	c += (vec3(.184,.074,.062)+ray*.44)*(front.y-.59)*front.x;
	c += vec3(.47,.218,.235)*back.x*(back.y-.49);
	float glow = smoothstep(.476,.918,ray+.157*front.y);
	float glint = glow*front.x;
	glint = max(glint,smoothstep(.786,.97,ray+.121*back.y)*back.x);
	vec3 gold = mix(vec3(1.,.558,.143),vec3(1.,.931,.609),glow*glow);
	float quayside = exp(-abs(u-351.)*.012)+exp(-abs(u-529.)*.017);
	c += vec3(.351,.12,.054) * quayside*(.311+front.x*(.15+front.y));
	return mix(c,gold,glint);
}

void fragment() {
	if(plane.y < horizon) {
		COLOR = vec4(sky(plane),1.);
	} else {
		COLOR = vec4(sea(plane),1.);
	}
}
