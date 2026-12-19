shader_type canvas_item;
render_mode unshaded;

uniform float clock;
uniform vec3 draft;
uniform float steam;
uniform float lamp;
uniform float flash;
uniform vec2 grate;
uniform vec4 express;
uniform sampler2D grit : filter_linear, repeat_enable;
#include "res://missions/new_york/asphalt.gdshaderinc"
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
	// Past the near lip of the grate, fold the vapour down into the
	// puddle. The small reflected patch uses the road's actual wave.
	vec2 at = pos;
	bool reflected = pos.y > 4.;
	float shine = 1.;
	if (reflected) {
		vec2 p = grate + pos;
		vec3 bed, mortar;
		float rut, water;
		float rough = texture(grit,p/vec2(2070.,458.)).b;
		float wet = road_water(p,rough,bed,mortar,rut,water);
		vec3 rip, sliver;
		float facet, nick, ridge, lip, wake;
		vec2 bend = road_wave(p, clock, mortar, wet, rip, sliver, facet, nick, ridge, lip, wake);
		shine = smoothstep(5.,12.,pos.y)*(1.-smoothstep(28.,58.,pos.y));
		shine *= (.28+.53*wet)*(.75+.72*ridge+.37*nick)*(1.-.68*facet);
		shine *= 1.-smoothstep(32.,47.,abs(pos.x));
		at.x += bend.x;
		at.y = -(pos.y-5.+bend.y)*2.8;
	}
	float y = -at.y;
	float h = y / (158. + 128.*steam);
	if(h > 1.) discard;
	float age = y / (1. + steam*.81);
	float root = 1. - smoothstep(.0,17.,age);
	float spread = smoothstep(0.,.9,h);
	float carry = mix(mix(draft.x,draft.y,h),mix(draft.y,draft.z,h),h);
	float wind = h*(18.+61.*carry+7.*sin(clock*.81-h*5.1));
	float w = 13.+(12.+14.*carry)*spread+10.*steam;
	float x = at.x + wind + smoothstep(0.,31.,age)*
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
	// Thin, luminous edges break up as the curls mix with the rain.
	// Reuse the density octaves for the pearly scattering on each lobe.
	float scatter = smoothstep(.23,.8,.65*eddy+.35*fray);
	float rim = (1.-smoothstep(.05,.41,abs(u-.69)))*(.23+.91*scatter);
	float silk = (1.-smoothstep(.02,.32,abs(strand)))*(1.-.71*scatter);
	float density = cloud*fog*(.75+.14*scatter) + (silk*.31 + rim*.37)*fog;

	// Individual ribbons peel from the grate, then coalesce.
	float slot = abs(fract((at.x - y*.25)/6.)-.5);
	density = mix(density, (.27+.63*(1.-smoothstep(.04,.37,slot)))*
		(1.-smoothstep(6.,27.,abs(at.x))),root);
	density *= smoothstep(-3.,4.,y)*(1.-smoothstep(.21,1.,h));
	vec3 moon = vec3(.43,.56,.88)+flash*vec3(.35,.32,.24);
	vec3 gold = vec3(1.,.69,.47);
	vec3 tint = mix(moon,gold,lamp*(.14+.57*root+.34*cloud+.16*silk));
	tint += vec3(.41,.35,.25)*(silk*.54+rim*.69+.49*billow+.18*scatter);
	// Light from the train crosses the suspended water, including the
	// shadow beneath the cars. Each end marker has its own live switch.
	if (express.y > express.x) {
		float along = at.x - .27*y - express.x;
		float to_tail = express.y - at.x + .17*y;
		float cover = smoothstep(-24.,67.,along)*smoothstep(-9.,52.,to_tail);
		float row = abs(mod(along,440.)-220.);
		float windows = cover*(1.-smoothstep(92.,208.,row));
		float beam = express.z*(1.-smoothstep(14.,165.,abs(along+49.)));
		float tail = express.w*(1.-smoothstep(4.,111.,abs(to_tail-8.)));
		// The track interrupts the high skylight. Keep blue on the
		// far curls as the warm shaft passes.
		float scatter_edge = .17+.57*rim+.18*cloud+.36*silk+.19*fray;
		float rake = 1.-smoothstep(14.,48.,abs(y-72.+.44*at.x));
		beam *= .21+.79*rake;
		tint *= 1.-cover*vec3(.25,.21,.16);
		tint *= 1.-vec3(.04,.23,.57)*beam-vec3(.0,.19,.38)*tail;
		tint += scatter_edge*(.33*windows*gold + vec3(.91,.39,.03)*beam);
		tint += vec3(.83,.084,.018)*tail*scatter_edge;
		density *= 1.+.23*beam+.12*tail;
	}
	// The fan coasts down after a power cut. Preserve the node opacity
	// when replacing the default canvas colour with the lit plume.
	COLOR = vec4(tint,shine*COLOR.a*clamp(density*(.96+steam*.59),0.,.84));
}
