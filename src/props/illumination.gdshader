shader_type canvas_item;
render_mode unshaded;

// Quay-local light attenuation. The floor and old stone keep their
// moonlight when the lanterns go out. Amber bounce falls away first.
uniform float market : hint_range(0.,1.) = 1.;
uniform float gate : hint_range(0.,1.) = 1.;
varying vec2 wall;

void vertex() {
	wall = VERTEX;
}

void fragment() {
	float right = smoothstep(1005., 1462., wall.x);
	float outfall = 1. - mix(market,gate,right);
	float footprint = smoothstep(632.,877.,wall.x) * smoothstep(232.,452.,wall.y) * (1.-smoothstep(776.,810.,wall.y));
	float warm = smoothstep(.0,.45,COLOR.r - COLOR.b*.9);
	// Include the far edge of the light on the quay while keeping the
	// limestone on the left blue all the way through the transition.
	footprint = max(footprint, warm*smoothstep(630.,676.,wall.y));
	float strength = footprint*outfall;
	float energy = dot(COLOR.rgb, vec3(.32,.59,.09));
	vec3 moon = vec3(.024,.031,.105) + energy*vec3(.24,.29,.57);
	vec3 shade = mix(COLOR.rgb*vec3(.53,.6,.77),moon,warm);
	COLOR.rgb = mix(COLOR.rgb,shade,strength);
}
