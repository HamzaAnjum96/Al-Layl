shader_type canvas_item;
render_mode unshaded;

// The position of each jar in a sweeping beam controls its highlights.
uniform vec4 hinge; // x, y, aim, height in the receiver's coordinates
uniform float spill;
uniform float radius;
uniform float alert;
uniform sampler2D light_field : filter_linear, repeat_disable;
uniform vec3 view;
varying vec2 stage;
varying vec2 local;
void vertex() {
	local = VERTEX;
	stage = ((MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy - view.xy)*view.z;
}

void fragment() {
	vec2 ray = local - hinge.xy;
	float t = clamp(ray.y / max(1., hinge.w), 0., 1.);
	float u = (ray.x - t*hinge.z) / mix(16., max(1., radius), t);
	float light = spill * (1. - smoothstep(.77, 1., abs(u)));
	vec3 glow = mix(vec3(1., .71, .26), vec3(1., .24, .09), alert);
	float gleam;
	// A stripe moves over the curved, glazed shoulder, with much
	// less light on the matte clay and none on the contact shadow.
	float side = sign(hinge.x);
	float flank = smoothstep(-11., 27., local.x * side);
	float height = smoothstep(0., 46., -local.y);
	float stripe = 1. - smoothstep(1., 3., abs(local.x - side * (13. + 7.*u)));
	gleam = (.06 + .37 * flank + .31 * stripe) * (.43 + .64 * height);
	gleam += .17 * smoothstep(61., 79., -local.y);
	gleam *= step(local.y, -.1);
	vec3 reflected = texture(light_field,stage/vec2(1600.,900.)).rgb;
	float energy = min(1., max(light, reflected.r));
	vec3 clay = COLOR.rgb * mix(vec3(.79,.82,1.06),vec3(1.07,1.,.91),energy);
	COLOR.rgb = clay + mix(glow*light,reflected*1.32,.61)*gleam;
}
