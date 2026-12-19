shader_type canvas_item;
render_mode unshaded;
uniform float clock;
uniform float elapsed;
uniform float drums[6];
uniform float blade = 1.;
uniform vec3 panels = vec3(1.);
uniform vec3 lounge = vec3(1.);
uniform vec3 wash = vec3(1.);
uniform vec2 drift;
uniform bool front;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

float hash21(vec2 p) {
	vec3 q = fract(p.xyx*vec3(.1031,.103,.0973));
	q += dot(q, q.zyx+31.32);
	return fract((q.x+q.y)*q.z);
}

float halo(vec2 offset,vec2 radius) {
	vec2 d = offset / radius;
	float r = dot(d,d);
	return (1.-smoothstep(.9,4.,r))/(1.+r*1.35);
}

float falloff(vec3 lights, float x, vec2 transitions, float feather) {
	vec2 f = smoothstep(transitions-feather, transitions+feather,vec2(x));
	return mix(mix(lights.x,lights.y,f.x),lights.z,f.y);
}

vec3 shadow(vec3 ink,float lit) {
	float tone = dot(ink,vec3(.32,.56,.12));
	vec3 moon = vec3(.043,.061,.13)+vec3(.11,.18,.27)*tone;
	return mix(moon,ink,lit);
}

vec3 cedar(vec3 ink) {
	float wet = halo(at-vec2(1092,128),vec2(62,64))*panels.x;
	ink += vec3(.23,.079,.002)*wet;
	ink += vec3(.14,.042,.001)*panels.y*halo(at-vec2(1189,96),vec2(86,124));
	ink += vec3(.171,.057,.011)*panels.z*halo(at-vec2(1497,96),vec2(73,148));
	if (!front) {
		float x = at.x+6.*sin(at.y*.71)+3.*sin(at.y*.08);
		float tooth = hash21(floor(vec2(x*.38,at.y*2.)));
		ink += vec3(.095,.078,.049)*(tooth-.5);
		float glow = halo(at-vec2(1100.,175.),vec2(37.,71.));
		glow += halo(at-vec2(1269.,123.),vec2(69.,90.));
		glow += halo(at-vec2(1460.,125.),vec2(83.,108.));
		ink *= vec3(.84,.8,.85) + glow*vec3(.36,.30,.15);
		ink += vec3(.09,.018,.007)*halo(at-vec2(1273.,121.), vec2(40.,72.));
		ink = shadow(ink,falloff(panels,at.x,vec2(1130,1340),76.));
	}
	return ink;
}

vec3 club(vec3 ink) {
	float left = halo(at-vec2(1059,279),vec2(54,50));
	float mid = halo(at-vec2(1324,344),vec2(33,39));
	float right = halo(at-vec2(1438,344),vec2(32,40));
	float lamps = dot(lounge,vec3(left,mid,right));
	ink += lamps*vec3(.27,.08,.018);
	float warm = falloff(lounge,at.x,vec2(1189,1381),53.);
	if (!front) {
		float y = clamp((at.y-258.)/117.,0.,1.);
		float x = at.x + (at.y-258.)*(.06+.11*sin(clock*.44));
		float beam = 1.-smoothstep(8.+y*40.,19.+y*92.,abs(x-1280.));
		float foot = halo(at-vec2(1262.,357.),vec2(75.,42.));
		float pulse = .067*sin(clock*.89) + .92;
		float cloud = halo(at-vec2(1372.,298.),vec2(87.,68.));
		float spill = halo(at-vec2(1071.,320.),vec2(47.,35.));
		ink *= mix(vec3(.66,.72,.89),vec3(1.1,.97,1.13),clamp(lamps+foot+.4*cloud,0.,1.));
		ink += vec3(.18,.067,.084)*pulse*beam*(.58+.28*y);
		ink += vec3(.24,.016,.058)*(foot+.94*cloud+spill);
		ink = shadow(ink,warm);
	}
	return ink;
}

// Each washer has its own phase and failure time. A damaged door stops
// the load first, then leaks suds through the split into a widening pool.
vec3 laundry(vec3 ink) {
	vec2 axis = vec2(mod(at.x-954.,41.)-20.,at.y-507.);
	int column = int(floor((at.x-954.)/41.));
	float start = drums[column];
	float age = max(0.,elapsed-start);
	float turn = clock;
	if (start >= 0.) turn = start + .19*(1.-exp(-age*5.2));
	float radius = dot(axis,axis);
	if (radius < 152.) {
		float n = float(column);
		float cycle = turn*(2.6+sin(n))*mix(-1.,1.,mod(n,2.))+n*.74;
		float phase = dot(axis,vec2(sin(cycle),cos(cycle)))+sin(axis.y*.71);
		float folds = smoothstep(.0,6.,phase)*(1.-smoothstep(50.,113.,radius*.5));
		ink += vec3(.103,.24,.249)*folds;
		ink += vec3(.16,.33,.43)*smoothstep(3.,13.,axis.y);
	}
	if (start >= 0.) {
		float drop = axis.y;
		float flow = smoothstep(.03,.47,age)*(1.-smoothstep(4.,8.,age));
		if(drop > 0. && drop < 38. && drop < age*120.) {
			float jet = sin(drop*.23 - clock*5.)*.6;
			float stream = abs(axis.x - jet) / (2.+drop*.049);
			float foam = .44 + .3*sin(drop*.83-clock*16.) + .19*cos(axis.x*2.);
			ink = mix(ink,vec3(.56,.94,1.),(1.-smoothstep(.6,1.1,stream))*flow*foam);
		}
		float puddle = smoothstep(.27,2.4,age) * 18.;
		float ripple = length(vec2(axis.x, (axis.y-38.)*4.));
		float edge = .5 + .5*cos(.62*ripple - 10.*clock);
		float wave = (1.-smoothstep(puddle*.7,puddle+.1,ripple))*step(.3,age);
		ink = mix(ink,vec3(.54,.94,.98),wave*(.31+.55*flow*edge));
		if (abs(axis.x)<6. && abs(axis.y+26.)<2.) ink = vec3(.1,.11,.2);
	}
	return ink;
}

vec3 cleaners(vec3 ink) {
	float key = wash.x*halo(at-vec2(1001,437),vec2(88,49));
	key += wash.y*halo(at-vec2(1220,437),vec2(96,57));
	ink *= vec3(.94,.96,.94);
	ink += vec3(.043,.187,.213)*key;
	ink += vec3(.125,.046,.012)*wash.z*halo(at-vec2(1447,516),vec2(36,41));
	if (!front) {
		if (at.x>=954. && at.x<1200. && at.y > 475.) ink = laundry(ink);
		float h = smoothstep(435.,536.,at.y);
		float pool = smoothstep(0.,25.,min(at.x-948.,1350.-at.x));
		float spill = halo(at-vec2(1447,516),vec2(31,35));
		ink *= mix(vec3(.74,.83,.87),vec3(1.04,1.02,1.),clamp(key+spill+.16*h,0.,1.));
		ink += pool*h*vec3(.02,.019,.032);
		ink = shadow(ink,falloff(wash,at.x,vec2(1110,1363),42.));
	}
	return ink;
}

void fragment() {
	vec3 ink = COLOR.rgb;
	if (at.x < 1531.) {
		if (at.y<217.) ink = cedar(ink);
		else if (at.y <399.) ink = club(ink);
		else if (at.y <569.) ink = cleaners(ink);
	}
	if (front) {
		if (at.x>=1520. && at.x<1579. && at.y>227. && at.y<389.) {
			ink = shadow(ink,blade);
		}
		// Rain beads catch the shop lights at the lip of the roof.
		if (at.y<77. || (at.y>=209. && at.y<=245.) || (at.y>=390. && at.y<=418.)) {
			float line = sin(at.x*.77+at.y*.33);
			float tile = .41 + .59*pow(abs(sin(at.x*.124+at.y*.072)),7.);
			ink *= vec3(.69,.78,.91)+tile*.19;
			ink += tile * vec3(.04,.075,.131) * (.4+.6*sin(at.x*.035));
			float ripple = sin(.21*at.x-.46*at.y-clock*4.);
			float drop = smoothstep(1.86,2.,line+ripple);
			ink += (.28*drop + hash21(floor(at*.75))*.035)*vec3(.56,.76,1.);
		}
		float key = falloff(panels,at.x,vec2(1130,1340),80.);
		if (at.y>217.) key = falloff(lounge,at.x,vec2(1189,1381),56.);
		if (at.y>396.) key = falloff(wash,at.x,vec2(1110,1363),42.);
		if (at.x<1514. && at.y>72.) {
			ink *= mix(vec3(.31,.53,.92),vec3(1.),key);
		}
		float angle = at.x + at.y*.32 + drift.x * 35.;
		float glint = max(0.,1.-abs(sin(angle*.013))*5.);
		ink += vec3(.028,.032,.058)*glint;
	}
	ink += blade * vec3(.185,.036,.022) * halo(at-vec2(1548,306),vec2(64,139));
	float grit = hash21(floor(at*1.45))-.5;
	COLOR.rgb = ink + grit*.031;
}
