shader_type canvas_item;
render_mode unshaded;

// A warped openwork shadow inside the silhouette of a pointed window.
// The projected pattern widens and its penumbra softens with distance.
void fragment() {
	float along = UV.y;
	float width = mix(.28,.44,along);
	float across = (UV.x-.5)/width;
	vec2 cell = vec2(across*1.43,along*2.64);
	vec2 weave = abs(fract(vec2(cell.x+cell.y,cell.x-cell.y))-.5);
	float shade = max(weave.x,weave.y);
	float penumbra = .058 + along*.13;
	float inside = 1.-smoothstep(.30-penumbra,.30+penumbra,shade);
	float crest = smoothstep(.035,.12,along-abs(across)*.12);
	float outline = (1.-smoothstep(.84,1.15,abs(across))) * crest * (1.-smoothstep(.6,.95,along));
	float bright = inside*outline;
	vec3 warm = mix(vec3(.78,.25,.115),vec3(1.,.79,.31),inside);
	float soft = exp2(-1.8*across*across)*sin(clamp(along,0.,1.)*3.141593);
	COLOR = vec4(warm,COLOR.a*min(1.,bright*.83+outline*.15+soft*.20));
}
