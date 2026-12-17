shader_type canvas_item;
render_mode unshaded;

uniform sampler2D light_field : filter_linear, repeat_disable;
uniform vec3 view;
uniform vec2 size;
varying vec2 stage;
varying vec2 local;

void vertex() {
	stage = ((MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy - view.xy)*view.z;
	local = VERTEX;
}

void fragment() {
	// A fine grazing glint along the hard corner and the polished, bright
	// slips on the clay. Ropes, cast shadows and black outlines retain ink.
	vec3 spill = texture(light_field,stage/vec2(1600.,900.)).rgb;
	float value = dot(COLOR.rgb,vec3(.3,.56,.14));
	float glaze = smoothstep(.085,.56,value);
	vec2 contour = abs(local)/size;
	float rim = smoothstep(.72,1.,max(contour.x,contour.y));
	float detail = smoothstep(.43,.71,value);
	vec3 base = COLOR.rgb*mix(vec3(.84,.89,1.02),vec3(1.05,.99,.9),spill.r);
	COLOR.rgb = base + spill*(.09*glaze + .29*rim*glaze + .12*detail);
}
