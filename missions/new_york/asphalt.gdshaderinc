// The roadway and taxi are separate draw calls. Keep a single surface
// beneath both, including rain rings and impacts on the wet ground.
uniform vec3 impact = vec3(0.,0.,-2.);

float strip(float delta,float width){
	return 1.-smoothstep(width*.48,width,abs(delta));
}

// Same depth threshold for every reflection, including the shallow
// tracks left in the aggregate and the permanent film beside the curb.
float road_water(vec2 p, float rough, out vec3 bed, out vec3 mortar, out float grooves,
		out float water) {
	float lane = p.y + .001*p.x;
	grooves = strip(lane-826.,6.)+.74*strip(lane-884.,8.);
	bed = texture(grit,p/vec2(5200.,1380.)).rgb;
	mortar = texture(grit,p/vec2(980.,265.)).rgb;
	water = .58*bed.g+.25*rough+.17*mortar.r-.064*grooves;
	float gutter = 1.-smoothstep(3.,12.,p.y-.004*p.x-792.);
	return max(smoothstep(.393,.539,water),.78*gutter);
}

vec2 road_wave(vec2 p, float wave_time, vec3 mortar, float wet, out vec3 rip, out vec3 sliver,
		out float facet, out float nick, out float edge, out float lip, out float wake) {
	// Star-shaped splashes catch brief arcs of light. Their concentric
	// wakes then refract whatever the puddle is reflecting underneath.
	vec2 cell = p/vec2(86.,19.);
	vec3 seed = texture(grit,(floor(cell)+.5)/64.).rgb;
	vec2 delta = fract(cell)-.5 - .30*(seed.rg-.5);
	float t = fract(wave_time*(.78+.69*seed.g)+seed.b);
	float radius = .32*t;
	float front = length(delta)-radius;
	float pulse = smoothstep(.02,.13,t)*(1.-smoothstep(.15,.90,t));
	float ring = (strip(front,.035)-.56*strip(front+.068,.039))*pulse;
	lip = ring*delta.y*5.;

	// A glancing impact produces a broader wave across the same surface.
	float age = wave_time-impact.z;
	wake = 0.;
	if (age >= 0. && age < .86) {
		float dist = length((p-impact.xy)*vec2(1.,4.4));
		float phase = dist - 64.*(1.-exp(-age*1.72));
		wake = (strip(phase,4.7)-.68*strip(phase+6.,4.3)) * (1.-smoothstep(.09,.85,age));
	}
	rip = texture(grit,p/vec2(1710.,146.)+vec2(.016,.009)*wave_time).rgb;
	sliver = texture(grit,p/vec2(805.,77.)+vec2(-.013,.012)*wave_time).rgb;
	facet = smoothstep(.435,.525,mortar.b*.68+rip.r*.32);
	nick = smoothstep(.57,.66,sliver.r*.5+rip.b*.5);
	edge = strip(.55*rip.r+.45*mortar.g-.565,.049);
	// Nearly still in deep puddles. A thin film breaks the mirror
	// into jagged gold flecks and overlapping royal-blue brushstrokes.
	vec2 bend = (rip.gb-.5)*vec2(15.,3.4) + (sliver.gb-.5)*vec2(11.,4.);
	bend *= .29+.83*(1.-wet)+.46*facet;
	bend += (mortar.gb-.5)*vec2(33.,4.)*nick;
	bend += (ring*delta + .77*wake)*vec2(41.,11.);
	return bend;
}
