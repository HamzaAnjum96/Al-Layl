shader_type canvas_item;
render_mode unshaded;
uniform float seconds;
uniform float lip;
uniform vec3 view;
uniform sampler2D grit : repeat_enable, filter_linear;
#include "res://missions/crossing/art/runner_ink.gdshaderinc"
uniform sampler2D light_field : filter_linear, repeat_disable;
uniform float floor_y = 690.;
uniform float compression = .27;
uniform float lean = -.046;
varying vec2 at;

void vertex() {
	at = ((MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy - view.xy)*view.z;
}

void fragment() {
	// Undo the mirror's oblique projection to find the actual cloth or
	// glaze in the light field. The paving samples its own coordinates.
	float depth = at.y-floor_y;
	float h = depth/compression;
	vec2 source = vec2(at.x+lean*h,floor_y-h);
	vec3 light = texture(light_field,source/vec2(1600.,900.)).rgb;
	vec2 p = at-vec2(0.,690.);
	vec3 island = texture(grit,vec2(p.x*.0007,p.y*.004)).rgb;
	vec3 edge = texture(grit,vec2(p.x*.0006,p.y*.013)+seconds*vec2(.0005,.003)).rgb;
	float chop = .18+.68*smoothstep(.32,.65,island.r*.37+edge.g*.63);
	// A handful of thin ripples interrupt the sharp paint of the glaze.
	// Keep both the wet grain and the moving wave tied to the slab.
	float crest = sin(at.y*3.46 + 7.*edge.b + .025*at.x - 3.6*seconds);
	chop *= 1.-.43*smoothstep(.60,.97,crest)*smoothstep(2.,12.,depth);
	float mask = 1.-smoothstep(6.,40.,depth);
	mask *= smoothstep(-.8,1.,depth)*(1.-smoothstep(lip-2.,lip,at.x));
	if (TEXTURE_PIXEL_SIZE.x < .001 && forearm.z > 0.) {
		COLOR.rgb = coat_ink(COLOR.rgb, UV/TEXTURE_PIXEL_SIZE/6., source, light);
	}
	vec3 ink = COLOR.rgb*vec3(.46,.48,.57);
	float brightness = dot(COLOR.rgb,vec3(.22,.62,.16));
	ink += light*(.075+.44*brightness)*(.63+.60*edge.b);
	ink += vec3(.008,.016,.051);
	COLOR = vec4(ink*(.69+.41*edge.b),COLOR.a*mask*chop);
}
