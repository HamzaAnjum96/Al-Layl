shader_type canvas_item;
render_mode unshaded;

uniform float clock;
uniform float steam;
uniform float lamp;
uniform float flash;
varying vec2 pos;
void vertex() {
	pos = VERTEX;
}

float hash(vec2 p) {
	vec3 h = fract(p.xyx*vec3(.1031, .1030, .0973));
	h += dot(h, h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
float noise2d(vec2 p) {
	vec2 a = floor(p), f = fract(p);
	f = f*f*(3.-2.*f);
	return mix(mix(hash(a), hash(a+vec2(1.,0.)), f.x),
		mix(hash(a+vec2(0.,1.)), hash(a+vec2(1.,1.)), f.x), f.y);
}

// The ribbon rolls about a chain of drifting eddies. Stagger the centres
// left and right so their curls alternate. Keep the stir zero at the seam
// between eddies and at the slots, where the steam is still under pressure.
vec2 stir(vec2 p, float rise) {
	float band = floor(p.y);
	vec2 d = fract(p)-.5;
	d.x = p.x - .23*sin(band*2.61);
	float a = sin(band*2.61)*rise*(1.-smoothstep(.04,.5,length(d)));
	float c = cos(a), s = sin(a);
	return p + mat2(vec2(c-1.,s),vec2(-s,c-1.))*d;
}

void fragment() {
	float y = -pos.y;
	float h = y / (158. + 128.*steam);
	if(h > 1.) discard;
	float age = y / (1. + steam*.81);
	float root = 1. - smoothstep(.0,17.,age);
	float spread = smoothstep(0.,.9,h);
	float wind = h*(38.+19.*sin(clock*.81-h*5.1));
	float w = 13.+18.*spread+10.*steam;
	float x = pos.x + wind + smoothstep(0.,31.,age)*
		(8.*sin(clock*2.43-age*.096) + 6.*sin(clock*1.4-h*8.));
	if(abs(x) > w*2.25) discard;

	vec2 rising = vec2(x*.023, age*.022-clock*1.04);
	vec2 p = stir(rising, smoothstep(2.,44.,age)*2.7);
	float billow = noise2d(p*2.1);
	float eddy = noise2d(p.yx*4.9 + vec2(.51*billow,.22*clock));
	float fray = noise2d(p*9.35 + eddy*.57);
	float bend = (billow-.5)*1.16 + (eddy-.5)*.52 + (fray-.5)*.17;
	float u = (x+(p.x-rising.x)*40.)/w + bend;
	float cloud = 1.-smoothstep(.36,1.51,abs(u));
	float fog = .15+.52*billow+.35*eddy+.12*fray;
	float strand = u + bend*.48 + .27;
	float rim = 1.-smoothstep(.06,.24,abs(u-.69));
	float silk = 1.-smoothstep(.02,.19,abs(strand));
	float density = cloud*fog*.78 + (silk*.32 + rim*.4)*fog;

	// Individual ribbons peel from the grate, then coalesce.
	float slot = abs(fract((pos.x - y*.25)/6.)-.5);
	density = mix(density, (.27+.63*(1.-smoothstep(.04,.37,slot)))*
		(1.-smoothstep(6.,27.,abs(pos.x))),root);
	density *= smoothstep(-3.,4.,y)*(1.-smoothstep(.21,1.,h));
	vec3 moon = vec3(.49,.67,.98)+flash*vec3(.35,.32,.24);
	vec3 gold = vec3(1.,.69,.47);
	vec3 tint = mix(moon,gold,lamp*(.23+.71*root+.2*cloud));
	tint += vec3(.41,.31,.19)*(silk*.65+rim*.92+.41*billow);
	// The fan coasts down after a power cut. Preserve the node opacity
	// when replacing the default canvas colour with the lit plume.
	COLOR = vec4(tint,COLOR.a*clamp(density*(.96+steam*.59),0.,.84));
}
