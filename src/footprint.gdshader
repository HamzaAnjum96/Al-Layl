shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform float strength;
uniform vec3 umber : source_color = vec3(.343,.126,.095);
uniform vec3 rim : source_color = vec3(1.,.83,.57);
varying vec2 ground;

void vertex(){
	ground = VERTEX.xz;
}

float impression(vec2 p){
	float toe = length((p-vec2(0.,.069))*vec2(10.,8.8));
	float heel = length((p+vec2(0.,.109))*vec2(12.8,13.5));
	return 1.-smoothstep(.59,1.24,min(toe,heel));
}

void fragment(){
	float mark = impression(ground);
	float ridge = max(0.,impression(ground-vec2(.021,-.014))-mark);
	ALBEDO = mix(rim,umber,mark);
	ALPHA = strength*max(mark,.66*ridge);
}
