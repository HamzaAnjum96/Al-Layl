shader_type canvas_item;
render_mode unshaded;

// Group the local colours of each painted plane into its own two inks.
// Work per vertex so gradients, glows and the alpha edges of thin strokes
// survive the wash. Lamplight retains a separate, warmer value range.
uniform vec4 shade : source_color;
uniform vec4 light : source_color;
uniform vec4 gold : source_color;
uniform vec4 haze : source_color = vec4(.506,.541,.871,1.);

void vertex() {
	vec3 paint = COLOR.rgb;
	float value = dot(paint,vec3(.26,.60,.14));
	vec3 ink = mix(shade.rgb,light.rgb,clamp(value,0.,1.));
	// Carry the sky colour deeper into paler, more distant planes.
	vec3 wash = ink + (haze.rgb-vec3(.506,.541,.871))*ink.g*.78;
	vec3 ember = mix(shade.rgb,gold.rgb,clamp(1.06*value+.11*paint.r,0.,1.));
	float warm = smoothstep(.118,.42,paint.r-paint.b);
	COLOR.rgb = mix(wash,ember,warm);
}
