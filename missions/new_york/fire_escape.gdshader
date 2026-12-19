shader_type canvas_item;
render_mode unshaded;
// Lighting is baked per vertex on the CPU. The shader moves each vertex
// with the lens by its own depth and adds what changes every frame:
// lightning, wet glints and the passing train.
uniform vec2 drift;
uniform vec2 lens;
uniform float time_s;
uniform float flash;
// Front axle, tail and headlamp circuit of the elevated train.
uniform vec4 express;
varying vec2 spot;
varying float painted;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3. - 2. * f);
	float a = mix(hash(i), hash(i + vec2(1., 0.)), f.x);
	float b = mix(hash(i + vec2(0., 1.)), hash(i + vec2(1., 1.)), f.x);
	return mix(a, b, f.y);
}

void vertex() {
	vec2 at = VERTEX;
	spot = at;
	painted = 1. - step(1.5, UV.x);
	VERTEX += drift * lens * UV.y;
	float sky = fract(UV.x);
	float wet = .5 + .5 * sin(time_s * 2.4 + .039 * at.x - .073 * at.y);
	COLOR.rgb += vec3(.44, .52, .83) * flash * (.04 + .55 * sky * sky);
	COLOR.rgb += vec3(.03, .055, .12) * sky * sky * wet;
	// The same beam and window ribbon that cross the hotel's brick.
	if (express.y > express.x && VERTEX.y > 308. && VERTEX.y < 595.) {
		float lead = VERTEX.x - express.x;
		float falloff = 1. - smoothstep(0., 132., abs(VERTEX.y - 445.));
		float beam = express.z * (1. - smoothstep(-23., 38., lead)) * smoothstep(-254., -24., lead);
		float ribbon = smoothstep(0., 62., lead) * smoothstep(0., 58., express.y - VERTEX.x);
		ribbon *= .62 + .38 * cos(lead * .143);
		COLOR.rgb += vec3(1., .62, .27) * (beam * falloff * .65 + ribbon * .136 * falloff) * (.17 + COLOR.r * 1.4);
	}
}

void fragment() {
	// Old black paint over rust. Broad blisters, then fine pitting that
	// fades out before it can shimmer at low zoom.
	float aa = fwidth(spot.x) + fwidth(spot.y);
	float coarse = noise(spot * .31 + vec2(3.1, 7.7));
	float fine = noise(spot * 1.9);
	float grain = mix(.5, fine, 1. - smoothstep(.25, .9, aa));
	float rust = smoothstep(.64, .86, coarse * .75 + grain * .25) * painted;
	vec3 c = COLOR.rgb;
	c *= .84 + .32 * grain;
	c = mix(c, c * vec3(1.4, .88, .66) + vec3(.014, .005, 0.), rust * .62);
	COLOR.rgb = c;
}
