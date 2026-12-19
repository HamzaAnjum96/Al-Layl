// Shared transmission for the painted bays and their glazing. No row
// averages: each light reaches its own bay and the adjoining penumbra.
float bay_light(vec3 lamps, float x, int row) {
	vec2 edges;
	if (row == 0) {
		edges = smoothstep(vec2(1096., 1248.), vec2(1185., 1422.), vec2(x));
	} else if (row == 1) {
		edges = smoothstep(vec2(1099., 1335.), vec2(1239., 1427.), vec2(x));
	} else {
		// The partition between the cleaners and office stops the tubes.
		edges = smoothstep(vec2(1051., 1343.), vec2(1168., 1357.), vec2(x));
	}
	return mix(mix(lamps.x, lamps.y, edges.x), lamps.z, edges.y);
}
