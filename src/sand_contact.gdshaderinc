uniform sampler2D terrain : filter_linear,repeat_disable;
varying vec2 ground;

void vertex(){
	ground = VERTEX.xz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	vec2 field = (vec2(w.x,-w.z)+vec2(22.5,33.))*12.;
	vec2 atlas = (field+.5)/vec2(textureSize(terrain,0));
	float h = textureLod(terrain,atlas,0.).r*4.-.75;
	float rug = (1.-smoothstep(.61,.74,abs(w.x+5.12)))*(1.-smoothstep(1.02,1.14,abs(w.z+.95)));
	float steps = (1.-smoothstep(1.04,1.2,abs(w.x+5.12)))*smoothstep(1.52,1.68,-w.z)*(1.-smoothstep(2.29,2.47,-w.z));
	VERTEX.y += h-w.y+.024+max(.069*rug,steps*mix(.13,.17,smoothstep(1.79,1.97,-w.z)));
}

