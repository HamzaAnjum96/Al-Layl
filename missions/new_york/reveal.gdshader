shader_type canvas_item;
render_mode unshaded;
#include "res://missions/new_york/reveal.gdshaderinc"
void vertex(){
	pane = local_point(MODEL_MATRIX * vec4(VERTEX,0.,1.));
}
void fragment(){
	if (covered(pane)) discard;
}
