// Local room coordinates from the same projected basis that picks a shot.
// No viewport per guest and no axis-aligned scissor across the sloping sills.
uniform vec3 across;
uniform vec3 down;
varying vec2 pane;
vec2 local_point(vec4 world) {
	vec3 xy = vec3(world.xy, 1.);
	return vec2(dot(across, xy), dot(down, xy));
}
bool covered(vec2 point) {
	return point.x < 0. || point.x > 108. || point.y < 0. || point.y > 88.;
}
