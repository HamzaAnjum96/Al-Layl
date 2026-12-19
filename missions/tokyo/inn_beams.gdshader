shader_type canvas_item;
render_mode unshaded, blend_add;
// The light is in the air behind the performers. Only the narrow strip
// under the lighting bar is drawn. A broken window leaves this layer intact.
uniform float clock;
uniform vec3 sources;
uniform vec3 spots = vec3(1.);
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

void fragment() {
	float y = clamp((at.y-266.)/100.,0.,1.);
	float x = at.x + (at.y-266.)*(.52+.048*sin(.46*clock));
	float curtain = smoothstep(1145.,1174.,at.x)*(1.-smoothstep(1469.,1495.,at.x));
	float gate = curtain*smoothstep(263.,269.,at.y)*(1.-smoothstep(349.,368.,at.y));
	float fill = shaft(x-sources.x,6.+20.*y,y)*.73;
	float key = shaft(x-sources.y,6.+15.*y,y);
	float rim = shaft(x-sources.z,4.+9.*y,y)*.88;
	float beam = dot(spots,vec3(fill,key,rim))*gate;
	float air = .86 + .11*sin(at.y*.11+at.x*.05-clock*.49) + .03*sin(x*.27+clock*.73);
	vec3 colour = vec3(.391,.173,.143)*beam*air;
	float dots = dust(at)*gate*(dot(spots,vec3(.04)) + beam*.76);
	colour += vec3(1.,.77,.42)*dots;
	COLOR = vec4(colour,1.);
}
