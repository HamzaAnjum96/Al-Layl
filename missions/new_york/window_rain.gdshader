shader_type canvas_item;
render_mode unshaded;
// A narrow wet surface in front of the room, in sash coordinates. No
// screen texture or separate viewport. The naked eye sees only the wash.
uniform float clock;
uniform float lift;
uniform float seed;
uniform float lamplight;
uniform float sweep;
uniform vec4 passing; // nose, tail, intact headlamp, motion strength
uniform vec4 block; // projected centre, lens drift
varying vec2 street;
varying vec2 pane;
varying float detail;

void vertex() {
	// Crop the actual sheet as it opens so the empty part of the window
	// costs no fragments. Rain is carried upwards in glass coordinates.
	VERTEX.y = min(VERTEX.y, 85. - lift);
	street = VERTEX;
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

// Reflected flats on the opposite bank, tucked into the perimeter of
// each dark window. The line of roofs continues through the masonry.
vec3 skyline(float x, float y) {
	float column = floor(x/22.);
	vec3 rnd = randoms(vec2(column, 17.)-seed);
	float roof = 20.+rnd.x*36.;
	float u = mod(x,22.);
	float level = y-roof;
	float face = smoothstep(0.,1.2,level)*(1.-smoothstep(51.,83.,y));
	float ledge = 1.-smoothstep(.18,1.3,abs(level-.6));
	float side = smoothstep(14.,15.,u);
	float height = floor(level/5.6);
	float lane = floor(u/5.);
	vec2 room = abs(fract(vec2(u*.2, level/5.6))-.5);
	float lit = smoothstep(.67,.91,randoms(vec2(column*5.+lane,height)-seed).z);
	float slit = (1.-smoothstep(.098,.243,max(room.x*.94,room.y)))*step(.1,height);
	vec3 stone = mix(vec3(.155,.265,.495),vec3(.061,.137,.32),side);
	vec3 tiny = mix(vec3(.52,.81,1.),vec3(1.,.61,.23),rnd.z);
	return face * (stone*.28+tiny*lit*slit*.94+vec3(.14,.21,.27)*ledge);
}

// The distant reflection runs a little faster than the near rain.
// At the third storey the glazing looks down onto the golden strip
// of windows. The second storey catches the headlight before it passes.
vec3 local_train(vec2 p) {
	if (passing.w<=0.) return vec3(0.);
	float third = 1.-smoothstep(305.,395.,block.y);
	float h = p.y - mix(51.,65.,third);
	float ray = block.x + (p.x-54.)*.94 + .13*h;
	float along = ray-passing.x;
	float lead = (1.-smoothstep(-37.,37.,along))*smoothstep(-191.,-19.,along);
	float flash = passing.z*lead*(1.-smoothstep(3.,34.,abs(h)));
	float inside = smoothstep(0.,32.,along) * smoothstep(0.,28.,passing.y-ray);
	float car = mod(along,440.)*(456./440.);
	float bank = mod(car-90.,165.);
	float door = abs(mod(car-63.5+82.5,165.)-82.5);
	float glass = (1.-smoothstep(9.,14.5,abs(mod(bank,29.)-14.5)))*step(bank,116.);
	glass += .59*(1.-smoothstep(4.,7.,abs(door-10.)));
	glass *= smoothstep(17.,46.,car)*(1.-smoothstep(404.,430.,car));
	float band = 1.-smoothstep(4.,10.,abs(h));
	float rim = 1.-smoothstep(.0,1.8,abs(h+12.));
	float gleam = (1.-smoothstep(1.,27.,abs(h)))*.16;
	vec3 windows = vec3(1.,.515,.153)*(band*glass+gleam)+vec3(.29,.43,.89)*rim;
	return passing.w*(windows*inside*third*.36+vec3(1.,.64,.26)*flash*.69);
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
	// Composite the rain over the reflection in one pass. Only the
	// reflected street moves past the glass when the window opens.
	float mask = detail*(1.-smoothstep(81.,85.,p.y))*(.17+.83*edge);
	vec2 bank = vec2(block.x*1.64,0.)+street+block.zw*vec2(6.,-2.);
	float reflectivity = 1.-lamplight*.73;
	vec3 mirror = skyline(bank.x+street.y*.075, bank.y)*.46*reflectivity;
	mirror += local_train(street)*(.51+.49*reflectivity);
	vec3 drops = mix(bead,ice,step(alpha,pearl));
	float water = max(pearl,alpha)*wet;
	float coat = max(max(mirror.r,mirror.g),mirror.b)*mask;
	float coverage = water+coat*(1.-water);
	vec3 ink = drops*water+mirror*mask*(1.-water);
	COLOR = vec4(ink/max(.001,coverage),coverage);
}
