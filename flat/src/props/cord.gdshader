shader_type canvas_item;
render_mode unshaded;
// Rope, chain and pole. A strip that follows a run of points, with a twist
// painted along it that keeps its pitch however the run bends.
#include "res://src/paint/light.gdshaderinc"

uniform vec2 pts[24];
uniform float reach[24];     // distance along the run
uniform float wide = 4.;
uniform float pitch = 9.;    // 0 for a plain pole
uniform vec4 light : source_color = vec4(.79, .60, .36, 1.);
uniform vec4 dark : source_color = vec4(.44, .28, .32, 1.);

varying float along;
varying float across;

void vertex() {
	int i = int(CUSTOM0.x + .5);
	int n = int(CUSTOM0.z + .5);
	vec2 p = pts[i];
	vec2 a = p - pts[max(i - 1, 0)];
	vec2 b = pts[min(i + 1, n)] - p;
	vec2 m = a / max(length(a), .001) + b / max(length(b), .001);
	m = vec2(m.y, -m.x);
	m /= max(.6, dot(m, m) * .5);
	if (i == 0 || i == n) {
		m = normalize(m + vec2(.0001));
	}
	across = CUSTOM0.y * (wide * .5 + px);
	along = reach[i];
	VERTEX = p + m * across;
}

void fragment() {
	float s = across / wide;
	vec3 paint = light.rgb;
	float half_ = wide * .5;
	if (pitch > 0.) {
		float turns = along / pitch;
		// Each strand lies across the rope and bulges where it meets the edge.
		half_ *= .84 + .16 * sin(3.1416 * fract(turns + sign(s) * .46 + .5));
		float f = fract(turns + s * .92);
		float soft = px / pitch * 1.5;
		paint = mix(light.rgb, mix(light.rgb, dark.rgb, .42), smoothstep(.30, .92, f));
		paint = mix(paint, dark.rgb, smoothstep(.10, .52, s) * .5);
		float seam = min(f, 1. - f);
		paint = mix(dark.rgb, paint, smoothstep(.085 - soft, .085 + soft, seam));
	} else {
		paint = mix(light.rgb, dark.rgb, step(0., s));
	}
	float edge = clamp((half_ - abs(across)) / max(px, .001) + .5, 0., 1.);
	COLOR = vec4(paint, edge * light.a);
}
