shader_type canvas_item;
render_mode unshaded;
uniform sampler2D grit : filter_linear, repeat_enable;
uniform vec3 air; // time from puncture, integrated crosswind, lightning
uniform vec4 lamps; // two independent beams, hotel, trestle
uniform float lean;
uniform vec2 nozzle;
uniform vec2 cap;
varying vec2 pos;

void vertex() { pos = VERTEX; }

float falloff(float x, float r) {
	float u = max(0., 1. - (x*x)/(r*r));
	return u*u;
}

// Approximate an expanding pressure jet and the slower column leaking
// through the bonnet seam. Height delays the pressure loss so the top
// of a plume can keep travelling after the source has run dry.
float curl(vec2 p, float age, float reach, float thrust) {
	float rise = -p.y;
	if (rise < -4. || rise > reach || age <= 0.) return 0.;
	float h = max(0., rise)/reach;
	float travel = h * mix(1.46, .99, thrust);
	float pulse = age - travel;
	if (pulse < 0.) return 0.;
	float pressure = 1. - smoothstep(.22, 4.75, pulse);
	float body = smoothstep(-3., 2., rise) * smoothstep(0., .084, pulse);
	body *= pressure * (1. - smoothstep(.34, 1., h));
	float motion = h * h * air.y;
	float center = thrust * (29. + 44.*pressure) * (1.-exp(-rise*.052));
	center -= motion * (102. + 15.*thrust);
	float phase = pulse * 5.2 + thrust*3.6;
	center += (sin(phase) + .4*cos(1.7*phase)) * (2. + 18.*h);
	float width = 2.2 + smoothstep(0., 32., rise)*10. + h*32.;
	float x = (p.x-center)/width;
	if (abs(x)>2.5 || body<.002) return 0.;
	// Advect the same rolling folds at three scales. The fine frayed edge
	// catches the beam while the middle stays translucent.
	vec2 uv = vec2(x*.94, pulse*3.94) + thrust*8.2;
	vec2 broad = texture(grit, uv/64.).rg-.5;
	vec2 billow = texture(grit,(uv*2.5 + broad*1.95 + vec2(0.,.84*age))/64.).gb-.5;
	vec2 lace = texture(grit,(uv*6.2 + billow*2.81)/64.).br-.5;
	float strand = x + 1.31*broad.x + .82*billow.x + .43*lace.x;
	float fog = .55 + .62*broad.y + .51*billow.y + .23*lace.y;
	float rim = falloff(strand-.46, .24) + .51*falloff(strand+.38,.14);
	return body*max(.0, fog)*(falloff(strand,1.39)+.63*rim);
}

void fragment() {
	vec2 p = pos;
	float wet = 1.;
	if (p.y>0.) {
		// Match the compression of the wet coach image. At the tyre line
		// the raised metal bumper occludes the first sliver of the return.
		vec3 rip = texture(grit,vec2(p.x*.073,p.y*.95-air.x*.58)/64.).rgb;
		wet = .38*smoothstep(1.,8.,p.y)*(1.-smoothstep(32.,76.,p.y))*rip.z;
		p = vec2(p.x + .064*p.y,-1.32*p.y) + (rip.xy-.5)*vec2(9.,5.);
	}
	float jet = curl(p-nozzle,air.x,172.,1.);
	float seam = curl(p-cap,air.x-.18,151.,0.);
	float density = max(jet,.83*seam)+.23*min(jet,seam);
	if (density < .002) discard;
	vec2 d = p - cap;
	float run = max(0.,d.x);
	float y = d.y - run * (.16 + lean);
	float light = lamps.x * falloff(y-17., 19.+run*.15);
	light += lamps.y * falloff(y-12., 16.+run*.13);
	float gold = clamp(.48*light + .21*lamps.z + .1*lamps.w,0.,1.);
	vec3 mist = mix(vec3(.49,.68,.96),vec3(1.23,.91,.5),gold);
	mist += vec3(.21,.24,.28) * (density + air.z);
	COLOR = vec4(mist,wet*min(.83,density*(.85 + .37*light)));
}
