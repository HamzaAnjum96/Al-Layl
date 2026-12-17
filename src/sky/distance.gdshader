shader_type canvas_item;
render_mode unshaded;

// Group each distant plane into two cool inks and a separate fire tone.
// Evaluate the changes on the vertices of the original painted shapes.
uniform vec4 shade : source_color;
uniform vec4 light : source_color;
uniform vec4 gold : source_color;
uniform vec4 haze : source_color = vec4(.506,.541,.871,1.);
// The tint and amount belong to this plane. Haze carries the weather
// of the mission through all four inks, including the sailing vessel.
uniform vec4 fog : source_color = vec4(.51,.59,.91,0.);
uniform float clock = 0.;

void vertex() {
	vec3 paint = COLOR.rgb;
	float value = dot(paint,vec3(.26,.60,.14));
	vec3 ink = mix(shade.rgb,light.rgb,clamp(value,0.,1.));
	vec3 wash = ink + (haze.rgb-vec3(.506,.541,.871))*ink.g*.78;
	vec3 ember = mix(shade.rgb,gold.rgb,clamp(1.06*value+.11*paint.r,0.,1.));
	float warm = smoothstep(.118,.42,paint.r-paint.b);
	// Keep painted plaster quiet. A narrow range of orange and gold
	// receives a second, flickering pass as if seen through heavy mist.
	if (warm > .01) {
		float shift = VERTEX.x*.079 + VERTEX.y*.023;
		float flicker = .89 + .085*sin(3.1*clock + shift) + .044*cos(7.3*clock - shift);
		ember += vec3(.28,.162,.06) * flicker * smoothstep(.55,.95,paint.r);
	}
	vec3 air = fog.rgb + (haze.rgb-vec3(.506,.541,.871)) * .82;
	COLOR.rgb = mix(mix(wash,ember,warm), air, fog.a);
}
