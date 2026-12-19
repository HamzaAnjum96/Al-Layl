shader_type canvas_item;
render_mode unshaded, blend_add;
// Only three rectangles are drawn, over the kettle, stage and portholes.
// This is behind the actors, and stays visible through a broken window.
uniform float clock;
uniform vec3 sources;
uniform vec3 spots = vec3(1.);
uniform vec3 paper;
uniform vec3 tubes;
uniform vec2 drift;
uniform vec2 beam;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

float hash21(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031,.103,.0973));
	q += dot(q,q.yzx + 31.32);
	return fract((q.x + q.y) * q.z);
}

float shaft(float offset, float radius, float depth) {
	float v = abs(offset) / radius;
	float penumbra = 1. - smoothstep(.57,1.2,v);
	float scatter = 1. - smoothstep(.0,2.8,v);
	return (.74*penumbra+.26*scatter)*(1.-.48*depth);
}

// Fine dust drifts upwards through the light. Vary the speed by column
// and fade the individual motes so a paused or reduced scene stays still.
float dust(vec2 p) {
	p.y += clock * (2. + hash21(vec2(floor(p.x / 13.),4.))*6.);
	vec2 cell = floor(p / 13.);
	float h = hash21(cell);
	vec2 centre = .24 + .51*vec2(h,hash21(cell.yx+113.));
	centre.x += .14*sin(h*192.+clock*.93);
	vec2 d = (fract(p/13.)-centre)*13.;
	float glint = 1.-smoothstep(.009,.99,dot(d,d));
	return glint*smoothstep(.19,.85,sin(h*87.+clock*.79));
}

// Seen through the shoji, vapour turns from amber to silver as it rises.
vec3 kettle() {
	vec2 p = vec2(at.x - 1286., 152.-at.y);
	float h = clamp(p.y / 40.,0.,1.);
	float curl = sin(p.y*.24-clock*1.76)+.41*sin(p.y*.51-clock*2.08);
	float path = p.x + 7.*h + (1.1+7.*h)*curl;
	float thickness = 1.1 + 3.1*h;
	float steam = 1.-smoothstep(0.,thickness,abs(path));
	steam += .37*(1.-smoothstep(.0,thickness*.56,abs(path-3.*sin(7.*h))));
	float light = mix(paper.y,paper.z,smoothstep(1248.,1422.,at.x));
	steam *= smoothstep(-.5,1.4,p.y)*(1.-smoothstep(.13,1.,h));
	return vec3(.33,.31,.34)*steam*(.15+.85*light);
}

// Convex portholes pick up each fluorescent strip on a different arc.
// The sheen is fixed to the glass, the load turns behind it.
vec3 enamel() {
	float centre = 974.+floor((at.x-954.)/41.)*41.;
	vec2 d = (at-vec2(centre,507.))/13.;
	float r = dot(d,d);
	if (r > 1.84) return vec3(0.);
	vec2 offsets = (vec2(1001.,1220.)-centre)/149.;
	vec2 lamp = tubes.xy*(1.-smoothstep(vec2(.35),vec2(1.25),abs(offsets)));
	vec2 along = abs(d.x - .43*offsets - .17*drift.x);
	float shape = d.y+.78-.45*d.x*d.x;
	float band = 1.-smoothstep(.015,.11,abs(shape));
	float strips = dot(lamp,1.-smoothstep(vec2(.22), vec2(.34), along));
	float chrome = smoothstep(1.21,1.35,r)*(1.-smoothstep(1.47,1.82,r));
	vec2 dip = abs(d.x+.44*d.y-.43*offsets);
	float glints = dot(lamp,1.-smoothstep(vec2(.0),vec2(.28),dip));
	float flare = beam.y*(1.-smoothstep(.0,93.,abs(centre-beam.x)));
	float flash = 1.-smoothstep(.02,.12,abs(d.x+.45*d.y+.34));
	return vec3(.48,.87,.91)*(.73*band*strips+.41*chrome*glints)
		+ vec3(.78,.52,.29)*flare*flash*(.31+.64*chrome);
}

vec3 stage() {
	float y = clamp((at.y-266.)/100.,0.,1.);
	float x = at.x + (at.y-266.)*(.52+.048*sin(.46*clock));
	float curtain = smoothstep(1145.,1174.,at.x)*(1.-smoothstep(1469.,1495.,at.x));
	vec3 gap = abs(at.x-sources);
	vec3 lens = 1.-smoothstep(vec3(2.6),vec3(5.1),gap);
	float white = dot(spots,lens)*(1.-smoothstep(.44,1.86,abs(at.y-267.)));
	float flare = dot(spots,1.-smoothstep(vec3(0.),vec3(21.),gap));
	float cover = 1.-smoothstep(.2,1.2,abs(at.y-267.));
	float gate = curtain*smoothstep(265.,270.,at.y)*(1.-smoothstep(340.,367.,at.y));
	vec3 cone = vec3(shaft(x-sources.x,6.+20.*y,y),shaft(x-sources.y,6.+15.*y,y),shaft(x-sources.z,4.+9.*y,y));
	float key = dot(spots,cone);
	float air = .86 + .11*sin(at.y*.11+at.x*.05-clock*.49) + .03*sin(x*.27+clock*.73);
	vec3 colour = vec3(.47,.204,.148)*key*gate*air;
	colour += vec3(1.,.82,.55)*white + vec3(.39,.15,.078)*flare*(cover+.75*(1.-smoothstep(.1,12.,abs(at.y-267.))));
	float dots = dust(at)*gate*(dot(spots,vec3(.04)) + key*.88);
	colour += vec3(1.,.77,.42)*dots;
	// Three narrow pools move across the lacquer as the lamps pivot.
	// Reflections fragment at the seams between the stage boards.
	if(at.y>364.) {
		float stripe = abs(fract((at.x-.13*(at.y-373.))/16.)-.5);
		float lip = smoothstep(.44,.5,stripe);
		float spread = abs(at.y-373.);
		float floor_light = 1.-smoothstep(2.,8.,spread);
		float sliver = 1.-smoothstep(.22,.82,spread);
		colour += vec3(.89,.45,.21)*key*curtain*(floor_light*(.27+.41*lip)+.19*sliver);
	}
	return colour;
}

void fragment() {
	vec3 colour;
	if(at.y<220.) colour=kettle();
	else if(at.y<410.) colour=stage();
	else colour=enamel();
	COLOR=vec4(colour,1.);
}
