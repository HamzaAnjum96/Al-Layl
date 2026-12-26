shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Prints the finished picture on paper. The paper's crinkle and the brush's
// drift of tone are pinned to the scene but keep their size on the screen, so
// the scope never blows them up. Outside the scope's circle it goes dark.
uniform sampler2D scene : filter_linear, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec4 view = vec4(0., 0., 1600., 900.);   // stage point at the top left, stage units across and down
uniform float zoom = 1.;
uniform vec2 canvas = vec2(1600., 900.);
uniform vec4 scope = vec4(800., 450., 617., 0.); // centre and radius on the canvas, how far it is raised
uniform float rich = .06;
uniform float tooth = .085;
uniform float blot = .055;

void fragment() {
	vec2 at = view.xy + UV * view.zw;
	float octave = log2(max(zoom, .01));
	float low = floor(octave + .001);
	vec2 g = mix(texture(grain, at * exp2(low) / 1024.).rg, texture(grain, at * exp2(low + 1.) / 1024.).rg, smoothstep(.3, .7, octave - low)) * 2. - 1.;
	vec3 c = texture(scene, UV).rgb;
	// Near white there's no room left above the paint.
	float full = smoothstep(.72, 1., max(c.r, max(c.g, c.b)));
	float mark = g.x * tooth + g.y * blot;
	mark *= mix(1., .55, full);
	c *= 1. + mark;
	// Through the scope the paint is richer, the way a good lens shows it.
	float grey = dot(c, vec3(.30, .55, .15));
	c = max(vec3(0.), mix(vec3(grey), c, 1. + rich));
	if (scope.w > 0.) {
		float far = length(UV * canvas - scope.xy) - scope.z;
		float edge = fwidth(far);
		vec3 night = c * vec3(.13, .13, .20) + vec3(.008, .010, .035);
		c = mix(c, night, smoothstep(-edge, edge, far) * scope.w);
		// The ring itself.
		float ring = 1. - smoothstep(0., edge * 1.5, abs(far - 3.5) - 3.5);
		c = mix(c, vec3(.012, .012, .035), ring * scope.w);
	}
	COLOR = vec4(c, 1.);
}
