shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform float strength;
uniform vec3 umber : source_color = vec3(.343,.126,.095);
uniform vec3 rim : source_color = vec3(1.,.83,.57);
#include "res://src/sand_contact.gdshaderinc"

float impression(vec2 p){
	float toe = length((p-vec2(0.,.059))*vec2(11.3,6.8));
	float heel = length((p+vec2(0.,.089))*vec2(14.1,11.5));
	return 1.-smoothstep(.48,1.05,min(toe,heel));
}

void fragment(){
	float mark = impression(ground);
	float ridge = max(0.,impression(ground-vec2(.021,-.014))-mark);
	ALBEDO = mix(rim,umber,mark);
	ALPHA = strength*max(mark,.66*ridge);
}
