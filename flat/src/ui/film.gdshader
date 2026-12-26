shader_type canvas_item;
render_mode unshaded, blend_mul;
// Paper grain over the finished picture. It is pinned to the scene and keeps
// its size on the screen, so zooming never blows a fibre up into a worm.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec4 view;      // stage point at the top left, stage units across and down
uniform float zoom = 1.;
uniform float depth = .118;

void fragment() {
	vec2 at = view.xy + UV * view.zw;
	float octave = log2(max(zoom, .01));
	float low = floor(octave + .001);
	float t = smoothstep(.25, .75, octave - low);
	float a = texture(grain, at * exp2(low) / 512.).r;
	float b = texture(grain, at * exp2(low + 1.) / 512.).r;
	float g = mix(a, b, t) - .5;
	COLOR = vec4(vec3(min(1., 1. - .034 + g * depth * 2.)), 1.);
}
