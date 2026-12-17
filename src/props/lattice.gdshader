shader_type canvas_item;
render_mode unshaded;

// A pointed window, seen at a grazing angle on the deck. Leave some
// diffuse fill between the cut diamonds so that the frame reads at 1x.
void fragment() {
	float along = UV.y;
	float across = (UV.x-.5)/mix(.31,.46,along);
	vec2 cell = vec2(across*1.43, along*2.64);
	vec2 weave = abs(fract(vec2(cell.x+cell.y,cell.x-cell.y))-.5);
	float shade = max(weave.x,weave.y);
	float blur = .067 + along*.168;
	float inside = 1.-smoothstep(.3-blur,.3+blur,shade);
	float crest = smoothstep(.016,.11,along-.17*abs(across));
	float outline = (1.-smoothstep(.76,1.1,abs(across))) * crest * (1.-smoothstep(.6,.96,along));
	float surround = exp2(-2.35*across*across)*sin(clamp(along,0.,1.)*3.141593);
	float bright = inside*outline;
	vec3 warm = mix(vec3(.95,.29,.10),vec3(1.,.83,.38),bright);
	COLOR = vec4(warm,COLOR.a*min(1.,bright*.81+outline*.19+surround*.39));
}
