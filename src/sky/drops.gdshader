shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform vec2 extent = vec2(1600.,900.);
uniform vec4 ink : source_color = vec4(.65,.83,1.,1.);
uniform float clock;
uniform float apron;
uniform float sky_bleed = 0.;
uniform vec2 parallax;
uniform float breeze;
uniform float strength;
// The city has a much deeper field. Attenuate rain across the narrow
// guest windows. Keep the streaks bright on the open streets and sky.
uniform bool avenue = false;
uniform bool rooftop = false;
// A broken ramen sign still identifies the Tokyo rain bank.
uniform float ramen = -1.;
uniform vec4 practicals;
uniform vec3 counter;
uniform vec4 stair_lights;
uniform float neon_blade;
uniform float speed;
uniform vec4 pools[4];
// Each lens has a centre, a signed direction and a live intensity.
uniform vec4 lenses[2];
uniform vec4 avenue_lamps[4];
uniform vec4 pharmacy;
uniform vec4 express;
uniform vec3 suite;
uniform vec3 lounge;
uniform vec3 wash;
uniform vec2 bays_offset;
// Source in scene coordinates and current sky exposure, including reduced flashes.
uniform vec3 backlight = vec3(0.);
#include "res://missions/tokyo/inn_power.gdshaderinc"
uniform sampler2D stage_glow : hint_default_black, filter_linear, repeat_disable;
uniform vec2 crescent = vec2(420.,177.);
varying float heat;
varying float blur;

// All of a streak's vertices sample the same scene-space lights. The
// copper section therefore travels along with the drop as it crosses a lamp.
float catch_light(vec2 head, vec4 pool) {
	vec2 q = (head-pool.xy) * vec2(1.,.86) * pool.z;
	return (1.-smoothstep(.015,1.,dot(q,q))) * pool.w;
}

// Silver light enters through the open arc of sky to the left of the
// gatehouse. The palm, the roof and the face of the quay stay dark.
float moonlight(vec2 at) {
	vec2 p = at-crescent;
	float arc = smoothstep(-384.,-210.,p.x)*(1.-smoothstep(355.,555.,p.x));
	float lid = smoothstep(-225.,-87.,p.y+p.x*.21);
	float roof = 1.-smoothstep(770.,898.,at.x);
	float quay = 1.-smoothstep(733.,782.,at.y+.053*at.x);
	return arc*lid*roof*quay;
}

float beam(vec2 p, vec4 lens) {
	vec2 ray = p-lens.xy;
	float distance = ray.x*lens.z;
	float reach = 1.-smoothstep(33.,207.,distance);
	float width = 8.+.17*max(distance,0.);
	float cone = 1.-smoothstep(.24,1.,abs(ray.y-.06*distance)/width);
	return lens.w*reach*cone*smoothstep(-11.,7.,distance);
}

void vertex() {
	float id = VERTEX.x + VERTEX.y * 3.41;
	float phase = fract(id * .56213);
	float depth = fract(id * .02579);
	float near_field = smoothstep(.875,1.,depth);
	float rate = speed * mix(.60,1.35,depth) * (.88+.24*phase);
	float fall = VERTEX.y/extent.y + clock*rate;
	// Keep even the tail of the longest foreground blade outside the
	// frame at the instant its head wraps back up to the sky.
	float travel = extent.y + 204. + sky_bleed;
	float flight = fract(fall) * travel - 80. - sky_bleed;
	// Integrating each gust from the moment the drop entered avoids
	// the whole sheet pivoting about its top edge as the wind changes.
	float elapsed = fract(fall) / rate;
	// Integral of the two frequencies in Breeze.pulse. Each drop has
	// a fixed entry coordinate, so its slope and accumulated displacement
	// agree even after a long pause, a sharp gust or a seek.
	float spread = extent.x+174.+2.*apron;
	float start = mod(VERTEX.x + floor(fall)*(267.+143.*phase), spread)-87.-apron;
	vec2 omega = vec2(1.72, 3.01);
	vec2 wave = (clock + (start-800.)/990.)*omega + vec2(-.65,.46);
	vec2 amp = vec2(.155,.095) * (breeze/.75);
	float steady = breeze + .043*(phase-.5) + .032*(depth-.5);
	float slope = steady + dot(amp, sin(wave));
	float curl = travel*rate*dot(amp/omega, cos(wave-omega*elapsed)-cos(wave));
	float x = mod(start+87.+apron+flight*steady+curl,spread)-87.-apron;
	vec2 head = vec2(x,flight) + parallax*(1.-depth*depth*2.56);
	// Fine silver threads in the distance, sharp blades on the playing
	// plane and just a few soft, longer strokes close to the scope.
	float span = (mix(18.,57.,depth*depth) + near_field*35.) * (.84+.35*phase);
	float width = mix(6.5,11.5,depth) + near_field*10.;
	float focus = smoothstep(1.,4.,length(MODEL_MATRIX[0].xy));
	if (ramen >= 0.) {
		span *= mix(.91,.57,focus);
		width *= mix(.79,.51,focus);
	}
	if (avenue) {
		span *= .86;
		width *= .63;
	}
	if (rooftop) { width *= .68; span *= .79; }
	float last = (1.-UV.y)*span;
	VERTEX = head + vec2((UV.x-.5)*width-last*slope,-last);
	float lantern = catch_light(head,pools[0]) + catch_light(head,pools[1])
		+ catch_light(head,pools[2]) + catch_light(head,pools[3]);
	float lamp = beam(head,lenses[0]) + beam(head,lenses[1]);
	if (ramen >= 0.) lamp *= 1.-smoothstep(478.,535.,head.x);
	if (avenue) {
		// The elevated track crosses in front of the shops. The street
		// lamps remain visible below it, including during a power cut.
		if (head.y > 441.) {
			lantern += catch_light(head,avenue_lamps[0])+catch_light(head,avenue_lamps[1])
				+catch_light(head,avenue_lamps[2])+catch_light(head,avenue_lamps[3]);
		}
		lamp += beam(head,express);
	}
	// One vertex tap per corner instead of shading every pixel in a
	// streak. It samples the same windows and pools as the cast.
	vec3 light = textureLod(stage_glow, clamp(head/extent,vec2(0.),vec2(1.)),0.).rgb;
	float amber = max(0.,light.r-.67*light.b);
	float warm = max(lantern+lamp,amber);
	float silver = moonlight(head);
	// The new stretch of open river receives blue light from the west.
	silver=max(silver,.61*(1.-smoothstep(-148.,89.,head.x)));
	float visible = max(silver, smoothstep(.055,.35,warm));
	visible *= 1.-smoothstep(736.,788.,head.y+.053*head.x);
	if (avenue) {
		float hotel = smoothstep(421.,573.,head.x)*(1.-smoothstep(1520.,1655.,head.x));
		float floor = smoothstep(0.,108.,head.y)*(1.-smoothstep(613.,687.,head.y));
		visible = (.66 + .25*depth - .43*hotel*floor)*(1.-smoothstep(742.,817.,head.y));
	}
	heat = smoothstep(.06,.86,warm) * (1.-.7*near_field);
	float flare = pow(.5+.5*sin(clock*2.21 + phase*37.+fract(fall)*7.1),6.);
	blur = near_field + .24 * (1.-smoothstep(.06,.38,depth));
	float opacity = mix(.32,.65,depth) * (.53+.57*phase+.38*flare) * (1.-.69*near_field);
	// On a long lens foreground streaks soften, keeping the letter legible.
	opacity *= mix(1.,.72-.34*near_field,focus);
	if (avenue) opacity *= mix(.8,.39,focus);
	vec3 dye = ink.rgb;
	if (avenue) {
		vec2 neon = head;
		neon.y = pharmacy.y + .39*(head.y-pharmacy.y);
		float red = catch_light(neon,pharmacy);
		dye = mix(dye,vec3(1.,.21,.26),red);
		visible = min(1.,visible+.27*red+.39*warm);
	}
	if (rooftop) {
		// Use the same moving cone as the operator, the courier and the
		// clay. Keep the roofs legible in the brief dark after a lamp hit.
		float hot = clamp(1.28*light.r,0.,1.);
		float back = smoothstep(.015,.65,silver);
		float alert = smoothstep(.20,.53,light.r-light.g);
		float distant = 1.-smoothstep(230.,545.,head.y);
		float paving = 1.-smoothstep(683.,742.,head.y);
		dye = mix(vec3(.47,.60,1.),vec3(.84,.95,1.),back);
		dye = mix(dye,vec3(1.,.30,.08),alert);
		heat = hot*(1.-.88*alert);
		visible = (.22+.21*depth+.18*back+.11*distant+.49*hot)*paving;
		opacity *= mix(.8,.39,focus);
	}
	if (ramen >= 0.) {
		// Tint in the vertex stage. A tube outage immediately removes
		// its colour, without a light map or another screen sample.
		// Sample the same bay as the glazing behind this drop. The
		// narrow partition keeps the office independent of the laundry.
		vec2 p = head - bays_offset;
		vec3 tint = vec3(ramen * catch_light(head, vec4(875.,647.,1./109.,1.)),0.,0.);
		float room = 0.;
		if (p.x>914. && p.x<1532. && p.y<581.) {
			float edge = smoothstep(914.,953.,p.x)*(1.-smoothstep(1484.,1532.,p.x));
			if (p.y<228.) {
				room = edge * bay_light(suite,p.x,0) * smoothstep(50.,103.,p.y)
					* (1.-smoothstep(182.,228.,p.y));
			} else if (p.y<406.) {
				tint.y = edge * bay_light(lounge,p.x,1) * smoothstep(228.,259.,p.y)
					* (1.-smoothstep(363.,406.,p.y));
			} else {
				float key = edge * bay_light(wash,p.x,2) * smoothstep(406.,441.,p.y)
					* (1.-smoothstep(528.,581.,p.y));
				room = key * smoothstep(1343.,1357.,p.x);
				tint.z = key - room;
			}
		}
		float gold = catch_light(head, vec4(651.,276.,.009,stair_lights.x))
			+ catch_light(head, vec4(660.,393.,.009,stair_lights.y))
			+ catch_light(head, vec4(679.,615.,.009,stair_lights.z))
			+ catch_light(head, vec4(813.,483.,.009,stair_lights.w));
		if (head.y > 492.) {
			gold += catch_light(head,vec4(1018.,654.,.008,counter.x))
				+ catch_light(head,vec4(1138.,654.,.008,counter.y))
				+ catch_light(head,vec4(1258.,654.,.008,counter.z));
			tint.x += catch_light(head,vec4(965.,637.,.009,practicals.x))
				+ catch_light(head,vec4(1330.,637.,.009,practicals.y));
			tint.z += catch_light(head,vec4(1411.,673.,.011,practicals.z))
				+ catch_light(head,vec4(1477.,673.,.011,practicals.w));
		}
		tint.y += catch_light(head,vec4(1549.,303.,.008,neon_blade));
		tint = min(tint,vec3(1.));
		lantern = min(1.,lantern + lamp + gold*.83 + room*.79);
		float sky = 1.-smoothstep(130.,405.,head.y);
		float city = 1.-smoothstep(461.,682.,head.x);
		float key = max(lantern,max(tint.x,max(tint.y,tint.z)));
		heat = max(.65*tint.x,lantern);
		dye = mix(vec3(.44,.62,.99),vec3(1.,.25,.65),tint.y);
		dye = mix(dye,vec3(.19,.89,1.),tint.z);
		visible = (.35+.31*key+.33*max(sky,city)+.12*depth)*(1.-smoothstep(680.,823.,head.y));
		opacity *= mix(.98,.43,focus);
		// A drop between the bolt and the lens catches a silver edge.
		// Keep the effect on the streak mesh, behind the sharp foreground
		// beads and away from the sheltered rooms to the east.
		vec2 delta = (head - backlight.xy) * vec2(.0016,.0013);
		float scatter = 1. - smoothstep(.012, 1., dot(delta,delta));
		float glint = min(1.,backlight.z) * scatter * (1. - .62*near_field);
		dye = mix(dye,vec3(.9,.95,1.),glint);
		opacity *= 1. + .5*glint;
	}
	COLOR = vec4(dye,ink.a*visible*(opacity*1.19+heat*.29)*strength);
}

void fragment() {
	// Pixel-footprint filtering keeps moving needles from aliasing into
	// dashed lines on a phone. Width and sharpness vary across the field.
	float edge = abs(UV.x-.5)*2.;
	float radius = .052 + .122*UV.y + .076*blur;
	float soft = max(.045,fwidth(UV.x)) + .032 + .22*blur;
	float blade = 1.-smoothstep(radius-soft,radius+soft,edge);
	float tail = smoothstep(.01,.79,UV.y)*(1.-smoothstep(.88,.985,UV.y));
	float bead = 1.-smoothstep(.024,.157,abs(UV.y-.83));
	float fringe = (1.-smoothstep(.10,1.,edge)) * (.058+.17*blur+heat*(.16+.29*bead));
	vec3 stroke = mix(COLOR.rgb,vec3(1.,.60,.20),heat);
	vec3 tip = mix(vec3(.91,.97,1.),vec3(1.,.98,.72),heat);
	float alpha = min(.94,COLOR.a*tail*(blade+fringe));
	COLOR = vec4(mix(stroke,tip,bead*blade)*alpha,alpha*(.82-.16*heat));
}
