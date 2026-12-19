shader_type canvas_item;
render_mode unshaded;

uniform sampler2D light_field : filter_linear, repeat_disable;
uniform vec3 view;
uniform vec2 size;
// Per headlamp: lens position, output and the car's signed scale.
uniform vec4 beam_a = vec4(0.);
uniform vec4 beam_b = vec4(0.);
varying vec2 stage;
varying vec2 local;
varying float flip;

// The same low beam as the cast in bounce.gdshader.
float headlamp(vec4 lamp, vec2 p) {
	if (lamp.z <= 0.) return 0.;
	vec2 rel = (p - lamp.xy) / abs(lamp.w);
	float along = rel.x * sign(lamp.w);
	float edge = -6. + .234 * along;
	float reach = 1. - clamp(along / 285., 0., 1.);
	return lamp.z * smoothstep(edge - 5., edge + 7., rel.y) * smoothstep(-2., 9., along) * reach * sqrt(reach);
}

void vertex() {
	stage = ((MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy - view.xy)*view.z;
	local = VERTEX;
	flip = MODEL_MATRIX[0].x < 0. ? -1. : 1.;
}

void fragment() {
	// A fine grazing glint along the hard corner and the polished, bright
	// slips on the clay. Ropes, cast shadows and black outlines retain ink.
	vec3 spill = texture(light_field,stage/vec2(1600.,900.)).rgb;
	float value = dot(COLOR.rgb,vec3(.3,.56,.14));
	float glaze = smoothstep(.085,.56,value);
	vec2 contour = abs(local)/size;
	float rim = smoothstep(.72,1.,max(contour.x,contour.y));
	float detail = smoothstep(.43,.71,value);
	vec3 base = COLOR.rgb*mix(vec3(.84,.89,1.02),vec3(1.05,.99,.9),spill.r);
	COLOR.rgb = base + spill*(.09*glaze + .29*rim*glaze + .12*detail);
	// The lower belly of a jar in a headlamp beam turns warm on the side
	// facing the car. The glaze takes a brighter catch than the bare clay.
	float beam = headlamp(beam_a, stage) + headlamp(beam_b, stage);
	if (beam > .002) {
		float toward = -sign(beam_a.w + beam_b.w);
		float facing = smoothstep(-.45, .95, local.x / size.x * flip * toward);
		vec3 halogen = vec3(1.,.8,.52);
		COLOR.rgb += base * halogen * beam * (.25 + .85*facing);
		COLOR.rgb += halogen * beam * rim * facing * (.08 + .3*glaze);
	}
}
