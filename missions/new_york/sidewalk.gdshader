shader_type canvas_item;
render_mode unshaded;

// The fourth channel stores the signed direction to the light.
uniform vec4 key;
uniform vec4 prop;
uniform vec4 hem;
uniform float clock = 0.;
uniform float flash = 0.;
uniform float floor_y = 770.;
uniform bool reflection = false;
// Underside tips of a held canopy in street space, and how much of it is
// still over the carrier. Zero for anyone without an umbrella.
uniform vec4 canopy = vec4(0.);
uniform float covered = 0.;
uniform vec4 fold = vec4(0.);
uniform vec2 head;
uniform vec4 forearm;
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
	float rise = smoothstep(14.,98.,floor_y-subject.y);
	vec4 incident = mix(hem,key,rise);
	if(finish>.5 && finish<3.5) incident = prop;
	float source = incident.r;
	float bias = incident.a;
	vec3 hue = incident.rgb / max(source,.01);
	float luma = dot(COLOR.rgb,vec3(.30,.60,.10));
	float edge = smoothstep(.58,.996,abs(side));
	float slope = side * sign(dFdx(side));
	float back = .5+.5*clamp(bias*slope*2.,-1.,1.);
	float rim = edge*back;
	float frost = .23+.63*rise;
	// Keep the middle of each coat dark. Brass and folded silk catch
	// a much tighter rim than the matte front of the newspaper.
	vec3 shade = COLOR.rgb*mix(vec3(.42,.55,.91),vec3(.49,.30,.35)+hue*vec3(.67,.88,1.10),source);
	float wet = pow(.5+.5*sin(subject.x*.145+subject.y*.087-clock*1.74),5.);
	float bronze = smoothstep(.43,.86,COLOR.r)*(1.-smoothstep(.48,.83,COLOR.b));
	float metal = step(1.5,finish)*(1.-step(2.5,finish));
	float page = step(2.5,finish)*(1.-step(3.5,finish));
	float gloss = (1.-.91*page)*(.44+.33*wet+.19*bronze+.24*metal);
	shade += vec3(.248,.136,.047)*incident.rgb*(.083+luma)*(.85+.47*rise);
	shade += vec3(1.,.72,.34)*incident.rgb*gloss*rim;
	shade += vec3(.145,.209,.425)*edge*(1.-back)*frost;
	shade += vec3(.32,.46,.88)*flash*(.088+luma*.8+.35*edge);
	shade += vec3(.033,.062,.14)*(.2+edge)*rise*(1.-source);
	if (covered > 0. && (finish < .5 || finish > 3.5)) {
		// The silk blocks the lamps overhead. Trace each point up toward
		// the light to find whether it reaches the canopy. The shade then
		// fades down the coat as the shop windows fill it in. Light through
		// the red panels keeps a warm cast in the shade.
		vec2 tip = canopy.xy;
		vec2 span = canopy.zw - tip;
		vec2 down = normalize(vec2(-span.y, span.x));
		down *= sign(down.y + .0001);
		float depth = dot(subject - tip, down);
		vec2 toward = subject + vec2(bias * .34 * depth, 0.) - tip;
		float along = dot(toward, span) / max(dot(span, span), 1.);
		float under = smoothstep(-.06, .07, along) * (1. - smoothstep(.93, 1.06, along));
		under *= smoothstep(-3., 3., depth) * (1. - smoothstep(20., 48., depth));
		float veil = covered * under;
		shade *= mix(vec3(1.), vec3(.6, .5, .56), veil);
		shade += vec3(.06, .008, .014) * veil * (.35 + luma);
	}
	if(finish>3.5 && finish<4.5) {
		// Dark silhouette under a brim. No facial marks.
		shade *= .79+.21*smoothstep(.02,.19,luma);
	}
	if (finish > 5.5) {
		// Compress hot cream highlights before the lens adds its bloom.
		// The sleeve stays bright enough to read against the coat.
		float key_gain = smoothstep(.37, 1., source);
		vec3 excess = max(vec3(0.), shade - vec3(.64,.47,.34));
		shade -= excess * vec3(.66,.69,.58) * key_gain;
		if (finish > 6.5 && fold.x > 0.) {
			// A moving reflection from the hotel crosses the crystal as
			// the wrist rotates. This uses the actual cuff in either view.
			vec2 axis = forearm.zw - forearm.xy;
			vec2 dial = subject - forearm.xy - axis * .66;
			float tilt = axis.y / max(1.,length(axis));
			float line = dial.x + .47 * dial.y + 17. * (tilt + .52);
			float crystal = 1. - smoothstep(1.6, 3.3, length(dial));
			shade += incident.rgb * crystal * (1. - smoothstep(.2, 1.55, abs(line))) * .91;
		}
		if (finish < 6.5) {
			// The forearm casts a curved contact shadow across the chest.
			// Sample in the unmirrored coordinate frame so it follows the
			// same moving joint on the pavement.
			vec2 offset = subject - vec2(-bias * 4.,2.35);
			vec2 q = offset - forearm.xy;
			vec2 axis = forearm.zw - forearm.xy;
			float u = clamp(dot(axis,q) / max(.01,dot(axis,axis)), 0., 1.);
			float cuff = 1. - smoothstep(2.3,6.9,length(q - axis*u));
			float collar = 1. - smoothstep(4.,12.,length(offset - head));
			float news = 0.;
			if (fold.x > 0.) {
				vec2 spine = fold.zw - fold.xy;
				vec2 local = offset - fold.xy;
				float along = clamp(dot(local, spine) / max(.01, dot(spine, spine)), 0., 1.);
				news = 1. - smoothstep(2., 9., length(local - along * spine));
			}
			float shade_cut = max(news, max(cuff,collar)) * (.45 + .55 * source);
			shade *= 1. - shade_cut * vec3(.47,.55,.35);
		}
	}
	if ((finish>4.5 && finish<5.5) || (finish>.5 && finish<1.5)) {
		float wave = sin(subject.x*.13-subject.y*.044+clock*5.7);
		float silk = smoothstep(.28,1.,wave);
		shade += COLOR.rgb*silk*(.2+.13*source);
		if (finish < 1.5) {
			float streak = sin(subject.x*.46-subject.y*.22-clock*1.95);
			shade += vec3(.067,.047,.094)*smoothstep(.8,.98,streak)*wet;
		}
	}
	// Wet newsprint darkens from the edge touching the street. Keep
	// the type readable where the marquee catches the raised folds.
	if (page > .5) {
		float damp = 1. - smoothstep(.3, 7.5, floor_y - subject.y);
		shade *= mix(vec3(1.), vec3(.51, .52, .68), damp);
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
