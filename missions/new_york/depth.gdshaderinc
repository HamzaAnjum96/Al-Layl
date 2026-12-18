// Shared with Projection.bind(). Neither elevations nor ground material
// carry their own copies of camera calibration or lens travel.
uniform vec2 drift;
uniform vec2 lens;
uniform vec4 elevation;
uniform vec4 gradient;
float depth_at(vec2 at) {
	float x = clamp(at.x, elevation.x, elevation.z) - elevation.y;
	float z = elevation.w + x * (x < 0. ? gradient.x : gradient.y);
	return z - max(at.y - gradient.z, 0.) / gradient.w;
}
vec2 depth_offset(vec2 at) {
	return drift * lens * depth_at(at);
}
