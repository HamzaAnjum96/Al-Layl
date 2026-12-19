shader_type canvas_item;
render_mode unshaded;

// Project the pier lantern along the sweep of the raked windows. Both
// the glass and the slim cooler strip of lacquer inherit its motion.
uniform vec2 pier = vec2(-1000., 0.);
uniform vec2 lenses = vec2(1.);

void fragment() {
	vec2 p = UV * vec2(365., 130.) - vec2(4., 134.);
	// The original enamel has gold on every front-facing bevel. When
	// the actual sources go out, let those same edges return moonlight.
	float u = p.x - pier.x;
	float glow = pier.y * (1.-smoothstep(85.,291.,abs(u-32.)));
	float bright = smoothstep(.02,.32,COLOR.r-COLOR.b);
	float trim = 1.-smoothstep(228.,319.,p.x);
	float beam = mix(lenses.x, lenses.y, smoothstep(19.,52.,p.x));
	float apron = (1.-smoothstep(65.,92.,p.x))*(1.-smoothstep(11.,41.,abs(p.y+57.)));
	float warm = min(1.,glow + .50*beam*apron);
	vec3 silver = COLOR.r*vec3(.44,.60,1.);
	COLOR.rgb = mix(COLOR.rgb, silver, .93*bright*trim*(1.-warm));
	// Catch the two pools independently on the grille and bumper.
	float arc = abs(p.y+43.-p.x*.033);
	float spot = min(abs(p.x-14.),abs(p.x-55.));
	COLOR.rgb += vec3(.18,.073,.014)*beam*apron*(1.-smoothstep(0.,19.,spot+2.*arc));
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
