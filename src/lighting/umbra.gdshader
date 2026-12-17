shader_type canvas_item;
render_mode unshaded;

// The CanvasGroup flattens overlapping pieces of each projected silhouette.
// Red encodes density, green the warmth of the light, blue the contact line.
uniform sampler2D silhouettes : hint_screen_texture, repeat_disable, filter_linear;
uniform vec3 view = vec3(0.0, 0.0, 1.0);
varying float y;

void vertex() {
	y = ((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).y - view.y) * view.z;
}

void fragment() {
	vec2 p = SCREEN_UV;
	// Flatten first, then soften the penumbra in stage units. A planted
	// foot stays sharp even at high magnification.
	vec3 core = textureLod(silhouettes,p,0.0).rgb;
	vec2 v = SCREEN_PIXEL_SIZE * (.33+.61/view.z);
	vec3 mask = core * .4;
	mask += .15 * (textureLod(silhouettes,p + vec2(v.x,-v.y),0.0).rgb +
		textureLod(silhouettes,p - vec2(v.x,-v.y),0.0).rgb +
		textureLod(silhouettes,p + v,0.0).rgb +
		textureLod(silhouettes,p - v,0.0).rgb);
	float coverage = max(mask.r,.0001);
	float warmth = mask.g / coverage;
	float distance = max(0.,y - (mask.b/coverage * 300. + 500.));
	float spread = smoothstep(.0,69.,distance);
	mask = mix(core,mask,.54+.46*spread);
	vec3 shade = mix(vec3(.021,.017,.128),vec3(.142,.019,.118),warmth);
	COLOR = vec4(shade + vec3(.064,.027,.05)*spread,mask.r*(1.-.41*spread));
}
