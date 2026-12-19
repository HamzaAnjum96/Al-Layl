shader_type canvas_item;
render_mode unshaded;

uniform float clock;
uniform float breeze;
uniform float lamp = 1.;
uniform float vent = 1.;
uniform float drained;
varying vec2 local;

void vertex() {
	local = VERTEX;
}

float hash(vec2 p) {
	vec3 v = fract(p.xyx*vec3(.1012,.1133,.1057));
	v += dot(v, v.yzx + 37.38);
	return fract((v.x + v.z)*v.y);
}

float gas(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f *= f*(3.-2.*f);
	return mix(mix(hash(cell),hash(cell+vec2(1.,0.)),f.x),
		mix(hash(cell+vec2(0.,1.)),hash(cell+vec2(1.,1.)),f.x),f.y);
}

void fragment() {
	// Narrow near the stockpot. Two columns shear against one another,
	// bending left as the draft from the exhaust weakens.
	float h = -local.y/91.;
	float warm = smoothstep(0., .85, h);
	float available = 1. - smoothstep(h*1.8, h*1.8+.53, drained);
	float lean = warm*(12.*vent+30.*breeze+6.*sin(2.1*clock-h*6.));
	float x = local.x - lean;
	float w = 10.+18.*warm;
	if(abs(x)>w*1.85 || available<=.001) discard;
	vec2 p = vec2(x/w, h*4.5-clock*1.72);
	vec2 swirl = vec2(gas(p*1.75),gas(p*1.34+11.3))-.5;
	p += (.61+warm)*swirl;
	float curl = gas(p*2.4+vec2(clock*.13,0.));
	float fine = gas(p*6.6+swirl.yx*1.15);
	float mist = gas(p*13.2+vec2(clock*.4,swirl.y)+curl*1.5);
	float warp = .66*(curl-.5) + .32*(fine-.5) + .15*(mist-.5);
	float band = p.x + warp;
	float edge = 1. - smoothstep(.18,1.32,abs(band));
	float veil = .43*edge*(.26+.77*curl+.46*fine);
	float threads = 1. - smoothstep(.04,.29,abs(abs(band+.19*swirl.x)-.41));
	float volume = veil*(.64+.63*mist) + .19*threads*(.45+.47*curl);
	// The brightest steam crosses the downlights just above the cook.
	float beam = smoothstep(.07,.34,h)*(1.-smoothstep(.43,.69,h));
	volume += .26*beam*edge*mist*lamp;
	float density = available*smoothstep(.0,.056,h)*(1.-smoothstep(.26,1.,h));
	vec3 silk = mix(vec3(.24,.32,.54),vec3(1.,.86,.72),lamp);
	vec3 colour = silk+lamp*vec3(.16,.145,.14)*(.62*threads+fine*.64+beam*.64);
	density *= (1.-smoothstep(1.47,1.85,abs(x)/w))*(1.-smoothstep(47.,59.,abs(local.x)));
	COLOR = vec4(colour,density*volume);
}
