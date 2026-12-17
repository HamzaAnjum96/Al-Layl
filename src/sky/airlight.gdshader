shader_type canvas_item;
render_mode unshaded;

// A wash on each ink before it is composited. Reducing the contrast of the
// underlying drawing leaves the silhouette legible through the long lens.
// Alpha is optical thickness, never coverage. Transparent gaps remain clear.
uniform vec4 fog : source_color = vec4(0.42, 0.54, 0.86, 0.25);

void vertex() {
	COLOR.rgb = mix(COLOR.rgb, fog.rgb, fog.a);
}
