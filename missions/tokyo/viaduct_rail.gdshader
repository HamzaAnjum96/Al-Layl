shader_type canvas_item;
render_mode unshaded;
uniform float clock;
uniform vec2 pair;
varying vec2 point;

float strip(float a, float half_width, float edge) {
	return 1.-smoothstep(half_width-edge,half_width+edge,abs(a));
}

#include "res://missions/tokyo/carriage.gdshaderinc"

void vertex() {
	point = VERTEX;
}

void fragment() {
	// Warm panes and the two lenses skim the crown of the handrail,
	// the stanchions and the wet joint on the bridge deck below.
	float x = point.x;
	float y = point.y;
	float top = strip(y-454.45,.73,.52);
	float lip = strip(y-491.58,1.08,.76);
	float seam = strip(y-481.3,.46,.42)+.42*strip(y-507.35,.64,.51);
	float return_x = x-.18*(y-455.)*train.y;
	vec2 car = carriage(return_x,9.);
	vec2 axis = (x-train.x)*train.y-vec2(184.,206.);
	vec2 glow = 1.-smoothstep(vec2(3.),vec2(48.),abs(axis));
	float lamp = dot(pair,glow);
	float post = abs(mod(x-1.+13.,26.)-13.);
	float bevel = strip(post-.75,.36,.22)*strip(y-473.,18.,3.);
	float sheen = .082+.65*top+.52*lip+.21*seam+.29*bevel;
	float wet = .78+.16*sin(x*.59)+.06*sin(x*1.87);
	float block = 1.-smoothstep(485.,554.,x);
	vec3 amber = vec3(1.,.51,.14)*(.65*car.x+.08*car.y);
	vec3 white = vec3(1.,.82,.52)*(.87*lamp*block);
	vec3 light = amber+white;
	COLOR.rgb += light*sheen*wet;
	// Rain traces a short path down each vertical stay. The wet line
	// flashes only on the bevel nearest a passing light.
	float f = floor((x-1.)/26.+.5);
	float drop = fract(f*.317+clock*(.56+.35*fract(f*.593)));
	float run = strip(y-456.-drop*34.,1.7,1.54)*bevel;
	COLOR.rgb += run*(vec3(.20,.32,.55)+light*.51);
}
