shader_type canvas_item;
render_mode unshaded;

uniform float incidence = 0.;
uniform float exposure = 0.;
uniform float arch = 0.;
uniform float jamb = 99999.;
uniform float beam_side = 0.;
uniform float world_scale = 1.;
varying float projected;
varying vec4 ink;

void vertex() {
	ink = COLOR;
	projected = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).x;
}

void fragment() {
	COLOR = ink * texture(TEXTURE, UV, -.40);
	// Keep both edges in stage units, independent of the scope power.
	vec2 dx = dFdx(UV) * world_scale;
	vec2 dy = dFdy(UV) * world_scale;
	float rim = 1.-texture(TEXTURE,UV + dx*1.24 - dy*1.36).a;
	float beam = 1.-texture(TEXTURE,UV + dx*beam_side*2.5 - dy*2.86).a;
	float cloth = smoothstep(.05,.42,dot(COLOR.rgb,vec3(.24,.59,.17)));
	vec3 ground = COLOR.rgb * vec3(.79,.88,1.05);
	vec3 lantern = COLOR.rgb * vec3(1.28,1.11,.87) + vec3(.21,.116,.04)*cloth;
	vec3 lit = mix(ground,lantern,incidence);
	lit += mix(vec3(.34,.57,1.),vec3(1.,.43,.095),arch)*rim*(.35-.22*incidence);
	lit += vec3(1.,.86,.45)*beam*.52*incidence;
	lit += vec3(1.,.15,.03)*exposure*.18;
	COLOR.rgb = lit * mix(vec3(1.),vec3(.24,.18,.29),arch);
	if (projected >= jamb) discard;
}
