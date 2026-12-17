shader_type canvas_item;
render_mode unshaded;

// Each baked plane receives the beam locally. The left and right
// supports share one mirrored point of view on the carved cedar.
uniform vec4 hinge; // x, y, aim, height in the receiver's coordinates
uniform float spill;
uniform float radius;
uniform float alert;
uniform bool cedar;
varying vec2 local;
void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 ray = local - hinge.xy;
	float t = clamp(ray.y / max(1., hinge.w), 0., 1.);
	float u = (ray.x - t*hinge.z) / mix(16., max(1., radius), t);
	float light = spill * (1. - smoothstep(.77, 1., abs(u)));
	vec3 glow = mix(vec3(1., .71, .26), vec3(1., .24, .09), alert);
	float gleam;
	if (cedar) {
		// Bright narrow bevel on the inward face. Keep the post in
		// silhouette where its bulk blocks the shaft from reaching us.
		float flank = 1. - smoothstep(133., 146., local.x);
		gleam = .037 + .47 * flank + .25 * max(1.-abs(local.x-134.)*.5,0.);
		gleam *= smoothstep(0., .42, t) * step(115., local.x);
	} else {
		// A stripe moves over the curved, glazed shoulder, with much
		// less light on the matte clay and none on the contact shadow.
		float side = sign(hinge.x);
		float flank = smoothstep(-11., 27., local.x * side);
		float height = smoothstep(0., 46., -local.y);
		float stripe = 1. - smoothstep(1., 3., abs(local.x - side * (13. + 7.*u)));
		gleam = (.06 + .37 * flank + .31 * stripe) * (.43 + .64 * height);
		gleam += .17 * smoothstep(61., 79., -local.y);
		gleam *= step(local.y, -.1);
	}
	COLOR.rgb += glow * (light * gleam);
}
