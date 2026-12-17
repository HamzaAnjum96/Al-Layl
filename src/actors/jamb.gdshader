shader_type canvas_item;
#include "res://src/actors/cover.gdshaderinc"
varying vec2 stage;

void vertex() {
	stage = ((MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy - view.xy) * view.z;
}

void fragment() {
	if (covered(stage)) discard;
}
