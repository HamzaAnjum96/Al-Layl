shader_type canvas_item;
render_mode unshaded;
// A narrow wet surface in front of the room, in sash coordinates. No
// screen texture or separate viewport. The naked eye sees only the wash.
uniform float clock;
uniform float lift;
uniform float seed;
uniform float lamplight;
uniform float sweep;
varying vec2 pane;
varying float detail;

void vertex() {
	pane = VERTEX;
	vec2 basis = (CANVAS_MATRIX * MODEL_MATRIX * vec4(0., 1., 0., 0.)).xy;
	detail = smoothstep(1.15, 3.8, length(basis));
	if (detail <= 0.) {
		VERTEX = vec2(0.);
	}
}

vec3 randoms(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx + seed) * vec3(.1031, .11369, .13787));
	p += dot(p, p.yzx + 19.19);
	return fract((p.xxy + p.yzz) * p.zyx);
}

void fragment() {
	vec2 p = pane + vec2(0., lift);
	float edge = smoothstep(17., 41., abs(p.x - 54.));
	// Every runnel has a different starting height, a slow catch on the
	// glass and a faster fall. Sliding the sash carries the water with it.
	vec2 cell = vec2(9., 29.);
	vec2 q = p + vec2(0., 14.*sin(floor(p.x / cell.x)*41. + seed));
	vec3 r = randoms(floor(q / cell));
	float phase = fract(r.z + clock * (.076 + .115 * r.x));
	float drop = smoothstep(.28, .95, phase);
	float life = smoothstep(0., .11, phase)*(1.-smoothstep(.85, 1., phase));
	float radius = (.39 + .63*r.y) * (.67 + .33*life);
	vec2 loc = mod(q, cell) - vec2(2.+5.*r.x+.27*sin(12.*drop+r.z*41.), 4.+21.*drop);
	float speed = 4.*drop*(1.-drop);
	vec2 b = loc / vec2(radius, radius * (1.+.7*speed));
	float arc = 1.-smoothstep(.56, 1.27, length(b));
	float tail = (1.-smoothstep(.01,.44,abs(loc.x))) * smoothstep(-11.*drop-.1,0.,loc.y) * (1.-step(0.,loc.y));
	float gleam = 1.-smoothstep(.04,.59,length(b-vec2(-.18,.52)));
	vec3 tint = mix(vec3(.47,.78,1.),vec3(1.,.78,.48),lamplight*.75);
	vec3 c = mix(vec3(.075,.057,.16),tint,smoothstep(-.11,.38,b.y)+.37*gleam);
	float a = .21*tail + arc*(.25 + .31*gleam + .29*sweep);
	COLOR = vec4(c, a*detail*edge*life*(1.-smoothstep(82.,85.,p.y)));
}
