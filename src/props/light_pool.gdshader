shader_type canvas_item;
render_mode unshaded;

// One deck-sized patch under each lamp. A brass ring at the base scatters
// light around its edges. The centre remains clear for feet and shadows.
void fragment() {
	vec2 p = UV*2.-1.;
	float d2 = dot(p,p);
	float hot = exp2(-11.*d2);
	float falloff = exp2(-4.9*d2) * (1.-smoothstep(.68,1.,d2));
	float centre = exp2(-24.*d2);
	vec3 warm = mix(vec3(.94,.27,.072),vec3(1.,.64,.149),hot);
	warm += vec3(.24,.23,.24)*centre;
	float edge = abs(abs(p.x)+abs(p.y)-.65);
	float petals = (1.-smoothstep(.017,.11,edge)) * smoothstep(.04,.09,min(abs(p.x),abs(p.y)));
	warm += petals*vec3(.12,.18,.05);
	float strength = .75*falloff+.155*hot+.085*centre;
	COLOR = vec4(warm,COLOR.a*strength);
}
