shader_type canvas_item;
render_mode unshaded;

// Project the pier lantern along the sweep of the raked windows. Both
// the glass and the slim cooler strip of lacquer inherit its motion.
uniform vec2 pier = vec2(-1000., 0.);

void fragment() {
	vec2 p = UV * vec2(365., 130.) - vec2(4., 134.);
	float u = p.x - pier.x;
	float shoulder = p.y + 72. + (p.x-114.) * .054;
	float pane = abs(u + (p.y + 100.) * .63);
	float stripe = 1. - smoothstep(3., 12., pane);
	float edge = 1. - smoothstep(.6, 2., abs(pane - 11.));
	float glass = smoothstep(-122., -116., p.y) * (1.-smoothstep(-88., -83., p.y));
	float coat = (1.-smoothstep(0., 64., abs(u + shoulder * .55))) *
			(1.-smoothstep(1., 9., abs(shoulder)));
	float chrome = (1.-smoothstep(.2, 2., abs(shoulder + 10.))) *
			(1.-smoothstep(0., 27., abs(u)));
	float strength = smoothstep(65., 106., p.x) * (1.-smoothstep(240., 305., p.x)) * pier.y;
	COLOR.rgb += strength * vec3(1.,.56,.23) *
			(.28*chrome + .17*coat + (.34*stripe + .19*edge)*glass);
}
