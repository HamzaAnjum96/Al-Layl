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
uniform vec4 scope = vec4(800., 450., 4000., 0.); // centre and radius on the canvas, and how far the dark outside goes to plain night
uniform vec3 plate = vec3(0.);                   // where a round struck, and whether to cut to flat inks
uniform float rich = .06;
uniform float tooth = .105;
uniform float blot = .095;

// Two or three frames in three flat inks: red paper, black shapes, pale light,
// and long wedges flying out from the hit.
vec3 inks(vec3 c, vec2 from) {
	float light = dot(c, vec3(.34, .50, .16));
	float turn = atan(from.y, from.x) / 6.2831853 * 46.;
	float cell = floor(turn);
	float lot = fract(sin(cell * 91.7) * 4375.5);
	float far = length(from);
	float wedge = step(abs(fract(turn) - .5), (.10 + .30 * lot) * smoothstep(90. + 420. * lot, 1300., far)) * step(.35, lot);
	vec3 red = mix(vec3(.90, .22, .15), vec3(.98, .47, .24), smoothstep(700., 40., far));
	vec3 out_ = mix(red, vec3(1., .93, .78), wedge);
	out_ = mix(out_, vec3(.035, .045, .16), 1. - smoothstep(.17, .185, light));
	return mix(out_, vec3(1., .94, .80), smoothstep(.60, .615, light));
}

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
	if (plate.z > .5) {
		c = inks(texture(scene, UV).rgb, UV * canvas - plate.xy) * (1. + mark);
	}
	float far = length(UV * canvas - scope.xy) - scope.z;
	float edge = fwidth(far);
	vec3 dim = c * vec3(.13, .13, .20) + vec3(.008, .010, .035);
	dim = mix(dim, vec3(.040, .054, .175) * (1. + mark * .9), scope.w * .88);
	c = mix(c, dim, smoothstep(-edge, edge, far));
	// The rim itself.
	c = mix(c, vec3(.012, .012, .035), 1. - smoothstep(0., edge * 1.5, abs(far - 3.5) - 3.5));
	COLOR = vec4(c, 1.);
}
