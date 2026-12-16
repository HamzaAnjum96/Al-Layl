shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform vec2 crown;
uniform vec2 chest;
uniform vec2 waist;
uniform vec2 left_hand;
uniform vec2 right_hand;
uniform vec2 left_boot;
uniform vec2 right_boot;
uniform float strength;
uniform vec3 ink : source_color = vec3(0.114,0.078,0.232);
varying vec2 ground;

void vertex(){
	ground = VERTEX.xz;
}

float limb(vec2 p, vec2 a, vec2 b, float r, float edge) {
	vec2 segment = b-a;
	float t = clamp(dot(p-a,segment)/max(.0001,dot(segment,segment)),0.,1.);
	return 1.-smoothstep(r-edge,r+edge,length(p-a-segment*t));
}

void fragment(){
	vec2 p = ground;
	float body = limb(p,waist,chest,.315,.12);
	body = max(body,limb(p,chest,crown,.27,.165));
	body = max(body,1.-smoothstep(.246,.592,length(p-crown)));
	body = max(body,limb(p,chest,left_hand,.117,.11));
	body = max(body,limb(p,chest,right_hand,.117,.11));
	body = max(body,limb(p,waist,left_boot,.119,.07));
	body = max(body,limb(p,waist,right_boot,.119,.07));
	float contact = 1.-smoothstep(.08,.59,length(p*vec2(1.,1.2)));
	ALBEDO = ink;
	ALPHA = mix(strength*body,.70,contact*.87);
}
