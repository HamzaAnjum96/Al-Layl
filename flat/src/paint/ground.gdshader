shader_type canvas_item;
render_mode unshaded;
// Surfaces that catch the moving shadows. The mask holds one light per
// channel: the moon in red, the coffee house and the gate in green, the
// lantern and the hall lamp in blue.
#include "res://src/paint/light.gdshaderinc"
global uniform sampler2D shade_mask : filter_linear, repeat_disable;
global uniform vec4 shade_at;     // the stage point at its top left, and one over its size in stage units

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
	vec2 m = (at - shade_at.xy) * shade_at.zw;
	vec3 dark = smoothstep(vec3(.22), vec3(.78), texture(shade_mask, m).rgb) * step(abs(m.x - .5), .5) * step(abs(m.y - .5), .5);
	// A wall indoors gives a negative share of moon. There a lamp's own hood can
	// take its light away, and what its bars and the people throw only turns red:
	// the other walls fill it in. A trace of moon keeps a surface clear of that.
	float hood = dark.r * max(0., -moon);
	// Out of doors a shadow in lamplight keeps a little of the glow round it. That
	// makes it violet, not night blue.
	vec4 lit = lamps * give * vec4(1. - dark.g * .91, 1. - dark.b * .80, (1. - dark.b * .06) * (1. - hood), 1. - dark.g * .74);
	lit.y *= halo(at, lantern_at);
	lit.z *= .55 + .45 * pool(at, hall_at);
	vec3 hot = warm * mix(vec3(1.), vec3(.89, .765, 1.), dark.b * step(.01, give.z) * step(moon, 0.));
	vec3 base = COLOR.rgb * mix(vec3(1.), vec3(.63, .66, .80), dark.r * max(0., moon));
	COLOR.rgb = mix(base, hot, min(1., lit.x + lit.y + lit.z + lit.w)) * (1. - .09 * dark.g * give.x - .17 * dark.g * give.w - .10 * dark.b * give.y);
}
