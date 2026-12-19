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
	vec3 glow = .36*scatter(close_light,.50) + .41*scatter(soft,.39)
		+ .41*scatter(mist,.285);
	// Cross the thin specular line horizontally on the anamorphic glass.
	// Re-use the nearest mip for both shoulders. Blue masonry contributes
	// no line, while moving headlamps move their own streak through the rain.
	vec2 slip = vec2(7.4/canvas.x,0.);
	vec3 left = textureLod(scene,uv-slip,core).rgb;
	vec3 right = textureLod(scene,uv+slip,core).rgb;
	vec3 flare = .12 * (scatter(left,.63) + scatter(right,.63));
	vec3 bleed = glow*vec3(1.09,.95,.89) + flare;
	if (focus_pull.y > .0) {
		float defocus = abs(texture(depth_field,uv).r-focus_pull.x);
		float aperture = smoothstep(.078,.39,defocus)*focus_pull.y;
		vec3 disc = mix(close_light,soft,.14+.47*aperture);
		col = mix(col,disc,.90*aperture);
	}

	// A cool toe, bright silver whites and a gentle shoulder. Subtracting
	// the local veil before adding it back preserves texture inside the
	// lamp, where a simple screen blend used to bleach out the whole pane.
	float key = dot(col,vec3(.28,.59,.13));
	float warm = smoothstep(.05,.44,col.r-col.b);
	float night = 1. - smoothstep(.085,.48,key);
	vec3 dye = col + .074*(col-soft) + .041*(col-mist);
	dye *= vec3(1.02,1.035,1.055);
	dye += night * vec3(.011,.017,.048) - vec3(.012,.008,.014);
	dye += vec3(.026,.013,-.006)*warm;
	dye = max(dye,vec3(.014,.018,.048));
	float red = smoothstep(.25,.75,col.r-max(col.g,col.b));
	dye.gb *= 1. - red*.07;
	// Keep the darkest coat legible against a lit screen without fogging
	// its silhouette. Only bright whites acquire a long-range halo.
	vec3 light = bleed*(.61+.36*smoothstep(.07,.49,key)) + .026*mist;
	dye += (1.-dye) * (light/(1.+light*.71));
	dye += vec3(.034,.027,.013)*smoothstep(.67,.91,key);
	dye *= 1.-edge*vec3(.17,.148,.092);
	float grain = fract(52.982*fract(dot(floor(uv/pixel),vec2(.06711056,.00583715))));
	return dye + (grain-.5)*(.024+.017*key);
}
#include "res://src/optics.gdshaderinc"
