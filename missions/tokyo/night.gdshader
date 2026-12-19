shader_type canvas_item;
render_mode unshaded;
#define NIGHT_GLASS
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_field : hint_default_black, filter_linear, repeat_disable;
uniform vec2 focus_pull;

// The film has a short, saturated fringe around a bright filament and
// a much wider, softer veil from lamps behind wet air. Midtone paint
// stays dense even on a wall with a large amount of red in it.
vec3 scatter(vec3 light, float threshold) {
	float white = dot(light, vec3(.31,.54,.15));
	float peak = max(light.r, max(light.g,light.b));
	float power = mix(white,peak,.62);
	float spread = smoothstep(threshold,threshold+.36,power);
	return mix(light*light,light*white,.30)*spread;
}

vec3 night_print(vec3 col, vec2 uv, float edge, vec2 pixel, vec2 canvas) {
	float stop = log2(max(.35,1./(canvas.x*pixel.x)));
	float core = max(.65,1.64+stop);
	vec3 close_light = textureLod(scene,uv,core).rgb;
	vec3 soft = textureLod(scene,uv,max(1.3,3.48+stop)).rgb;
	vec3 mist = textureLod(scene,uv,max(2.,5.62+stop)).rgb;
	// Thick, coloured air around large sources. Suppress the tight white
	// fringe on tiny roof glints. This uses the same five mip samples.
	vec3 glow = .235*scatter(close_light,.56) + .42*scatter(soft,.4)
		+ .52*scatter(mist,.275);
	// Cross the thin specular line horizontally on the anamorphic glass.
	// Re-use the nearest mip for both shoulders. Blue masonry contributes
	// no line, while moving headlamps move their own streak through the rain.
	vec2 slip = vec2(7.4/canvas.x,0.);
	vec3 left = textureLod(scene,uv-slip,core).rgb;
	vec3 right = textureLod(scene,uv+slip,core).rgb;
	vec3 flare = .102 * (scatter(left,.66) + scatter(right,.66));
	vec3 bleed = glow*vec3(1.09,.95,.89) + flare;
	if (focus_pull.y > .0) {
		float defocus = abs(texture(depth_field,uv).r-focus_pull.x);
		float aperture = smoothstep(.078,.39,defocus)*focus_pull.y;
		vec3 disc = mix(close_light,soft,.14+.47*aperture);
		col = mix(col,disc,.90*aperture);
	}

	// Preserve the gold and cyan inside a lamp. The room receives a soft
	// copy of its dominant colour, while the blacks keep a blue floor.
	float key = dot(col,vec3(.28,.59,.13));
	float warm = smoothstep(.05,.44,col.r-col.b);
	float night = 1. - smoothstep(.085,.53,key);
	float paper = smoothstep(.62,.99,key);
	vec3 dye = col + .046*(col-soft) + .022*(col-mist);
	dye *= vec3(1.016,1.029,1.054);
	dye += night * vec3(.014,.02,.054) - vec3(.014,.011,.016);
	dye += vec3(.029,.010,-.016)*warm;
	dye = max(dye,vec3(.014,.018,.048));
	float red = smoothstep(.25,.75,col.r-max(col.g,col.b));
	dye.gb *= 1. - red*.08;
	// Redirect the long tail into the shadow side of the key light.
	// No additional screen fetches, even on the smallest viewport.
	vec3 light = bleed*(.62+.31*smoothstep(.075,.48,key)) + .026*mist;
	light += mist*mist*vec3(.082,.047,.088)*night;
	dye += (1.-dye) * (light/(1.+light*.83));
	dye += vec3(.024,.019,.011)*paper;
	// Roll each channel separately so amber still has an orange penumbra
	// and the labels in white-lit windows keep their colour.
	vec3 over = max(dye-.89,vec3(0.));
	dye -= over*over/(.145+over);
	dye *= 1.-edge*vec3(.158,.141,.081);
	float grain = fract(52.982*fract(dot(floor(uv/pixel),vec2(.06711056,.00583715))));
	return dye + (grain-.5)*(.021+.012*key);
}
#include "res://src/optics.gdshaderinc"
