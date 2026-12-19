shader_type canvas_item;
render_mode unshaded;

// Floor patch in the light's projection. Bringing the load to ground
// shortens the throw, brings the edges into focus and darkens contact.
uniform float clearance : hint_range(0.,1.) = 1.;
uniform bool basket = false;

void fragment() {
	vec2 d = abs(UV * 2. - 1.);
	float power = COLOR.a;
	float blur = mix(.022, .235, clearance);
	if (basket) {
		float edge = length(d * vec2(1.27,1.45));
		float density = 1. - smoothstep(.86 - blur, .96 + blur, edge);
		COLOR = vec4(.059, .022, .157, power * density * mix(.77,.34,clearance));
	} else {
		float end = UV.y;
		float penumbra = blur + .062*end;
		vec2 cover = 1. - smoothstep(vec2(.70,.66)-penumbra,vec2(.70,.66)+penumbra,d);
		float alpha = cover.x * cover.y * mix(.93,.46,clearance) * (1.-.51*end);
		COLOR = vec4(mix(vec3(.058,.030,.139),vec3(.173,.047,.223),end),alpha*power);
	}
}
