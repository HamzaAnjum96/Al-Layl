shader_type canvas_item;
render_mode unshaded;

uniform float clock;
uniform float breeze;
uniform float lamp = 1.;
uniform float vent = 1.;
uniform float drained;
uniform bool serving = false;
uniform vec2 rim_light = vec2(1.);
uniform vec2 age = vec2(0.);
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

vec4 stockpot() {
	// Narrow near the stockpot. Two columns shear against one another,
	// bending left as the draft from the exhaust weakens.
	float h = -local.y/91.;
	float warm = smoothstep(0., .85, h);
	float available = 1. - smoothstep(h*1.8, h*1.8+.53, drained);
	// Steam accelerates out of the lip then slows and rolls as it rises.
	// The outer puff travels with the draught, the inner core rises faster.
	float phase = h*(2.7+h*1.65)-clock*1.38;
	float lean = warm*(12.*vent+30.*breeze+7.4*sin(phase*1.87));
	float x = local.x - lean;
	float w = 8.6+18.5*warm;
	if(abs(x)>w*1.85 || available<=.001) discard;
	vec2 p = vec2(x/w,phase);
	vec2 swirl = vec2(gas(p*1.36),gas(p*1.31+11.3))-.5;
	p += (.73+warm)*swirl;
	float curl = gas(p*2.5+vec2(clock*.13,0.));
	float fine = gas(p*5.8+swirl.yx*1.15);
	float bend = sin(phase*3.3+clock*.28);
	float band = p.x+.52*(curl-.5)+.26*(fine-.5);
	float edge = 1.-smoothstep(.07,1.16,abs(band));
	float wall = .32+.20*bend+.26*curl;
	float threads = 1.-smoothstep(.02,.21,abs(abs(band+.19*swirl.x)-wall));
	float veil = .39*edge*(.13+.94*curl+.54*fine);
	float volume = veil+.26*threads*(.23+.9*curl);
	// A tighter, cooler stream catches the glint on the left-hand rim.
	float ribbon = x/w+.43+.31*sin(phase*2.2-clock*.56)+.24*swirl.x;
	volume += .22*(1.-smoothstep(.02,.39,abs(ribbon)))*(1.-warm);
	float beam = smoothstep(.07,.34,h)*(1.-smoothstep(.43,.69,h));
	float density = available*smoothstep(.0,.048,h)*(1.-smoothstep(.25,1.,h));
	vec3 silk = mix(vec3(.27,.38,.59),vec3(1.,.82,.66),lamp);
	vec3 colour = silk+lamp*vec3(.12,.183,.204)*(.54*threads+fine*.56+beam*.72);
	density *= (1.-smoothstep(1.47,1.85,abs(x)/w))*(1.-smoothstep(47.,59.,abs(local.x)));
	return vec4(colour,density*volume);
}

// The two smaller, freshly served portions share one pass. A thin ribbon
// rolls up from each bowl. After a hit the last curl detaches and disperses.
vec4 noodle_steam() {
	bool left = local.x < 1150.;
	float power = left ? rim_light.x : rim_light.y;
	float h = (694.-local.y)/31.;
	float x = local.x - (left ? 1055. : 1262.);
	float t = clock*(left ? 2.5 : 2.2) + (left ? .9 : 5.1);
	float wave = sin(10.*h-t);
	float line = x + h*(breeze*4. + 3.4*wave + 1.2*sin(t*1.3));
	float density = 1.-smoothstep(.18,1.,h);
	float since = left ? age.x : age.y;
	density *= smoothstep(since*1.46,since*1.46+.12,h);
	float rim = 1.-smoothstep(.18,.9+h,abs(line+2.1*cos(6.*h-t)));
	float mist = 1.-smoothstep(.4,4.8+2.*h,abs(line));
	vec3 ivory = mix(vec3(.35,.31,.49),vec3(1.,.90,.73),power);
	float drift = line - 2.3*cos(9.*h-.83*t);
	float curl = 1.-smoothstep(.04,.75+.9*h,abs(drift));
	return vec4(ivory,(.18*mist+.29*rim+.14*curl)*density*(.34+.66*power));
}

void fragment() {
	if (serving) {
		COLOR = noodle_steam();
	} else {
		COLOR = stockpot();
	}
}
