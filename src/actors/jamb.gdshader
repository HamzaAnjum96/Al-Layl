shader_type canvas_item;

// The loose envelope and unlit scenes share a world-space doorway.
// Keep this a hard cut like the edge of the masonry, even at 4x.
uniform float exit_jamb = 9999.0;
varying float world_x;

void vertex() {
	world_x = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x;
}

void fragment() {
	if (world_x >= exit_jamb) discard;
}
