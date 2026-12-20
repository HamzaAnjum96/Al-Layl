shader_type canvas_item;
render_mode unshaded;

// Moonlight and searchlight occlusion go into separate planes of one CanvasGroup.
// A bright patch of floor can therefore lose its direct beam while keeping
// the long angled shadow cast toward the camera by the moon.
uniform sampler2D silhouettes : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 floor_line;
uniform float spill;
uniform float moon;
uniform float magnification;
varying float depth;

void vertex() {
	depth = ((MODEL_MATRIX * vec4(VERTEX, 0., 1.)).y - floor_line.x) * floor_line.y;
}

void fragment() {
	// A restrained penumbra widens towards the head. Keep the planted
	// heel nearly black and sharp so the lifted boot reads independently.
	float distance_along = smoothstep(0., 29., depth);
	// The horizontal footprint spreads farther along the slate than
	// across its foreshortened depth. Filter only this small group.
	// Keep all taps inside the group's eight-pixel clear margin.
	vec2 radius = .32 + (.15 + vec2(2.32, 1.07)*distance_along)*magnification;
	vec2 d = SCREEN_PIXEL_SIZE * min(radius, vec2(7.5));
	vec2 dx = vec2(d.x, 0.);
	vec2 dy = vec2(0., d.y);
	vec2 uv = SCREEN_UV;
	vec3 mask = textureLod(silhouettes, uv, 0.).rgb * .25;
	mask += .125 * (textureLod(silhouettes,uv+dx,0.).rgb +
		textureLod(silhouettes,uv-dx,0.).rgb +
		textureLod(silhouettes,uv+dy,0.).rgb +
		textureLod(silhouettes,uv-dy,0.).rgb);
	mask += .0625 * (textureLod(silhouettes,uv+d,0.).rgb + textureLod(silhouettes,uv-d,0.).rgb +
		textureLod(silhouettes,uv+d*vec2(1.,-1.),0.).rgb + textureLod(silhouettes,uv+d*vec2(-1.,1.),0.).rgb);
	mask = clamp(mask, vec3(0.), vec3(1.));
	float key = mask.r * moon * mix(.63, .43, distance_along) * (1. - .68*spill);
	float lamp = mask.g * spill * mix(.91, .62, distance_along);
	float density = 1. - (1. - key) * (1. - lamp) * (1. - mask.b * .62);
	vec3 color = mix(vec3(.067, .027, .145), vec3(.095, .068, .264), distance_along);
	color += lamp * vec3(.045, .009, .019);
	COLOR = vec4(color, density * (1. - smoothstep(32., 34., depth)));
}
