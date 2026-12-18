shader_type canvas_item;
render_mode unshaded;

uniform float entry;
uniform vec4 lamps;
uniform float canopy = 1.;
uniform int dark_lamps = 0;
uniform float clock = 0.;
uniform float power = 1.;
uniform float flash = 0.;
uniform float floor_y = 770.;
uniform bool reflection = false;
varying vec2 xy;
varying vec2 subject;
varying float finish;
varying float side;

void vertex() {
	xy = VERTEX;
	subject = VERTEX;
	finish = floor(UV.y*.5);
	side = UV.x;
	if (reflection) {
		// Reflect the same pose into the flagstones and the water beyond.
		float d = floor_y - VERTEX.y;
		VERTEX.y = floor_y+d*1.12;
		VERTEX.x += .092*d;
		xy = VERTEX;
	}
}

void fragment() {
	// Evaluate light at the real point, even when drawing its reflection.
	// The street lamps and warm marquee have different switches.
	vec4 live = vec4(float((dark_lamps&1)==0),float((dark_lamps&2)==0),
		float((dark_lamps&4)==0),float((dark_lamps&8)==0));
	vec4 delta = lamps-vec4(subject.x);
	vec4 pool = live/(1.+delta*delta*.000142);
	float lamp = dot(pool,vec4(1.));
	float lobby = canopy/(1.+pow(abs(entry-subject.x)/157.,2.));
	float source = power*min(1.,.8*lamp+.89*lobby);
	float bias = power*clamp(dot(pool,clamp(delta/49.,vec4(-1.),vec4(1.)))+
		lobby*clamp((entry-subject.x)/70.,-1.,1.),-1.,1.);
	float luma = dot(COLOR.rgb,vec3(.30,.60,.10));
	float edge = smoothstep(.58,.996,abs(side));
	float slope = side * sign(dFdx(side));
	float back = .5+.5*clamp(bias*slope*2.,-1.,1.);
	float rim = edge*back;
	float rise = smoothstep(14.,98.,floor_y-subject.y);
	float frost = .23+.63*rise;
	// Keep the middle of each coat dark. Brass and folded silk catch
	// a much tighter rim than the matte front of the newspaper.
	vec3 shade = COLOR.rgb*mix(vec3(.42,.55,.91),vec3(1.07,.875,.75),source);
	float wet = pow(.5+.5*sin(subject.x*.145+subject.y*.087-clock*1.74),5.);
	float bronze = smoothstep(.43,.86,COLOR.r)*(1.-smoothstep(.48,.83,COLOR.b));
	float metal = step(1.5,finish)*(1.-step(2.5,finish));
	float page = step(2.5,finish)*(1.-step(3.5,finish));
	float gloss = (1.-.91*page)*(.44+.33*wet+.19*bronze+.24*metal);
	shade += vec3(.248,.094,.018)*source*(.083+luma)*(.85+.47*rise);
	shade += vec3(1.,.49,.115)*source*gloss*rim;
	shade += vec3(.145,.209,.425)*edge*(1.-back)*frost;
	shade += vec3(.32,.46,.88)*flash*(.088+luma*.8+.35*edge);
	shade += vec3(.033,.062,.14)*(.2+edge)*rise*(1.-source);
	if(finish>3.5 && finish<4.5) {
		// Dark silhouette under a brim. No facial marks.
		shade *= .79+.21*smoothstep(.02,.19,luma);
	}
	if(finish>4.5 || (finish>.5 && finish<1.5)) {
		float wave = sin(subject.x*.13-subject.y*.044+clock*5.7);
		float silk = smoothstep(.28,1.,wave);
		shade += COLOR.rgb*silk*(.2+.13*source);
		if (finish < 1.5) {
			float streak = sin(subject.x*.46-subject.y*.22-clock*1.95);
			shade += vec3(.067,.047,.094)*smoothstep(.8,.98,streak)*wet;
		}
	}
	COLOR.rgb = shade;
	if (reflection) {
		float street_y = xy.y-xy.x*.004;
		if (street_y > 782. && street_y < 792.) discard;
		float height = xy.y-floor_y;
		float row = floor(height*.99 + sin(xy.x*.092+clock*1.9)*.24);
		float breakup = fract(45.36*fract(row*.53+floor(xy.x*.038+sin(row*.89+clock*.81)*1.35)*.099));
		float gleam = .75+.23*sin(row*.9+sin(xy.x*.073)+clock*1.7);
		float wave = sin(xy.y*1.82 + sin(xy.x*.14+clock*2.) + clock*1.6);
		float chop = smoothstep(.22,.69,breakup+.22*wave);
		float bands = mix(.88, .09+.91*chop, smoothstep(2.,46.,height));
		float fade = (1.-smoothstep(38.,142.,height))*(street_y < 782. ? .81 : .74);
		vec3 tint = mix(shade*vec3(.72,.53,.59),vec3(.035,.038,.13),.22);
		COLOR.rgb = tint*(.76+.36*breakup);
		COLOR.a = gleam*bands*fade;
	}
}
