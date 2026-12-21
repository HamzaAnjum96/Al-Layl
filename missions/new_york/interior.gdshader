shader_type canvas_item;
render_mode unshaded;
#include "res://missions/new_york/reveal.gdshaderinc"

// Static prop ink and a single quad for the entire room shell.
uniform vec4 state = vec4(1., 0., 0., 0.); // mains, lightning, sweep, match
uniform vec2 bulb;
uniform vec2 night_light;
uniform vec4 tungsten : source_color;
uniform vec2 flame;
// Nape and local X axis in aperture space. Zero when the match is gone.
uniform vec4 profile;
uniform vec4 phase; // flicker, picture roll, air current, birdsong
uniform vec4 view; // position in lens (xy), guest head in aperture space (zw)
uniform vec4 accessory; // projected accessory centre and radii in the aperture
uniform float dado;
uniform float wallpaper;
uniform vec4 handset_pose = vec4(1., 0., 0., -13.);
uniform vec3 ringing; // phone foot in furniture space, line lamp heat
uniform vec4 dial_pose = vec4(1., 0., 0., -5.);
varying float layer;

void vertex() {
	// UV.y is a hinge tag only on untextured prop runs.
	if (UV.y > 1.5) {
		if (UV.y < 2.5) {
			float nod = phase.w;
			VERTEX += vec2(1. - VERTEX.y, VERTEX.x) * nod;
		} else if (UV.y < 3.5) {
			VERTEX.x += phase.z * max(0., VERTEX.y)*.08;
		} else if (UV.y < 4.5) {
			VERTEX.x += phase.z * max(0., -VERTEX.y)*.06;
		} else if (UV.y < 5.5) {
			float curl = smoothstep(4.,16.,-VERTEX.x);
			VERTEX += vec2(-.65,1.8)*phase.z*curl;
		} else {
			// Local rotary dial and receiver. Keep their cached ink on
			// the same rigid transforms as the exposed hit silhouettes.
			vec4 pose = UV.y < 6.5 ? handset_pose : dial_pose;
			VERTEX = mat2(pose.xy, vec2(-pose.y, pose.x)) * VERTEX + pose.zw;
		}
	}
	pane = local_point(MODEL_MATRIX * vec4(VERTEX,0.,1.));
	layer = UV.x;
}

// Trace from a point on the glass to the first plane of the room box.
// Positive view.x is a window left of the lens, exposing its left wall.
// At z=1 the centre of the rear plaster projects to centre + view*(8,5).
vec3 room_hit(vec2 p, vec2 shift) {
	vec2 spread = vec2(.54, .36);
	vec2 ray = (p - vec2(54., 52.))*spread - (1.+spread)*shift;
	vec2 edge = mix(p, vec2(108.,88.)-p, step(vec2(0.), ray));
	vec2 t = edge / max(abs(ray), vec2(.0001));
	float z = min(1., min(t.x, t.y));
	return vec3(p + z*ray, z);
}

float pool(vec2 d) {
	float k = max(0., 1.-dot(d,d));
	return k*k;
}

float cast_shadow(vec2 p, vec2 lamp, vec2 shift) {
	vec2 cast = view.zw + shift*.5 + clamp((view.zw-lamp)*vec2(.55,.34),vec2(-23.,-18.),vec2(23.,12.));
	vec2 a = p-cast;
	float head = 1.-smoothstep(.58,1.44,length(a/vec2(11.,13.)));
	float shoulder = 1.-smoothstep(.56,1.46,length(vec2(a.x,max(21.-a.y,0.))/vec2(22.,13.)));
	return max(head,shoulder)*(1.-smoothstep(85.,96.,view.w));
}

// Three prints cut from the same stepped fan as the canopy. The coordinates
// follow the plaster around the corners. The relief is only visible on zoom.
vec3 brocade(vec2 q, vec3 ink, float amount) {
	vec2 tile = vec2(q.x, q.y-12.);
	float motif;
	float foil;
	if (wallpaper < .5) {
		// Staggered scallops with an inlaid spear through the centre.
		float row = floor(tile.y/13.);
		float u = abs(mod(tile.x + 8.*mod(row,2.),16.)-8.);
		float v = mod(tile.y,13.);
		float arch = v-4.6+u*.62;
		float fan = min(arch,13.-arch);
		motif = smoothstep(-.1,.56,fan)*(1.-smoothstep(.6,1.22,abs(fan-1.6)));
		foil = min(abs(fan),min(abs(arch+u*.85-8.),abs(arch+u*2.7-8.)));
	} else if (wallpaper < 1.5) {
		// Inlaid chevrons. Leave a strip of velvet between the panels.
		float u = abs(mod(tile.x,12.)-6.);
		float v = abs(mod(tile.y+u*.75,9.)-4.5);
		foil = min(abs(v-2.2),u);
		motif = smoothstep(2.43,2.88,v);
	} else {
		// Long linked lozenges, with a gilded star in each link.
		vec2 cell = abs(mod(tile,vec2(14.,22.))-vec2(7.,11.));
		float d = cell.x+cell.y*.64;
		motif = 1.-smoothstep(3.,3.6,d);
		foil = min(abs(d-6.8),abs(d-1.4));
	}
	float edge = 1.-smoothstep(.10,.55,foil);
	float face = smoothstep(10.,15.,q.y)*(1.-smoothstep(dado-5.,dado-1.,q.y));
	float filigree = amount*face*(.19+.40*smoothstep(3.,32.,abs(q.x-54.)));
	return ink*(1.-.16*filigree*motif) + filigree*edge*(vec3(.105,.079,.062)+.06*ink);
}

vec3 plaster(vec3 hit, vec2 lamp, vec2 shift, float detail) {
	// Unroll the three vertical faces. Plaster, picture rail and walnut
	// wainscot continue around the corner at the same physical height.
	float run = 64.*(1.-hit.z);
	float x = hit.x + sign(hit.x-54.)*run;
	float y = hit.y;
	float side = smoothstep(0.,2.,run);
	float horizontal = 1.-smoothstep(.0,1.25,min(y,88.-y));
	float cool = step(tungsten.r,tungsten.b);
	vec3 shadow = mix(vec3(.42,.074,.057),vec3(.08,.07,.24),cool);
	vec3 hot = mix(vec3(1.24,.79,.35),vec3(.70,.87,1.18),cool);
	vec2 centre = mix(vec2(54.,48.),bulb,vec2(.36,.25));
	float lit = pool((hit.xy-centre)*vec2(.012,.014));
	float key = pool((pane-lamp)*vec2(.022,.021));
	vec3 ink = mix(shadow,tungsten.rgb,.23+.63*smoothstep(0.,.66,lit)+.13*key);
	ink = mix(ink, hot, min(1.,.81*lit+.35*key));
	// Bands of reflected light from the opposite block.
	float diagonal = mix(x,108.-x,step(54.,bulb.x))+y*.53;
	float beam = smoothstep(57.,60.,diagonal)*(1.-smoothstep(83.,87.,diagonal));
	ink += vec3(.12,.11,.073)*beam*(.45+.55*detail);
	// The luminaire throws a pool on the plaster. The lintel cuts the
	// upper edge. A folding screen or shade interrupts the cone on one
	// side. Keep the central backlight strong behind a guest at 1x.
	float flip = sign(54.-bulb.x);
	vec2 rel = vec2((pane.x-lamp.x)*flip, pane.y-lamp.y);
	float side_light = smoothstep(-19.,5.,rel.x);
	float slope = rel.y + rel.x*(.54+.12*wallpaper);
	float under = smoothstep(-4.,5.,slope);
	float slit = smoothstep(17.,21.,slope)*(1.-smoothstep(22.,24.,slope));
	float louvre = smoothstep(24.,27.,slope)*(1.-smoothstep(32.,35.,slope));
	float low = smoothstep(32.,52.,bulb.y);
	float shade = mix(.44+.56*under,.53+.47*(1.-under),low);
	float spill = .38*key+.67*pool((pane-vec2(54.,53.))*vec2(.018,.021));
	float falloff = max(spill,shade*(.58+.42*side_light));
	ink *= mix(vec3(.53,.355,.42),vec3(1.),clamp(falloff,0.,1.));
	ink += tungsten.rgb*(.13*key + .16*side_light*slit + .093*louvre);
	float shade_cast = cast_shadow(pane,lamp,shift);
	if (accessory.z > 0. && state.x > .0) {
		// Use the same lamp as the guest. The penumbra of the object
		// merges with the larger shadow instead of darkening it twice.
		vec2 travel = clamp((accessory.xy-lamp)*vec2(.55,.34),vec2(-23.,-18.),vec2(23.,12.));
		vec2 d = (pane-accessory.xy-shift*.5-travel) / accessory.zw;
		float object = 1.-smoothstep(.28,2.5,dot(d,d));
		shade_cast = max(shade_cast,.76*object);
	}
	ink *= 1.-.50*shade_cast;
	ink *= mix(1.,.64+.22*smoothstep(8.,58.,y),cool*(1.-smoothstep(.25,.40,tungsten.r)));

	// A darkened return catches the lighter bevel of the panel moulding.
	ink *= (1.-.29*side)*(.48+.52*smoothstep(.0,.96,hit.z));
	ink *= .66+.34*smoothstep(.0,18.,y);
	float wall = 1.-smoothstep(dado-.75,dado+.5,y);
	ink *= mix(mix(.68,.29,detail),1.,wall);
	float cornice = abs(y-6.);
	float rail = abs(y-dado-1.);
	float lip = min(cornice,rail);
	ink *= 1.-mix(.13,.49,detail)*(1.-smoothstep(1.,2.3,lip));
	ink += tungsten.rgb*.57*(1.-smoothstep(.12,1.,min(abs(y-7.),abs(y-dado))))*(.12+.88*detail);
	// Ceiling and parquet meet the plaster at the ray's actual depth.
	ink = mix(ink,shadow*(.26+.44*hit.z),horizontal);
	if (detail > .0) {
		float width = mix(18.,36.,step(.5,wall));
		if (wall > .01 && horizontal < .99) {
			ink = brocade(vec2(x,y),ink,detail * wall * (1.-horizontal));
		}
		vec2 margin = vec2(abs(mod(x,width)-width*.5)-width*.5+3.,
			max(12.-y,y-dado+5.));
		if (y>dado) margin.y = max(dado+6.-y,y-84.);
		float rim = max(margin.x,margin.y);
		float joint = (1.-smoothstep(.2,.99,abs(rim)));
		float glint = (1.-smoothstep(.0,.77,abs(rim+.82)));
		float weight = mix(.42,1.,step(1.,wallpaper));
		ink += detail*weight*(1.-horizontal)*(.15*glint*tungsten.rgb-.24*joint*ink);
		// A recessed edge runs unbroken around the ceiling.
		float cove = 1.-smoothstep(.5,1.8,abs(run-8.));
		ink += tungsten.rgb*.20*cove*horizontal*detail;
		// A fluted brass rail in the electric light.
		float fret = abs(mod(x,6.)-3.) + abs(y-dado+2.);
		ink += detail * wall * tungsten.rgb * .17 * (1.-smoothstep(.24,.76,abs(fret-1.7)));
		// Passing light from the street throws the sash onto the wall.
		float shade = abs(mod(x+y*.42+8.*phase.z,27.)-13.5);
		ink *= 1. - detail*state.z*.44*(1.-smoothstep(.2,2.8,shade));
	}
	return ink;
}

// The relay sits low against the foot. Trace the rocking grip back
// onto the wall in its own plane. The soft penumbra keeps it distinct
// from the solid handset even at street size.
float receiver_shade(vec2 wall) {
	// Model the broad filament as two pooled exposures. Its short
	// afterglow attenuates bell vibration but tracks a dislodged grip.
	float knock = smoothstep(1.6,4.5,abs(handset_pose.w+13.));
	vec4 rocker = mix(vec4(1.,0.,0.,-13.),handset_pose,.36+.64*knock);
	vec2 q = (wall+vec2(15.,3.))/2.25-rocker.zw;
	vec2 handle = vec2(dot(q,rocker.xy), dot(q,vec2(-rocker.y,rocker.x)));
	float cup = length((vec2(abs(handle.x),handle.y)-vec2(8.,3.))*vec2(.82,1.));
	float bar = max(abs(handle.x)-7.,abs(handle.y-.58)-1.6);
	return 1.-smoothstep(-1.7,2.25,min(cup-2.95,bar));
}

// Project from the tiny light in front of the guest back through the
// head to the plaster. Both the profile and the penumbra move with the
// hand. The near edge of the paint on the wall follows the lens shift.
float guest_shadow(vec2 point, vec2 shift) {
	vec2 source = flame - vec2(0.,3.2);
	vec2 origin = profile.xy;
	vec2 magnify = vec2(2.10,1.72);
	vec2 on_wall = source + magnify * (origin-source) + .5*shift;
	vec2 delta = (point-on_wall)/magnify;
	// Undo the window figure scale before rotating back to head space.
	vec2 unit = vec2(1.55,1.19);
	vec2 axis = profile.zw / unit;
	vec2 p = delta/unit;
	vec2 q = vec2(dot(p,axis),dot(p,vec2(-axis.y,axis.x)));
	// The paper silhouette has a wedge of hair swept out at the nape,
	// a narrow jaw and a raised collar. Soften the edge at this depth.
	float swept = max(-14.-q.y+.46*max(0.,1.-q.x),q.y+8.);
	float front = q.x-6.18+.91*abs(q.y+11.3);
	float crown = max(swept,max(front,-q.x-5.));
	float locks = max(abs(q.x+5.)-4.,abs(q.y+9.8+.04*q.x)-.30*(q.x+9.));
	float pomade = min(crown,locks);
	float skull = length((q+vec2(.7,7.))*vec2(1.,.82))-4.96;
	float jaw = max(abs(q.x-1.45)-3.03+.06*(q.y+3.),abs(q.y+4.4)-4.25);
	float neck = max(abs(p.x+.75)-2.55,abs(p.y-1.)-4.4);
	float chest = max(2.2+.55*abs(p.x+1.6)-p.y, abs(p.x+1.6)-10.);
	float edge = min(min(pomade,skull),min(jaw,min(neck,chest)));
	return 1.-smoothstep(-.76,1.23,edge);
}

void fragment() {
	vec2 pixel = fwidth(pane);
	float detail = 1.-smoothstep(.46,1.16,max(pixel.x,pixel.y));
	if (covered(pane)) discard;
	vec2 shift = view.xy*vec2(8.,5.);
	vec2 lamp = bulb + .5*shift;
	vec2 local = pane-.5*shift;
	float warmth = pool((pane-lamp)*vec2(.024,.023));
	bool shell = layer>1.5 && layer<2.5;
	vec3 lit = COLOR.rgb;
	if (shell) {
		vec3 hit = room_hit(pane,shift);
		lit = plaster(hit,lamp,shift,detail);
		local = hit.xy;
	} else if (layer<1.5) {
		// Let the real lit wall show through small dressing below the
		// resolving power of the lens. Clue shapes and guests stay opaque.
		COLOR.a *= mix(.20,1.,detail);
	}
	float value = dot(lit, vec3(.32,.53,.15));
	lit *= 1.+phase.x*warmth;
	float gleam = min(1.25,state.y+.86*state.z);
	float bounce = smoothstep(.0,.76,value);
	float enamel = smoothstep(.11,.34,lit.g-max(lit.r,lit.b));
	vec3 dark = vec3(.027,.035,.098)+vec3(.059,.073,.14)*value;
	vec3 sheen = mix(vec3(.38,.55,.82), vec3(.10,.18,.28), state.x);
	// The two low-lit rooms still catch a reflection on the brass or
	// enamel, and a small warm pool on nearby surfaces. A power cut
	// extinguishes both. The guest stays in silhouette in front.
	float pilot = smoothstep(.0,.04,state.x)*(1.-smoothstep(.1,.45,state.x));
	vec2 point = night_light + .5*shift;
	float spill = pilot * pool((pane-point)*vec2(.036,.031));
	float glint = pilot * step(2.5,layer) * mix(.67,1.,detail);
	float light = max(state.x,max(.56*glint,.39*spill));
	// Contrast stays low in unlit rooms. Polished rims pick up just
	// enough blue light from the avenue to give the props a silhouette.
	if (detail > 0. && !shell) {
		dark += vec3(.057,.068,.106)*detail*value;
		lit *= 1. - detail*.145*(1.-warmth);
	}
	vec3 paint = mix(dark,lit,light) + gleam*bounce*sheen*(1.-enamel);
	paint += spill * (1.-enamel) * vec3(.24,.092,.02);
	paint += enamel*vec3(.0,.75,.36)*gleam*(1.-state.x)*value;
	// The incoming line lights a small eye in the base. It glances
	// off both brass collars as they rock, spilling across the desk.
	// Keep the halo on the furniture and behind the answering hand.
	if (ringing.z > 0. && state.x > .0) {
		vec2 p = pane - shift*.5 - ringing.xy;
		vec2 eye = p + vec2(6.1,3.1);
		float jewel = pool(eye*vec2(.38,.46));
		float halo = pool(eye*vec2(.054,.064));
		float table = pool((p-vec2(-1.,1.5))*vec2(.047,.24));
		vec2 delta = p-handset_pose.zw;
		float edge = pool((delta-vec2(-8.,4.))*vec2(.18,.33));
		// The plaster gets the broad return of the line light. Keep the
		// brass prongs and black shell in silhouette against that return.
		vec3 copper = vec3(1.,.45,.097);
		vec3 ember = copper*(.26*halo+.66*table+.64*edge);
		float heat = ringing.z * state.x;
		if (shell) {
			vec2 wall = p - .5*shift;
			float shade = receiver_shade(wall);
			float up = -wall.y;
			float spread = max(0.,13.+up*.64);
			float fan = 1.-smoothstep(spread,spread+10.,abs(wall.x+.39*up));
			float sky = pool((wall+vec2(10.,24.))*vec2(.019,.018));
			float incident = sky*(.33+.67*fan)*(1.-.75*cast_shadow(pane,ringing.xy+.5*shift,shift));
			paint *= 1.-heat*shade*sky*.34;
			ember += copper*incident*(1.-.89*shade)*mix(1.08,.75,detail);
		}
		paint += heat*(ember+vec3(2.1,1.45,.76)*jewel);
	}
	// A lit match throws a broad amber fan behind the dark profile.
	// The cage, dial and desk edges are nearer and catch a narrower
	// reflection. After it dies only the small moving pool remains.
	if (state.w > 0.) {
		vec2 d = pane-flame;
		float heat = state.w;
		float warm_core = pool(d*vec2(.017,.018));
		vec3 candle = vec3(1.,.39,.073);
		vec3 reflection = candle*warm_core*(.15+.72*bounce);
		if (profile.z > 0.) {
			if (shell) {
				float cast = guest_shadow(pane,shift);
				float pool_far = pool((d+vec2(19.,12.))*vec2(.013,.016));
				float fan = smoothstep(-1.,14.,70.-pane.y);
				float wall = mix(.52,1.,fan)*pool_far;
				vec3 amber = mix(vec3(.94,.21,.065),vec3(1.,.54,.22),bounce);
				reflection += amber*wall*(.56+.32*bounce);
				reflection *= 1.-.86*cast;
				paint *= 1.-.37*cast*heat;
			} else {
				float trim = smoothstep(.32,.82,value);
				reflection += vec3(1.,.62,.26)*trim*pool(d*vec2(.014,.017))*.39;
			}
		}
		paint += heat*reflection;
	}
	if (phase.y >= 0.) {
		float bar = 1.-smoothstep(.0,4.,abs(local.y-phase.y));
		paint += vec3(.048,.083,.12)*bar*warmth*bounce*state.x;
	}
	float grain = 1.-smoothstep(.14,.38,pixel.x);
	if (grain > .0) {
		float noise = fract(52.982*fract(dot(floor(local*4.),vec2(.06711,.00584))));
		paint += (noise-.5)*(.014+.026*bounce)*grain;
	}
	float edge = smoothstep(.28,.57,abs(pane.x/108.-.5));
	float top = 1.-smoothstep(0.,33.,pane.y);
	paint *= 1.-.27*edge-.24*top;
	// The stone return shades the upper pane, leaving a narrow slice
	// of gold on the lamp side. Never tint the green shade itself.
	float cornice = 1.-smoothstep(4.,19.,pane.y-.095*(pane.x-54.)*sign(54.-bulb.x));
	paint *= 1. - .31*cornice*(1.-enamel);
	paint += state.x*(1.-enamel)*(1.-edge)*vec3(.11,.044,.012)*warmth;
	COLOR.rgb = paint;
}
