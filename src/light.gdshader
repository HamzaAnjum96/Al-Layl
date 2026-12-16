shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D sun : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D moon : source_color, filter_linear_mipmap, repeat_disable;
uniform float dusk : hint_range(0.0, 1.0);
void fragment(){
	vec3 a = texture(sun,UV).rgb;
	vec3 b = texture(moon,UV).rgb;
	float sunset = 4.0*dusk*(1.0-dusk);
	// Preserve the warm lamps as the light fades across the rooftops.
	float lamp = smoothstep(0.07,0.35,b.r-b.b);
	float t = smoothstep(0.0,1.0, dusk+sunset*(UV.y-.48)*.32);
	vec3 street = mix(a, b,t)*mix(vec3(1.),vec3(1.21,.78,.71),sunset);
	float shimmer = .032*sin(TIME*4.4+UV.y*67.)+.021*sin(TIME*7.7+UV.x*33.);
	ALBEDO = street * (1.0+lamp*t*shimmer);
}
