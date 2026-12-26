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
	float edge = clamp((wide * .5 - abs(across)) / max(px, .001) + .5, 0., 1.);
	float s = across / wide;
	vec3 paint = light.rgb;
	if (pitch > 0.) {
		float f = fract(along / pitch + s * .8);
		float soft = px / pitch * 1.2;
		float strand = smoothstep(.5 - soft, .5 + soft, abs(f - .5) * 2. );
		paint = mix(light.rgb, dark.rgb, smoothstep(.62, .62 + soft * 2., strand) * .9);
		paint = mix(paint, dark.rgb, smoothstep(.12, .5, s) * .45);
	} else {
		paint = mix(light.rgb, dark.rgb, step(0., s));
	}
	COLOR = vec4(paint, edge * light.a);
}
