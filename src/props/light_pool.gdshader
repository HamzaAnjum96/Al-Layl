shader_type canvas_item;
render_mode unshaded;

// Oil light bounces off the paving through the spokes of an octagonal
// brass tray. Feather the spokes into a softer penumbra at the perimeter.
void fragment() {
	vec2 p = UV * 2. - 1.;
	vec2 a = abs(p);
	float d2 = dot(p,p);
	float inner = max(max(a.x,a.y), .7071*(a.x+a.y));
	float edge = min(min(a.x,a.y), .7071*abs(a.x-a.y));
	float blades = 1. - smoothstep(.00,.024+.073*inner,edge);
	float brass = 1. - smoothstep(.00,.066,abs(inner-.50));
	float pattern = 1. -.48*blades - .26*brass;
	pattern = mix(1.,pattern, smoothstep(.06,.35,inner));
	float hot = exp2(-15.*d2);
	float reach = exp2(-3.85*d2)*(1.-smoothstep(.62,1.,d2));
	vec3 warm = mix(vec3(1.,.25,.078), vec3(1.,.68,.18), reach);
	warm = mix(warm,vec3(1.,.89,.49),hot);
	COLOR = vec4(warm, COLOR.a*(.88*reach*pattern + .11*hot));
}
