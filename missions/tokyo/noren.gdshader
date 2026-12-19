shader_type canvas_item;
render_mode unshaded;
uniform vec3 counter = vec3(1.);
uniform vec2 lamps = vec2(1.);
uniform int tear_count;
uniform vec2 tears[8];
varying vec2 at;

void vertex() {
	at = VERTEX;
}

// Signed line with an antialiased width in cloth space.
float stroke(float d, float width) {
	float aa = max(.15, .58*fwidth(d));
	return 1.-smoothstep(width-aa, width+aa, abs(d));
}

// A row of overlapping resist-dyed wave fans along the selvage.
float waves(vec2 p) {
	p.x = mod(p.x, 12.)-6.;
	float r = length(p);
	return stroke(abs(r-4.3)-1.4,.31)*step(p.y,0.);
}

float crest(vec2 p) {
	// Gold ceramic lip, tapered bowl, foot and plumes.
	float y = p.y-21.;
	float edge = 15.4-.41*y-.043*y*y;
	float rim = stroke(y,1.15)*step(abs(p.x),16.);
	rim = max(rim,.92*stroke(y-2.5,.45)*step(abs(p.x),14.));
	float sides = stroke(abs(p.x)-edge,1.7)*step(.0,y)*step(y,10.);
	float foot = stroke(y-10.,1.5)*step(abs(p.x),7.5);
	float steam = stroke(mod(p.x+3.85+1.12*sin(p.y*.62),7.7)-3.85,.81);
	steam *= step(abs(p.x),10.)*step(abs(p.y-11.),5.6);
	return max(max(sides,rim),max(foot,steam));
}

void fragment() {
	vec2 p = vec2(mod(UV.x,64.),UV.y);
	float i = floor(UV.x/64.);
	float v = p.y/46.;
	float edge = min(p.x,46.-p.x);
	vec3 q = (at.x-vec3(1018.,1138.,1258.))/53.;
	float light = dot(counter,1./(1.+q*q));
	vec2 d = (at.x-vec2(965.,1330.))/48.;
	float red = dot(lamps,1./(1.+d*d));
	float fold = p.x + (at.x-970.-i*48.8-p.x)*.45 + v*sin(i)*2.;
	float roll = .44+.2*sin(fold*.44)+.29*cos(fold*.21);
	float stripe = smoothstep(.08,.93,roll)*smoothstep(0.,5.,edge);
	vec3 dye = mix(vec3(.023,.024,.102),vec3(.165,.156,.323),stripe);
	// Warp threads under tension catch the paper lamps in narrow ridges.
	// Filter the cross-grain out at phone scale.
	float thread = 1.-smoothstep(.29,.61,fwidth(p.y));
	float weave = sin(p.x*6.2)*sin(p.y*6.8);
	dye += .023*thread*weave;
	float ridge = stroke(fold-7.,.61)+stroke(fold-39.,.65);
	dye += vec3(.11,.071,.057)*ridge*(1.-v);
	float shine = smoothstep(.69,.94,roll);
	dye += vec3(.073,.04,.04)*shine;
	dye *= .59+.41*smoothstep(0.,12.,p.y);
	float motif = waves(p-vec2(.0,42.));
	motif = max(motif,waves(p-vec2(6.,46.)));
	dye += vec3(.156,.095,.071)*motif*smoothstep(31.,38.,p.y);
	float hem = stroke(p.y-45.4,.61)+.36*stroke(p.y-1.,.46);
	float seam = stroke(edge-1.3,.47)*.32;
	seam += .7*stroke(p.y-42.4,.35)*step(.42,fract(.28*p.x));
	float gild = max(hem,seam);
	gild = max(gild,crest(vec2(p.x-23.,p.y))*float(i==3.));
	dye = mix(dye,vec3(1.,.775,.392)*(.68+.41*roll),gild);
	dye *= vec3(.53,.59,.82)+vec3(.40,.34,.18)*light;
	dye *= mix(vec3(.53,.64,.81),vec3(1.),smoothstep(0.,.76,light+.46*red));
	dye += red*vec3(.33,.116,.044)*(.4+stripe);
	dye += light*vec3(.133,.069,.018)*v*v*v;
	for (int j=0; j<tear_count; j++) {
		vec2 delta = UV-tears[j];
		float gap = abs(delta.x+.14*delta.y)+.63*abs(delta.y);
		// Broken yarns bound the same opening used for hit testing.
		float fringe = .63+.27*sin(delta.y*7.1+delta.x*3.9);
		dye += vec3(.52,.39,.18)*stroke(gap-2.7,fringe);
		if (gap<2.6) discard;
	}
	COLOR = vec4(dye,1.);
}
