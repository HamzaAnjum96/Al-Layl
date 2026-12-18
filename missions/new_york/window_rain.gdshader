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
	// Crop the actual sheet as it opens so the empty part of the window
	// costs no fragments. Rain is carried upwards in glass coordinates.
	VERTEX.y = min(VERTEX.y, 85. - lift);
	pane = VERTEX + vec2(0., lift);
	vec2 basis = (CANVAS_MATRIX * MODEL_MATRIX * vec4(0., 1., 0., 0.)).xy;
	detail = smoothstep(1.15, 3.8, length(basis));
	if (detail <= 0.) VERTEX = vec2(0.);
}

vec3 randoms(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx + seed) * vec3(.1031, .11369, .13787));
	p += dot(p, p.yzx + 19.19);
	return fract((p.xxy + p.yzz) * p.zyx);
}

void fragment() {
	// Reserve the central sightline for the tenant, cigarette and clues.
	vec2 p = pane;
	float edge = smoothstep(14., 40., abs(p.x - 54.));
	float crown = 1. - smoothstep(3., 21., p.y - lift);
	float wet = detail * max(edge, .55*crown) * (1.-smoothstep(81.,85.,p.y));

	// A heavy bead gathers for a moment, narrows as it slips, and feeds
	// a tapered trail. Offset the rows in adjacent runs of glass.
	vec2 cell = vec2(10., 31.);
	vec2 q = p + vec2(0., 14.*sin(floor(p.x / cell.x)*41. + seed));
	vec3 r = randoms(floor(q / cell));
	float phase = fract(r.z + clock * (.076 + .115*r.x));
	float drop = smoothstep(.28,.95,phase);
	float life = smoothstep(0.,.11,phase)*(1.-smoothstep(.85,1.,phase));
	float speed = 4.*drop*(1.-drop);
	float radius = (.53 + .67*r.y)*(.60 + .4*life);
	vec2 loc = mod(q,cell) - vec2(2.5+5.*r.x, 4.+23.*drop);
	loc.x -= .52*sin(.38*loc.y+9.*drop+r.z*41.);
	vec2 b = loc / vec2(radius*1.29, radius*(.93+.62*speed));
	float d = dot(b,b);
	float rim = 1.-smoothstep(.60,1.25,d);
	float tail = smoothstep(-13.*drop-.2,0.,loc.y) * (1.-step(0.,loc.y));
	tail *= (1.-smoothstep(.02,.46,abs(loc.x)))*(.52+.48*speed);
	// The upper cap mirrors the moon. A lower crescent carries
	// the inverted glow of the room, even where the glass is dark.
	vec2 glint = b - vec2(-.31,-.42);
	float spark = 1.-smoothstep(.015,.155,dot(glint,glint));
	float crescent = smoothstep(.06,.64,b.y)*(.58+.42*smoothstep(-.36,.2,b.x));
	vec3 warm = mix(vec3(.41,.68,1.),vec3(1.,.78,.43),lamplight);
	vec3 bead = mix(vec3(.04,.055,.16),warm,crescent);
	bead = mix(bead,vec3(.96,1.,1.),spark);
	float alpha = life*(.17*tail + rim*(.29+.39*spark+.19*crescent+.22*sweep));
	bead = mix(vec3(.54,.73,.99),bead,rim);

	// Fine pinned drops catch the sweep between the main runs. Their
	// positions are static on the sash, so pausing also freezes the glints.
	vec2 grid = p/vec2(5.,8.);
	vec3 pin = randoms(floor(grid)+vec2(17.,9.));
	vec2 offset = (fract(grid)-(.14+.72*pin.xy))*vec2(3.45,8.);
	float tiny = (1.-smoothstep(.012,.27,dot(offset,offset)))*smoothstep(.47,.91,pin.z);
	float pearl = tiny*(.22+.26*sweep);
	vec3 ice = mix(vec3(.042,.069,.14),vec3(.85,.95,1.),smoothstep(-.12,.14,offset.y));
	COLOR = vec4(mix(bead,ice,step(alpha,pearl)),max(pearl,alpha)*wet);
}
