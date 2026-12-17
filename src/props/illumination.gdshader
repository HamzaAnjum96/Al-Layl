shader_type canvas_item;
render_mode unshaded;

// Quay-local light attenuation. The floor and old stone keep their
// moonlight when the lanterns go out. Amber bounce falls away first.
uniform float market : hint_range(0.,1.) = 1.;
uniform float gate : hint_range(0.,1.) = 1.;
uniform float obstruction : hint_range(0.,1.) = 0.;
// Thin traces of mist gather against the masonry. Above the front lip
// of the quay the air is clear, leaving the performers in strong relief.
uniform vec4 fog : source_color = vec4(.19,.24,.53,.055);
varying vec2 wall;

void vertex() {
	wall = VERTEX;
	COLOR.rgb = mix(COLOR.rgb, fog.rgb, fog.a*(1.-smoothstep(471.,732.,wall.y)));
}

void fragment() {
	// Light pouring out of the gate slants west across the deck.
	// Sample source coordinates there, keeping the upper balcony independent.
	float distance_out = clamp(wall.y-651.,0.,120.);
	float right = smoothstep(1010., 1450., wall.x + 2.5 * distance_out);
	float outfall = 1. - mix(market,gate,right);
	float footprint = smoothstep(632.,877.,wall.x) * smoothstep(181.,318.,wall.y) * (1.-smoothstep(776.,810.,wall.y));
	float warm = smoothstep(.0,.45,COLOR.r - COLOR.b*.9);
	// Include the far edge of the light on the quay while keeping the
	// limestone on the left blue all the way through the transition.
	footprint = max(footprint, warm*smoothstep(630.,676.,wall.y));
	// As the hoist crosses the threshold, its solid face also cuts off
	// the diffuse spill reaching the opposite end of the pier.
	float along = wall.x+distance_out*4.1;
	float shutter = smoothstep(856.,1226.,along)*(1.-smoothstep(1310.,1455.,along));
	shutter *= smoothstep(640.,658.,wall.y)*(1.-smoothstep(734.,801.,wall.y));
	float strength = max(footprint*outfall, .80 * obstruction * shutter * warm);
	float energy = dot(COLOR.rgb, vec3(.32,.59,.09));
	vec3 moon = vec3(.009,.016,.075) + energy*vec3(.17,.24,.53);
	vec3 shade = mix(COLOR.rgb*vec3(.53,.6,.77),moon,warm);
	COLOR.rgb = mix(COLOR.rgb,shade,strength);
}
