shader_type canvas_item;
render_mode unshaded;
#define NIGHT_GLASS
// Godot blurs the screen copy down a mip chain. Diffuse highlights from
// this exact frame so a smashed lamp or a passing train cuts the halo too.
uniform sampler2D depth_field : hint_default_black, filter_linear, repeat_disable;
uniform vec2 focus_pull;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_linear_mipmap;

// Warm lights affect wet brick even when small in the field. Blue sources
// have to be much brighter to scatter, preserving black between the towers.
vec3 scatter(vec3 rgb) {
	float warm = smoothstep(.38,.87,rgb.r) * smoothstep(.02,.36,rgb.r - rgb.b);
	float blue = smoothstep(.50,.95,rgb.b) * smoothstep(.25,.74,rgb.g);
	return rgb * (warm * vec3(.93,.66,.46) + blue * vec3(.15,.32,.57));
}

vec3 night_print(vec3 col, vec2 uv, float edge, vec2 pixel, vec2 canvas) {
	float lod = log2(max(0.35, 1./(canvas.x*pixel.x)));
	vec3 close_light = textureLod(scene,uv,max(.8,1.8+lod)).rgb;
	vec3 middle = textureLod(scene,uv,max(1.5,3.6+lod)).rgb;
	vec3 veil = textureLod(scene,uv,max(2.4,5.1+lod)).rgb;
	// A passing train changes the plane at the reticle, even at rest.
	// Scatter and defocus share the existing exposures of this exact frame.
	if (focus_pull.y > 0.) {
		float error_z = abs(texture(depth_field,uv).r - focus_pull.x);
		float iris = smoothstep(.10, .47, error_z) * focus_pull.y;
		vec3 disc = mix(close_light, middle, .09 + .39 * iris);
		col = mix(col, disc, .83 * iris);
	}
	vec3 haze = .46*scatter(close_light) + .42*scatter(middle) + .33*scatter(veil);
	// Preserve the saturated reds of a shade or awning. Lift only the
	// scattered blue channel on the black end of the curve.
	float key = dot(col, vec3(.29,.59,.12));
	col += (col-vec3(key)) * vec3(.085,.08,.118);
	col += vec3(.012,.01,.028)*(1.-smoothstep(.02,.47,key));
	col += (1.-col) * haze;
	col *= 1. - edge * vec3(.125,.094,.056);
	// A fine stock grain held fixed in the gate, including during pause.
	float dot_screen = fract(52.982*fract(dot(floor(uv/pixel),vec2(.06711056,.00583715))));
	return col + (dot_screen-.5)*(.018 + .013*key);
}
#include "res://src/optics.gdshaderinc"
