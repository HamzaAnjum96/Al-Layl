// Two paints and four lamps. Every flat shape stores how it looks by
// moonlight (COLOR) and how it looks under its lamps (packed in UV.x). The
// lamps it answers to are four 6-bit weights packed in UV.y.
global uniform float px;          // stage units under one screen pixel
global uniform vec4 lamps;        // coffee house, lantern, hall, gate: 0 to 1
global uniform vec4 lantern_at;   // xy, reach
global uniform vec4 hall_at;      // xy, reach

vec3 unpack_paint(float v) {
	return vec3(floor(v / 65536.), mod(floor(v / 256.), 256.), mod(v, 256.)) / 255.;
}

vec4 unpack_give(float v) {
	return vec4(mod(v, 64.), mod(floor(v / 64.), 64.), mod(floor(v / 4096.), 64.), floor(v / 262144.)) / 63.;
}

// A soft pool that ends completely at its reach.
float pool(vec2 at, vec4 lamp) {
	vec2 d = (at - lamp.xy) / max(1., lamp.z);
	float f = max(0., 1. - dot(d, d));
	return f * f;
}

// The same for a small lamp close to a wall: full for a way out from the flame,
// and then quickly gone.
float halo(vec2 at, vec4 lamp) {
	vec2 d = (at - lamp.xy) / max(1., lamp.z);
	float f = max(0., 1. - dot(d, d));
	return f * f * f;
}
