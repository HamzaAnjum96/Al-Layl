// Shared with Projection.bind(). Neither elevations nor ground material
// carry their own copies of camera calibration or lens travel.
uniform vec2 drift;
uniform vec2 lens;
uniform vec4 elevation;
uniform vec4 gradient;
uniform vec4 pavement;
float depth_at(vec2 at) {
	float x = clamp(at.x, elevation.x, elevation.z) - elevation.y;
	float z = elevation.w + x * (x < 0. ? gradient.x : gradient.y);
	// Same affine pieces as Projection.depth and the street mesh.
	if (at.y <= gradient.z) return z;
	if (at.y < gradient.w) {
		float t = (at.y - gradient.z) / (gradient.w - gradient.z);
		float rise = (elevation.z - elevation.y) * gradient.y;
		return min(z - elevation.w, rise * (1. - t)) + mix(elevation.w, pavement.z, t);
	}
	float lane = clamp((at.y - pavement.x) / (pavement.y - pavement.x), 0., 1.);
	return mix(pavement.z, pavement.w, lane);
}
vec2 depth_offset(vec2 at) {
	return drift * lens * depth_at(at);
}
