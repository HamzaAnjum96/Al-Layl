shader_type canvas_item;
render_mode unshaded;
// Both sheets are in stage space. The near curls move faster than the
// high bank. Only the simulation clock advances the fog, even in photos.
uniform sampler2D grit : filter_linear, repeat_enable;
uniform float density;
uniform float seconds;

void fragment() {
	float layer = step(.4, density);
	vec2 p = vec2(16., 4.) * UV;
	p.x += seconds * mix(.22, .073, layer);
	vec3 air = texture(grit, (p + 9. * layer) / 64.).rgb - .5;
	vec2 bent = p + air.gb * vec2(.69, .85);
	float ripple = texture(grit, (bent * vec2(2.3, 4.1) + vec2(0., seconds * .107)) / 64.).r - .5;
	float wisp = texture(grit, (bent * vec2(4.3, 14.5)) / 64.).b - .5;
	float y = p.y - 2. + .68 * air.b + .21 * ripple;
	float sheet = (1. - smoothstep(.0, 1.45, abs(y))) * (.76 + .56 * air.r + .19 * ripple);
	float lip = 1. - smoothstep(.0, .38, abs(y + .27 + .32 * air.g + .18 * wisp));
	vec3 ink = mix(vec3(.257,.322,.562), vec3(.555,.668,.862), .47 - .23 * y + .26 * lip);
	COLOR = vec4(ink, density * clamp(sheet + .13 * lip + .064 * wisp * sheet, .0, 1.));
}
