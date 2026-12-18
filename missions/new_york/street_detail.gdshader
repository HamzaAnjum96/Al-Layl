shader_type canvas_item;
render_mode unshaded;
#include "res://missions/new_york/depth.gdshaderinc"

// The casting and chips use local draw origins. Recover their rest-space
// vertices before applying the same offset as the asphalt underneath.
uniform vec3 view;
void vertex() {
	vec2 world = ((MODEL_MATRIX * vec4(VERTEX, 0., 1.)).xy - view.xy) * view.z;
	VERTEX += depth_offset(world);
}
