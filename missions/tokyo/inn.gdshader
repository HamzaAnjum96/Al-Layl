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
uniform vec3 plane = vec3(0.,0.,1.);
uniform vec3 sources;
uniform vec3 spots = vec3(1.);
uniform bool front;
varying vec2 at;

void vertex() {
	vec2 world = (MODEL_MATRIX * vec4(VERTEX, 0., 1.)).xy;
	at = front ? VERTEX : (world-plane.xy)*plane.z;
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

#include "res://missions/tokyo/inn_power.gdshaderinc"

vec3 shadow(vec3 ink,float lit) {
	float tone = dot(ink,vec3(.32,.56,.12));
	vec3 moon = vec3(.043,.061,.13)+vec3(.09,.136,.211)*tone;
	return mix(moon,ink,lit);
}

// The saturated paints take colour differently. Rice paper transmits the
// lamp behind it. The timber lattice and furniture sit in front of it.
vec3 cedar(vec3 ink) {
	float practical = halo(at-vec2(1092,128),vec2(42,54))*panels.x;
	practical += halo(at-vec2(1189,96),vec2(64,68))*panels.y;
	practical += halo(at-vec2(1497,96),vec2(62,82))*panels.z;
	if (front) return ink + vec3(.19,.067,.008)*practical;

	float paper = smoothstep(.27,.74,ink.r);
	float lamp = bay_light(panels,at.x,0);
	float shade = smoothstep(75.,123.,at.y)*(1.-smoothstep(163.,194.,at.y));
	float screen = .90*halo(at-vec2(1064,148),vec2(50,69));
	screen += halo(at-vec2(1190,143),vec2(61,71));
	screen += halo(at-vec2(1387,136),vec2(94,67));
	float diffuse = shade*(.13+screen*1.04);
	vec3 gold = ink*vec3(1.04,.802,.65) + vec3(.154,.23,.162)*diffuse;
	vec3 colour = mix(ink*vec3(.72,.62,.8),gold,paper);
	colour += vec3(.153,.086,.023)*practical*(.23+.77*paper);
	// Raking light through the door onto the boards, broken at each stile.
	float floor_mask = smoothstep(187.,197.,at.y);
	float strips = abs(fract((at.x+.38*(at.y-192.))/63.)-.5);
	float step_light = floor_mask*(1.-smoothstep(.41,.51,strips));
	colour += vec3(.34,.21,.057)*step_light*paper*(.45+.55*screen);
	float grain = hash21(floor(vec2(at.x*.51+sin(at.y*.65),at.y*1.6)));
	colour += vec3(.077,.066,.053)*(grain-.5)*paper;
	return shadow(colour,lamp);
}

vec3 club(vec3 ink) {
	float left = halo(at-vec2(1059,279),vec2(45,43));
	float mid = halo(at-vec2(1324,344),vec2(23,23));
	float right = halo(at-vec2(1438,344),vec2(26,23));
	float lamps = dot(lounge,vec3(left,mid,right));
	if (front) return ink + lamps*vec3(.17,.058,.028);

	float warm = bay_light(lounge,at.x,1);
	float head = halo(at-vec2(1072,318),vec2(66,55));
	float stage = halo(at-vec2(1320,315),vec2(103,71));
	float booth = halo(at-vec2(1400,311),vec2(65,65));
	float wall = smoothstep(250.,282.,at.y)*(1.-smoothstep(332.,346.,at.y));
	float haze = (head+.65*stage+.67*booth)*wall;
	vec3 dye = ink*vec3(.84,.78,.91);
	dye += vec3(.28,.079,.12)*haze + vec3(.19,.059,.012)*lamps;
	dye += vec3(.115,.029,.032)*halo(at-vec2(1300.,368.),vec2(134.,8.));
	if (at.x < 1124.) {
		// Warm transmission through silk. Leave the ink boughs and
		// velvet in silhouette and roll the light off at the seat.
		float dye_mask = smoothstep(.37,.72,ink.r);
		float sun = halo(at-vec2(1075.,304.),vec2(58.,39.));
		float sheen = hash21(floor(at*vec2(1.7,.54)));
		dye += vec3(.11,.235,.084)*sun*dye_mask;
		dye += vec3(.095,.061,.04)*(sheen-.5)*dye_mask;
		// A moving, broken strip of amber on the floor under the lantern.
		float glint = halo(at-vec2(1059.,379.),vec2(22.,6.));
		float grain = abs(sin(.24*at.x+sin(2.4*at.y)+.13*clock));
		dye += vec3(.35,.12,.052)*glint*(.18+.82*grain);
	}
	// The three small bulbs are brightest at the lip of their barn doors.
	if (at.y < 287. && at.x > sources.x-28. && at.x < sources.z+28.) {
		int slot = int(at.x > .5*(sources.y+sources.z)) + int(at.x > .5*(sources.x+sources.y));
		vec2 d = at - vec2(sources[slot],267.);
		float lit = spots[slot];
		float face = halo(d,vec2(7.1,2.1));
		dye += vec3(.87,.24,.116)*lit*(face + .56*halo(d,vec2(15.,9.)));
	}
	return shadow(dye,warm);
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

// Fluorescent strips have broad rectangular footprints. The enamel takes
// a second, narrower highlight, while the black rubber stays dark.
float strip(float x) {
	vec2 d = at-vec2(x,437.);
	d.x = max(abs(d.x)-41.,0.);
	return halo(d,vec2(76.,65.));
}

vec3 cleaners(vec3 ink) {
	float key = wash.x*strip(1001.) + wash.y*strip(1220.);
	float spill = wash.z*halo(at-vec2(1447,516),vec2(42,39));
	if (front) return ink + vec3(.03,.14,.14)*key + vec3(.157,.069,.011)*spill;
	if (at.x>=954. && at.x<1200. && at.y > 475.) ink = laundry(ink);

	float blue = 1.-smoothstep(1342.,1352.,at.x);
	float enamel = smoothstep(.12,.59,ink.g);
	float wall = smoothstep(422.,454.,at.y)*(1.-smoothstep(510.,549.,at.y));
	// Keep the shelf labels and machine control strips dark enough to read.
	float lip = smoothstep(451.,464.,at.y)*(1.-smoothstep(469.,490.,at.y));
	float occlusion = lip*smoothstep(1226.,1241.,at.x)*(1.-smoothstep(1292.,1300.,at.x));
	vec3 aqua = ink*vec3(.84,.875,.87);
	aqua += vec3(.127,.18,.16)*key*(.21+.79*enamel);
	aqua += vec3(.045,.127,.095)*wall*(.28+.72*enamel);
	aqua += vec3(.032,.117,.08)*halo(at-vec2(1070,462),vec2(82,35));
	aqua += vec3(.063,.131,.124)*halo(at-vec2(1263,486),vec2(58,58));
	aqua *= 1.-.23*occlusion;
	// Light passing the lower edge of the blind on the office wall.
	float bounce = halo(at-vec2(1392,503),vec2(52,39));
	vec3 office = ink*vec3(1.,.96,.9) + vec3(.25,.147,.023)*spill;
	office += vec3(.22,.11,.028)*bounce;
	float power = bay_light(wash,at.x,2);
	return shadow(mix(office,aqua,blue),power);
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
		float key = bay_light(panels,at.x,0);
		if (at.y>217.) key = bay_light(lounge,at.x,1);
		if (at.y>396.) key = bay_light(wash,at.x,2);
		if (at.x<1518. && at.y>72.) {
			ink *= mix(vec3(.31,.53,.92),vec3(1.),key);
		}
		// Wet gallery rails pick up a broken strip of the colour behind them.
		float rail = 1.-smoothstep(.38,1.66,abs(at.y-(at.y<310. ? 175.:521.)));
		vec3 tint = at.y<310. ? vec3(1.,.62,.18) : vec3(.27,.9,.97);
		if (at.x>1350. && at.y>310.) tint = vec3(1.,.52,.16);
		ink += tint*rail*key*(.074+.19*smoothstep(.05,.89,sin(.083*at.x)));
		float angle = at.x + at.y*.32 + drift.x * 35.;
		float glint = max(0.,1.-abs(sin(angle*.013))*5.);
		ink += vec3(.028,.032,.058)*glint;
	}
	ink += blade * vec3(.185,.036,.022) * halo(at-vec2(1548,306),vec2(64,139));
	float grit = hash21(floor(at*1.45))-.5;
	COLOR.rgb = ink + grit*.031;
}
