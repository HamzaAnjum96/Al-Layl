shader_type canvas_item;
render_mode unshaded;
// Surfaces that catch the moving shadows. The mask holds one light per
// channel: the moon in red, the coffee house and the gate in green, the
// lantern and the hall lamp in blue.
#include "res://src/paint/light.gdshaderinc"
global uniform sampler2D shade_mask : filter_linear, repeat_disable;

varying vec3 warm;
varying vec4 give;
varying vec2 at;
varying float moon;

void vertex() {
	warm = unpack_paint(UV.x);
	give = unpack_give(UV.y);
	at = (MODEL_MATRIX * vec4(VERTEX, 0., 1.)).xy;
	moon = CUSTOM0.w;
	VERTEX += CUSTOM0.xy * (px + CUSTOM0.z);
}

void fragment() {
	vec3 dark = smoothstep(vec3(.22), vec3(.78), texture(shade_mask, SCREEN_UV).rgb);
	// Indoors the walls fill a shadow in: there it's one step down, not night.
	vec4 lit = lamps * give * vec4(1. - dark.g, 1. - dark.b, 1. - dark.b * .30, 1. - dark.g);
	lit.y *= pool(at, lantern_at);
	lit.z *= .55 + .45 * pool(at, hall_at);
	vec3 base = COLOR.rgb * mix(vec3(1.), vec3(.63, .66, .80), dark.r * moon);
	COLOR.rgb = mix(base, warm, min(1., lit.x + lit.y + lit.z + lit.w));
}
