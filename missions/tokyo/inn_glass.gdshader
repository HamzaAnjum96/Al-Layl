shader_type canvas_item;
render_mode unshaded;
// One transparent sheet per opening. The reflected street moves across each
// cut of glass with the eye, while water runs in local window coordinates.
uniform vec2 drift;
uniform vec2 beam;
uniform float clock;
uniform float blade;
#include "res://missions/tokyo/inn_power.gdshaderinc"
uniform vec3 panels = vec3(1.);
uniform vec3 lounge = vec3(1.);
uniform vec3 wash = vec3(1.);
uniform vec2 room_offset;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

float hash(vec2 p) {
	vec3 q = fract(p.xyx*vec3(.1031,.103,.0973));
	q += dot(q,q.zyx+31.32);
	return fract((q.x+q.y)*q.z);
}

float shine(float a, float width) {
	float t = a / width;
	return 1. / (1. + t*t);
}

// Drops cling to the same track even during a pan. A short tail only forms
// under the moving beads. The backlit edge is opposite the shaded lip.
vec2 rivulet(vec2 p) {
	float col = floor(p.x/12.);
	float seed = hash(vec2(col,15.));
	float rate = 7. + seed*28.;
	// Viscous creep can stall, but cannot climb back up the glass.
	float flow = rate*(clock + .54*sin(clock*1.7 + seed*37.));
	vec2 v = vec2(p.x, p.y - flow - seed*127.);
	vec2 uv = mod(v,vec2(12.,93.));
	float jitter = hash(floor(v / vec2(12.,93.)));
	float wiggle = sin(p.y*.084 + seed*35.) + .52*cos(p.y*.15);
	float axis = uv.x - 2. - jitter * 8. + .54*wiggle;
	vec2 bead = vec2(axis,(uv.y-62.)*.52);
	float r = dot(bead,bead) / (.14 + seed*.94);
	float thread = smoothstep(8.+jitter*42.,62.,uv.y)*step(uv.y,62.);
	thread *= 1. - smoothstep(.04,.64,abs(axis));
	float lip = 1.-smoothstep(.18,1.14,r);
	// Fine mist collects between the running drops, especially under the hood.
	vec2 mist = p/vec2(5.,9.);
	float lens = hash(floor(mist)+vec2(2.,73.));
	vec2 c = fract(mist)-.24-.52*vec2(lens,fract(lens*87.));
	c *= vec2(5.,8.);
	float beadlet = (1.-smoothstep(.026,.43,dot(c,c)))*smoothstep(.72,1.,lens);
	float pin = beadlet*smoothstep(-.2,.15,c.y);
	return vec2(lip*smoothstep(-.67,.4,bead.y)+.41*thread+pin*.87,lip+.19*thread+.71*beadlet);
}

vec3 reflection(vec2 coord, float height) {
	// Reflections of apartments across the street, broken at the mullions.
	vec2 cell = coord / vec2(24.,1.);
	float roof = 75. - 64.*hash(vec2(floor(cell.x),19.));
	float shade = smoothstep(roof,roof+1.5,coord.y);
	vec2 grid = vec2(cell.x*5.,coord.y*.18);
	vec2 d = abs(fract(grid)-.5);
	float window = hash(floor(grid));
	float pixel = 1. - smoothstep(.11,.38,max(d.x,d.y));
	vec3 windows = mix(vec3(.32,.56,1.),vec3(1.,.53,.28),step(.91,window));
	// A few floors reflect banks of warm windows. Keep most of the
	// silhouette quiet so the person behind the sheet still reads.
	float active_window = step(.85,window);
	float dark = step(.73,hash(vec2(floor(cell.x),87.)));
	vec3 building = vec3(.04,.09,.29) + windows*pixel*active_window*(.71+.52*dark);
	building += vec3(.21,.29,.62)*(1.-smoothstep(.24,1.35,abs(coord.y-roof-1.)));
	vec3 sky = mix(vec3(.16,.25,.52),vec3(.28,.53,.99),height);
	return mix(sky,building,shade);
}

void fragment() {
	bool suite = at.y < 215.;
	bool club = at.y > 220. && at.y < 400.;
	float top = suite ? 79. : (club ? 243. : 420.);
	float floor_y = suite ? 211. : (club ? 390. : 556.);
	float y = at.y - top;
	float v = y / (floor_y - top);
	float x = at.x - room_offset.x;
	float key = suite ? bay_light(panels,x,0) : (club ? bay_light(lounge,x,1) : bay_light(wash,x,2));
	vec2 bead = rivulet(at);
	float tilt = COLOR.r;
	float edge_x = min(COLOR.g, 1.-COLOR.g)*COLOR.b*256.;
	float seal = 1.-smoothstep(.25,12.,edge_x);
	float left = at.x + drift.x*28. + 13.*tilt + .45*seal;
	float angle = left + y*.36 + 11.*sin(y*.014);
	float blue = shine(mod(angle,219.)-52.,17.);
	float streak = shine(mod(angle,219.)-31.,1.5);
	float edge = max(1.-smoothstep(0.,24.,y),smoothstep(.89,1.,v));
	vec2 ray = vec2(left, y + 13.*drift.y + .038*(left-1220.));
	vec3 tint = reflection(ray,v);
	float lip = shine(y-13.-.012*(left-1200.),.56);
	tint += vec3(.49,.73,1.)*lip;
	float fog = .14 * smoothstep(.78,1.,v);
	float sheen = .056 + .052*tilt + .19*blue + .18*streak;
	// Reflections dominate a dark interior. Backlit paper transmits
	// much more than the recessed stage or an unlit room.
	float transmission = key * (suite ? .73 : .36);
	float alpha = sheen*(1.-transmission) + .135*edge + fog + .22*bead.y;
	alpha += .095*(1.-key)*(.36+blue) + .22*seal;
	vec3 col = tint * (.74 + .18*blue);
	col += vec3(.23,.36,.62)*(blue+.51*streak);
	col += vec3(.34,.58,.75)*fog;
	col *= 1. - .62*edge;
	// The two surfaces of the laminated pane separate the image of
	// the moonlit roof opposite. A slit of cold sky peeks between them.
	float cut = mod(angle,219.);
	float silver = (1.-smoothstep(0.,1.5,abs(cut-29.)))
		+ .41*(1.-smoothstep(.0,.83,abs(cut-24.)));
	float fade = smoothstep(.01,.25,v)*(1.-smoothstep(.56,.93,v));
	col += vec3(.28,.48,.84)*silver*fade;
	col *= 1.-.66*seal;
	float meniscus = shine(edge_x-4.7,.58);
	col += vec3(.31,.48,.88)*meniscus*(.28+.75*blue+.13*sin(2.1*at.y));
	// The red sign lies almost flush with the right edge of the window.
	float red = blade * (shine(left-1494.,6.) + .18*shine(left-1481.,2.))*shine(at.y-310.,94.);
	col += vec3(1.,.16,.08)*red;
	alpha += .19*red;
	// The approaching train briefly skims the pane beside the washers.
	if (beam.y > 0. && at.y > 412.) {
		vec2 line = vec2(left-beam.x, at.y-467.-tilt*13.);
		float keylight = shine(line.x,28.)*shine(line.y,6.);
		float flare = shine(line.x,97.)*shine(line.y,1.15);
		float pass = (keylight + .57*flare) * beam.y;
		col += vec3(1.,.75,.47)*pass;
		alpha += .26*pass;
	}
	vec3 rim = suite ? vec3(1.,.77,.38) : (club ? vec3(1.,.45,.53) : (at.x < 1350. ? vec3(.39,1.,.91) : vec3(1.,.66,.24)));
	// Warm on the room side, cyan on the cold side. The broad shadow
	// beneath each running bead stops the water disappearing on paper.
	col *= 1.-.62*bead.y;
	col += mix(vec3(.35,.54,.9),rim,key)*bead.x*1.86;
	col += vec3(1.1)*bead.x*bead.x;
	COLOR = vec4(col, clamp(alpha,0.,.69));
}
