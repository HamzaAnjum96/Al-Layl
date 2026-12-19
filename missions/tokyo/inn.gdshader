shader_type canvas_item;
render_mode unshaded;
uniform float clock;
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
	ink += vec3(.17,.049,.004)*wet;
	ink += vec3(.093,.038,.011)*panels.y*halo(at-vec2(1189,96),vec2(86,124));
	ink += vec3(.171,.057,.011)*panels.z*halo(at-vec2(1497,96),vec2(73,148));
	if (!front) {
		float x = at.x+6.*sin(at.y*.71)+3.*sin(at.y*.08);
		float tooth = hash21(floor(vec2(x*.38,at.y*2.)));
		ink += vec3(.073,.067,.031)*(tooth-.5);
		ink = shadow(ink,falloff(panels,at.x,vec2(1130,1340),76.));
	}
	return ink;
}

vec3 club(vec3 ink) {
	float left = halo(at-vec2(1059,279),vec2(85,71));
	float mid = halo(at-vec2(1324,344),vec2(49,51));
	float right = halo(at-vec2(1438,344),vec2(49,51));
	float lamps = dot(lounge,vec3(left,mid,right));
	ink += lamps*vec3(.22,.023,.016);
	float warm = falloff(lounge,at.x,vec2(1189,1381),56.);
	if (!front) {
		float x = at.x + (at.y-239.)*(.57+.36*sin(clock*.61));
		float beam = 1.-smoothstep(8.,62.,abs(x-1250.-32.*cos(clock*.76)));
		float y = smoothstep(250.,385.,at.y);
		float sparkle = .57+.18*sin(at.x*.147+clock*2.3)+.11*sin(at.y*.26);
		ink += vec3(.15,.048,.141)*beam*(.64+y*.25);
		ink += vec3(.125,.025,.054)*sparkle*y;
		ink = shadow(ink,warm);
	}
	return ink;
}

vec3 cleaners(vec3 ink) {
	float key = wash.x*halo(at-vec2(1001,437),vec2(88,49));
	key += wash.y*halo(at-vec2(1220,437),vec2(96,57));
	ink *= vec3(.96,1.,.89);
	ink += vec3(.031,.203,.186)*key;
	ink += vec3(.215,.091,.02)*wash.z*halo(at-vec2(1447,516),vec2(36,41));
	if (!front) {
		if (at.x>954. && at.x<1200.) {
			// Moving folds of cloth are visible only through the six drum windows.
			vec2 axis = vec2(mod(at.x-954.,41.)-20.,at.y-507.);
			float radius = dot(axis,axis);
			if (radius < 152.) {
				float column = floor((at.x-954.)/41.);
				float cycle = clock*(2.6+sin(column))*mix(-1.,1.,mod(column,2.))+column*.74;
				float phase = dot(axis,vec2(sin(cycle),cos(cycle)))+sin(axis.y*.71);
				float folds = smoothstep(.0,6.,phase)*(1.-smoothstep(50.,113.,radius*.5));
				ink += vec3(.123,.24,.266)*folds;
			}
		}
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
