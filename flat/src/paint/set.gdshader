shader_type canvas_item;
render_mode unshaded;
// Scenery that no moving shadow reaches.
#include "res://src/paint/light.gdshaderinc"

varying vec3 warm;
varying vec4 give;
varying vec2 at;

void vertex() {
	warm = unpack_paint(UV.x);
	give = unpack_give(UV.y);
	at = (MODEL_MATRIX * vec4(VERTEX, 0., 1.)).xy;
	VERTEX += CUSTOM0.xy * (px + CUSTOM0.z);
}

void fragment() {
	vec4 lit = lamps * give;
	lit.y *= pool(at, lantern_at);
	lit.z *= .55 + .45 * pool(at, hall_at);
	COLOR.rgb = mix(COLOR.rgb, warm, min(1., lit.x + lit.y + lit.z + lit.w));
}
