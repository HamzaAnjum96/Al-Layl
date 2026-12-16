shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform float opacity;
uniform vec3 ochre : source_color = vec3(1.,.775,.482);
uniform vec3 blue : source_color = vec3(.6,.54,.65);
uniform float dusk;
void fragment(){
	vec2 p = UV*2.-1.;
	float speck = 1.-smoothstep(.19,1.,length(p));
	ALBEDO = mix(ochre,blue,dusk);
	ALPHA = opacity*speck;
}
