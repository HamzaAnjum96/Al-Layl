shader_type canvas_item;
render_mode unshaded;
#define NIGHT_GLASS
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear_mipmap;

uniform sampler2D depth_field : hint_default_black, filter_linear, repeat_disable;
uniform vec2 focus_pull;

// Select by the strongest channel. A red tube with the same perceived
// luminance as a piece of pavement still scatters light in the drizzle.
vec3 spill(vec3 c) {
	float peak = max(c.g, max(c.r, c.b));
	float chroma = peak-min(c.g,min(c.r,c.b));
	return c*c * smoothstep(.34,.90,peak+.21*chroma);
}

vec3 night_print(vec3 col, vec2 uv, float edge, vec2 pixel, vec2 canvas) {
	float stop = log2(max(.35,1./(canvas.x*pixel.x)));
	vec3 close_light = textureLod(scene,uv,max(.7,1.9+stop)).rgb;
	vec3 soft = textureLod(scene,uv,max(1.3,3.65+stop)).rgb;
	vec3 mist = textureLod(scene,uv,max(2.,5.4+stop)).rgb;
	vec3 bloom = .44*spill(close_light) + .47*spill(soft) + .52*spill(mist);
	// Reuse the light pyramid. The reticle and impact plate stay sharp.
	if (focus_pull.y > .0) {
		float defocus = abs(texture(depth_field,uv).r-focus_pull.x);
		float aperture = smoothstep(.048,.315,defocus)*focus_pull.y;
		vec3 disc = mix(close_light,soft,.15+.49*aperture);
		col = mix(col,disc,.88*aperture);
	}
	float key = dot(col, vec3(.29,.59,.12));
	col = max(vec3(0.),col*1.045 - .018);
	col += (1.-col) * (bloom+.056*mist);
	col *= 1.-edge*vec3(.19,.165,.11);
	float grain = fract(52.982*fract(dot(floor(uv/pixel),vec2(.06711056,.00583715))));
	return col + (grain-.5)*(.023+.014*key);
}
#include "res://src/optics.gdshaderinc"
