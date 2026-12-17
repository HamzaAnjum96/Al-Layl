shader_type canvas_item;
render_mode unshaded;

// Vapor lifts from the slots in the drain. Sample the eddies in a
// rising coordinate frame so pausing the scene holds every curl still.
uniform float clock;
uniform float steam;
uniform float drift;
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
	return mix(mix(hash(a),hash(a+vec2(1.,0.)),f.x),
			mix(hash(a+vec2(0.,1.)),hash(a+vec2(1.,1.)),f.x),f.y);
}
void fragment() {
	float y = -pos.y;
	float h = y / (135. + 151.*steam);
	if(h>1.) discard;
	float wind = h*(17.+11.5*sin(clock*.89-h*5.1));
	float width = 15. + 24.*h + 15.*steam;
	float x = pos.x+wind-drift*h;
	float age = y/(1.+2.*steam);
	vec2 lift = vec2(x*.048 + .31*sin(age*.093-clock*2.3),age*.046-clock*1.86);
	float wave = noise2d(lift)*2.-1.;
	float twist = noise2d(lift.yx*2.3+vec2(wave,clock*.56))*2.-1.;
	float filament = noise2d(lift*4.65 + vec2(twist,wave)*.73);
	float curl = .65*wave + .34*twist + .19*(filament-.5);
	float root = 1. - smoothstep(0.,27.,age);
	float slots = 2.*fract((x-.58*y-1.)/6.)-1.;
	float u = (x+12.*curl+8.*sin(clock*2.72-age*.15)*(1.-root))/width;
	float fog = 1.-smoothstep(.24,1.34,abs(u));
	float column = fog * (.31+.29*curl+.22*filament);
	float ribbon = 1.-smoothstep(.02,.36,abs(u+curl*.32+.18));
	float rim = 1.-smoothstep(.02,.28,abs(u-.49-curl*.25));
	float density = column + ribbon*.18 + rim*.22;
	density *= 1.-root*.68*smoothstep(.15,.74,abs(slots));
	density += .19*root*(1.-smoothstep(.2,1.,abs(x*.04)));
	density *= smoothstep(-3.,6.,y) * (1.-smoothstep(.34,1.,h));
	vec3 moon = vec3(.49,.64,.96)+flash*vec3(.35,.32,.24);
	vec3 gold = vec3(1.,.75,.49);
	vec3 tint = mix(moon,gold,lamp*(.32+.58*root));
	tint += vec3(.22,.17,.13)*(filament+rim*.53);
	COLOR = vec4(tint,clamp(density*(.87+steam*.72),0.,.87));
}
