shader_type canvas_item;
render_mode unshaded;

uniform float clock;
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
	// drifting towards the exhaust on the right while the fan runs.
	float h = -local.y/91.;
	float warm = smoothstep(0., .85, h);
	float available = 1. - smoothstep(h*1.8, h*1.8+.53, drained);
	float lean = warm*(18.*vent-12.+8.*sin(2.1*clock-h*6.));
	float x = local.x - lean;
	float w = 10.+22.*warm;
	if(abs(x)>w*1.85 || available<=.001) discard;
	vec2 p = vec2(x/w, h*4.5-clock*1.72);
	vec2 swirl = vec2(gas(p*1.75),gas(p*1.34+11.3))-.5;
	p += (.61+warm)*swirl;
	float curl = gas(p*2.4+vec2(clock*.13,0.));
	float fine = gas(p*6.6+swirl.yx*1.15);
	float warp = .48*(curl-.5) + .23*(fine-.5);
	float band = p.x + warp;
	float edge = 1. - smoothstep(.18,1.32,abs(band));
	float veil = .47*edge*(.32+.82*curl+.42*fine);
	float threads = 1. - smoothstep(.04,.29,abs(abs(band+.19*swirl.x)-.41));
	float volume = veil + .36*threads*(.51+.48*curl);
	float density = available*smoothstep(.0,.056,h)*(1.-smoothstep(.26,1.,h));
	vec3 silk = mix(vec3(.57,.56,.71),vec3(1.,.87,.67),lamp);
	vec3 colour = silk+vec3(.18,.15,.095)*(threads+fine*.6);
	COLOR = vec4(colour,density*volume);
}
