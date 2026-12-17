shader_type canvas_item;
render_mode unshaded;

uniform float incidence = 0.0;
uniform float exposure = 0.0;
uniform float arch = 0.0;
uniform float jamb = 99999.0;
varying float projected;

void vertex(){
	projected = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).x;
}

void fragment(){
	vec2 offset = dFdx(UV) * 1.7 - dFdy(UV) * 1.9;
	float rim = 1.0 - texture(TEXTURE,UV + offset).a;
	vec3 fill = vec3(1.00,0.87,0.73) + vec3(.24,.18,.20) * incidence;
	vec3 key = mix(vec3(1.,.52,.16),vec3(1.,.92,.5),incidence);
	COLOR.rgb = COLOR.rgb * fill + key * rim * (.55 + .42 * incidence);
	COLOR.rgb += vec3(1.,.13,.025) * exposure * .21;
	COLOR.rgb *= mix(vec3(1.),vec3(.24,.18,.29),arch);
	if (projected > jamb) discard;
}
