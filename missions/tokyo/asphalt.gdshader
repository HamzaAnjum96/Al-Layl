shader_type canvas_item;
render_mode unshaded;
uniform sampler2D grit : repeat_enable, filter_linear;
uniform float seconds;
uniform float flash;
uniform float cell_x;
uniform sampler2D silhouettes : filter_linear, repeat_disable;
uniform vec4 mirror_bounds;
uniform int step_count;
uniform vec4 footprints[8];
uniform vec3 beacon;
uniform vec4 stairs = vec4(1.);
uniform vec4 alley = vec4(1.);
uniform vec4 side_lights = vec4(1.);
uniform vec3 head = vec3(1.);
uniform vec4 fixtures = vec4(1.);
uniform vec3 signs = vec3(1.);
uniform vec2 bath = vec2(1.);
uniform vec3 suite;
uniform vec3 club;
uniform vec3 laundry;
uniform vec3 spots;
uniform vec3 targets;
uniform vec3 counter = vec3(1.);
uniform vec4 seats = vec4(1.,0.,1.,0.);
uniform vec4 lantern; // centre, rotation axis
uniform vec2 bar;
uniform vec3 wake;
#include "res://missions/tokyo/inn_power.gdshaderinc"
uniform vec3 hit;
varying vec2 world;

void vertex() { world = VERTEX; }

float strip(float a, float half_width, float edge) {
	return 1.-smoothstep(half_width-edge,half_width+edge,abs(a));
}

float pool(float a,float width) {
	float s = a/width;
	return 1./(1.+s*s*1.8);
}

// Return radial displacement and reflected highlights. The trailing crest
// lives independently of the next shot. Break the ridge over rough patches.
vec2 wave(vec3 origin, vec2 p, float fold, float glint) {
	float age = seconds-origin.z;
	if (age<0. || age>1.05 || abs(p.y-origin.y)>44. || abs(p.x-origin.x)>178.) {
		return vec2(0.);
	}
	// The same splash is foreshortened at the back of the alley.
	float scale = mix(.32,1.,smoothstep(705.,769.,origin.y));
	vec2 delta = (p-origin.xy)*vec2(1.,4.25)/scale;
	float crest = length(delta) + 3.*fold - age*(238.-84.*age);
	float arc = strip(crest,3.,2.7) + .52*strip(crest+12.,2.4,2.);
	float trough = strip(crest+6.,3.8,3.);
	float fade = (1.-smoothstep(.065,1.05,age))*(.28+.91*glint);
	float spark = strip(crest,7.,6.)*(1.-smoothstep(.0,.14,age));
	return vec2((arc-trough)*sign(delta.x),.65*arc-.12*trough+spark)*fade;
}

// The heel compresses the water before the small droplets fall back.
// Use the radius of the arc in splash.gd. Coordinates remain on the street
// after the walk cycle has carried the boot clear of that patch.
vec2 footsteps(vec2 p) {
	vec2 delta = vec2(0.);
	for (int i = 0; i < step_count; i++) {
		vec4 heel = footprints[i];
		vec2 d = p - heel.xy;
		if (abs(d.x)>29. || abs(d.y)>6.) continue;
		d.y *= 1./.211;
		float power = min(1.4,heel.w);
		float radius = 3.5+(11.+7.*power)*sqrt(heel.z);
		float dist = length(d);
		float crest = strip(dist-radius,1.85,1.54)-.83*strip(dist-radius+3.2,1.95,1.65);
		delta += d/max(1.,dist)*crest*power*(1.-heel.z);
	}
	return delta;
}

// Long shutter streaks broken by the ripple field. Each parabolic column
// has a coloured penumbra and a much smaller incandescent core.
float shaft(float delta, float w) {
	float a = pool(delta, w);
	return a*(.37+.91*a)+.109*pool(delta, 2.3*w);
}

#include "res://missions/tokyo/carriage.gdshaderinc"

// The camera sees a sliver of the street behind the bridge. These are
// cobbles lit by the far windows. Only the much nearer water can return
// the facing windows and the two cab lamps to the camera.
float alley_mouth(vec2 p) {
	float distance = p.y-694.;
	float l = 319.-distance*2.53;
	float r = min(449.,395.+distance*2.32);
	float open = smoothstep(l,l+10.,p.x)*(1.-smoothstep(r-7.,r,p.x));
	float drain = strip(p.y-714.86,2.03,.48)*strip(p.x-381.5,63.5,.51);
	return open*smoothstep(694.,698.,p.y)*(1.-drain);
}

float pier(float x) {
	return min(min(abs(x+254.),abs(x-91.)),abs(x-512.));
}

vec3 rail_return(vec2 p,float sample_x,float fold,float ridge) {
	if (p.x>=540. || p.y<741.) return vec3(0.);
	// Bound the reflection with the fixed building corner and piers,
	// not the rippled UV. The silhouette cannot shimmer through a wall.
	float reach = smoothstep(741.,844.,p.y);
	float edge = 1.-smoothstep(479.,534.,p.x);
	float shade = smoothstep(13.,31.,pier(p.x)+.19*(p.y-740.));
	vec2 car = carriage(sample_x,8.);
	float core = strip(p.y-1008.+17.*fold,28.,19.);
	float energy = (.045+.32*reach+.19*core)*car.x;
	vec2 lenses = train.x+train.y*vec2(184.,206.);
	float beam = head.x*shaft(sample_x-lenses.x,10.) + head.y*shaft(sample_x-lenses.y,10.);
	vec3 windows = vec3(1.,.59,.258)*energy;
	vec3 lamps = vec3(1.,.84,.58)*beam*(.063+.52*reach);
	return (windows+lamps+vec3(.014,.031,.062)*car.y*ridge)*edge*shade*smoothstep(741.,780.,p.y);
}

vec3 shop_lights(float x, float depth) {
	vec3 amber = vec3(1., .50, .121);
	vec3 ice = vec3(.127, .70, 1.);
	vec3 light = vec3(.0);
	if (x < 620.) {
		// The bathhouse has a red neon circuit and a separate lit door.
		light += vec3(.041, .089, .229)*pool(x-358., 157.);
		light += vec3(.18, .48, .87)*(shaft(x-369., 6.)+.46*shaft(x-334., 5.));
		vec4 pools = vec4(shaft(x-445.,10.),shaft(x-411.,8.),shaft(x-390.,5.),shaft(x-53.,17.));
		float paper = dot(pools*alley, vec4(.95,.78,.36,.79)) + .88*head.z*shaft(x+196.,24.);
		light += vec3(1.,.47,.14)*paper*(1.03-.46*depth);
		light += vec3(.26,.5,.96)*(.50*shaft(x-478.,5.)+.31*shaft(x-288.,8.));
		if (x>212. && x<435.) {
			light += vec3(1.,.39,.13)*side_lights.x*shaft(x-271.,9.)*(.54-.22*depth);
			vec3 bulbs = vec3(pool(x-306.,4.),pool(x-337.,3.),pool(x-398.,3.));
			light += vec3(.54,.37,.24)*dot(bulbs,side_lights.yzw)*(1.-smoothstep(.0,.32,depth));
		}
		light += vec3(1.,.16,.076)*bath.x*(.58-.39*depth)*shaft(x-352.,12.);
		light += vec3(.98,.62,.24)*bath.y*(.33-.19*depth)*shaft(x-356.,15.);
		// West-facing shop windows behind the suspended street lamp.
		light += vec3(1.,.47,.128)*(.43*shaft(x-136.,10.)+.55*shaft(x-173.,8.))*(1.-.78*depth);
		float height = smoothstep(276.,775.,lantern.y);
		light += amber*signs.x*(.19*pool(x-lantern.x,70.)
			+ (.59+.29*depth+.65*height)*shaft(x-lantern.x,16.+16.*height));
		light += beacon*(.14+.29*depth)*shaft(x-411.5,5.);
	}
	if (x>480.) {
		vec4 lamp = vec4(pool(x-651.,16.),pool(x-660.,12.),shaft(x-679.,10.),shaft(x-813.,12.));
		light += amber*dot(lamp*stairs, vec4(.16,.31,.91,.71))*(1.-.37*depth);
		light += vec3(.046,.101,.27)*pool(x-660.,154.)*(.83+depth);
		light += vec3(1.,.67,.26)*shaft(x-bar.x,14.)*step(1.,bar.y)*(.57+.48*depth);
		light += vec3(1.,.233,.081)*signs.y*(1.1*shaft(x-876.,14.)+.2*pool(x-876.,51.));
	}
	if (x>811.) {
		// The high bay windows cast a family of broad, soft colours.
		// Street-level reflections occlude these around the counter.
		float bar_front = strip(x-1148.,173.,26.);
		float panes = strip(mod(x-960.,92.)-46.,39.,9.);
		// Let the dark bay fall away locally before the room goes dark.
		float wash = bay_light(laundry,x,2);
		float lounge = bay_light(club,x,1);
		float attic = bay_light(suite,x,0);
		vec3 neon = ice*wash*.28 + vec3(1.,.084,.32)*lounge*.145 + amber*attic*.074;
		vec3 beam = vec3(shaft(x-targets.x,10.),shaft(x-targets.y,12.),shaft(x-targets.z,11.));
		neon += vec3(.61,.056,.164)*dot(spots,beam)*smoothstep(.18,.84,depth);
		light += neon*panes*strip(x-1180.,236.,42.)*depth;
		light += vec3(.04,.122,.3)*pool(x-1444.,58.);
		float spill = fixtures.z*shaft(x-1410.,19.) + fixtures.w*shaft(x-1475.,19.);
		light += vec3(.31,.814,1.25)*spill*(.45+.58*strip(mod(x,18.)-9.,4.,3.));
		float paper = fixtures.x*shaft(x-965.,17.) + fixtures.y*shaft(x-1330.,17.);
		light += (1.49-.36*depth)*vec3(1.,.108,.054)*paper;
		light += vec3(1.,.21,.078)*shaft(x-1544.,16.)*signs.z*.72;
		// Cool seams split the amber streaks below each stool.
		float key = mix(counter.x,counter.y,smoothstep(1053.,1109.,x));
		key = mix(key,counter.z,smoothstep(1162.,1218.,x));
		float bowls = .5*shaft(x-1087.,15.)+.57*shaft(x-1214.,14.);
		float sparks = shaft(x-1018.,9.) + shaft(x-1138.,13.) + shaft(x-1258.,11.);
		float screen = strip(mod(x+18.,70.)-35.,8.,7.);
		vec3 fire = vec3(1.,.54,.146)*(.095+bowls+.23*screen+1.09*sparks);
		light += bar_front*fire*(.051+.949*key)*(1.11-.41*depth);
		light += vec3(.078,.119,.39)*pool(x-1765.,170.);
	}
	return light;
}

// Foreshortened thermoplastic paint. The lip is raised a few millimetres
// above the puddle. Broken flakes of the same coat catch a cold sky light.
vec2 crossing(vec2 p, float wear_map, vec2 stone, float grain, float distant) {
	if (p.y < 776. || p.x > 574.) return vec2(0.);
	float dy = p.y-776.;
	float width = 95.+.96*dy;
	float side = abs(p.x-443.+1.23*dy)-width;
	float row = 91.*log(1.+max(dy,0.)/91.);
	float edge = mod(row,11.52)-5.;
	float wear = grain+.28*stone.x-.64;
	float stripe = strip(edge+wear*.74,2.88,.23+.71*distant);
	float band = (1.-smoothstep(-.91,1.21+1.24*distant,side+2.5*wear))*smoothstep(0.,4.,dy);
	float chips = smoothstep(.065,.24,stone.y+.35*grain+.24*wear_map-.18);
	float lip = strip(edge+wear*.74+2.82,.19,.26+.54*distant);
	return vec2(stripe, lip)*band*chips;
}

// Use the same pose as the falling lantern. Wet stone smears the bright
// core first and keeps a dark, broken reflection once the frame settles.
vec3 lamp_mirror(vec3 road, vec2 p, float fold, float chop) {
	const float pavement = 803.;
	float drop = p.y-pavement;
	float height = pavement-lantern.y;
	float shadow = strip(p.x-lantern.x,38.,19.) * strip(drop,3.,4.);
	road *= 1.-.82*shadow*(1.-smoothstep(31.,82.,height));
	if (drop<=0.) return road;
	vec2 delta = vec2(p.x-lantern.x, height-drop*1.34+fold*(6.+.48*drop));
	vec2 q = mat2(vec2(lantern.z,-lantern.w),lantern.wz)*delta;
	float frame = strip(q.y+4.,33.,6.)*strip(q.x,23.-.17*q.y,4.);
	float cap = strip(q.y+22.,6.,4.)*strip(q.x,34.,6.);
	float casing = max(frame,cap)*(1.-smoothstep(3.,79.,drop));
	road *= 1.-.82*casing;
	float rim = strip(q.y+17.,2.5,2.)*strip(q.x,33.,4.);
	road += vec3(.49,.41,.56)*(rim+.23*frame)*chop;
	road += vec3(1.,.73,.26)*frame*signs.x*(.52+.91*chop);
	return road;
}

// Rain crowns, expanding crests and the dark return wave. Stagger rows
// and move the impact within each cell between drops. Fade before a wave
// touches the cell edge. One shared grain fetch, including the timing.
vec2 drops(vec2 p, float grain, float distant) {
	vec2 cell = vec2(p.x*.0205, (p.y-735.)*.115/(1.+.0025*(p.y-735.)));
	cell.x += floor(cell.y)*.382;
	vec3 seed = texture(grit,(floor(cell)+.5)/64.).rgb;
	float cycle = seconds*(.83+.46*seed.z)+seed.x;
	float age = fract(cycle);
	vec2 drift = fract(seed.xy+floor(cycle)*vec2(.328,.619))-.5;
	vec2 d = fract(cell)-.5-.38*drift;
	float radius = length(d);
	float delta = radius - (.014+age*(.62-.31*age));
	float feather = .012+.05*distant;
	float arc = strip(delta,.026,feather);
	float return_wave = strip(delta+.056,.021,feather);
	float fade = (1.-smoothstep(.175,.62,age))*(.18+.82*seed.y);
	float broken = clamp(.4+2.24*d.y+.56*(grain-.5),.0,1.);
	float catch_light = strip(radius,.052,.043)*(1.-smoothstep(.06,.24,age));
	return vec2((arc-.68*return_wave)*broken,catch_light)*fade;
}

// Break the reflected shop light at each stool. The two vacant seats use
// their actual fall angles and share their foot pivots with the furniture.
vec3 stool_ink(vec3 road, vec2 d, float weight, float specular) {
	float apron = strip(d.x,13.,1.9);
	float leg = strip(abs(d.x)-14.-.15*d.y,1.86,1.3)*strip(d.y+16.,16.,1.3);
	float foot = strip(abs(d.x)-14.,3.4,2.7)*strip(d.y,1.8,2.4);
	float brass = apron*strip(d.y+18.7,1.4,1.45);
	float cushion = apron*strip(d.y+36.,4.,2.5);
	float shadow = max(max(leg,foot),max(brass,cushion));
	road *= 1.-.81*shadow*weight;
	vec3 pigment = vec3(.43,.22,.073)*brass + vec3(.74,.055,.037)*cushion;
	return road + pigment*specular;
}

vec3 stool_return(vec3 road, vec2 p, float chop) {
	float x = p.x;
	float y = 765.-p.y;
	float axis = x<1056. ? 1020. : (x<1204. ? 1170. : 1290.);
	float lamp = mix(counter.x,counter.y,smoothstep(1053.,1109.,x));
	lamp = mix(lamp,counter.z,smoothstep(1162.,1218.,x));
	float weight = 1.-smoothstep(4.,49.,-y);
	float specular = lamp*weight*(.14+.46*chop);
	if (abs(x-axis)<21.) {
		road = stool_ink(road, vec2(x-axis,y),weight,specular);
	}
	// The right-hand stool can overlap the middle one as it falls.
	// Transform both footprints independently, avoiding a vertical cut.
	if (x>1072. && x<1151.) {
		vec2 d = mat2(vec2(seats.x,-seats.y),seats.yx)*vec2(x-1106.,y) + vec2(14.,0.);
		road = stool_ink(road,d,weight,specular);
	} else if (x>1173. && x<1253.) {
		vec2 d = mat2(vec2(seats.z,-seats.w),seats.wz)*vec2(x-1218.,y) - vec2(14.,0.);
		road = stool_ink(road,d,weight,specular);
	}
	return road;
}

void fragment() {
	vec2 p = world;
	float y = p.y;
	float depth = clamp((y-755.)/155.,0.,1.);
	// Soften subpixel crests on small phones without disturbing the footprint
	// of lights, grilles or paint as the scope magnifies the road.
	float distant = smoothstep(.48,1.82,fwidth(y));
	// Broad islands of soaked aggregate stay fixed under the moving film.
	// Ripples move across two directions but never pan the dry substrate.
	vec3 ponds = texture(grit,p*vec2(.000109,.00082)).rgb;
	vec3 stone = texture(grit,p*vec2(.0124,.025)).rgb;
	vec3 flake = texture(grit,p*vec2(.00084,.0081)+vec2(.00082,-.0032)*seconds).rgb;
	vec3 swell = texture(grit,p*vec2(.00025,.00295)+vec2(-.0006,.0026)*seconds).rgb;
	vec3 rake = texture(grit,p*vec2(.00039,.0139)).rgb;
	float wet = smoothstep(.25,.63,ponds.r*.67+.23*swell.b+.10*rake.y);
	float fold = flake.r-.5+.41*(swell.g-.5)+.13*(stone.r-.5)+.24*(rake.r-.5);
	vec2 ring = wave(hit,p,fold,flake.g)+wave(wake,p,fold,flake.g);
	vec2 rain = drops(p,stone.g,distant)*(1.-.46*distant);
	vec2 step_wave = vec2(0.);
	if (step_count>0 && y>771. && y<806.) step_wave = footsteps(p);
	float kick = ring.x*32. + rain.x*12. + step_wave.x*9.;
	float x = p.x + fold*(5.+17.*depth) + kick;
	float edge = y + .28*stone.r;
	vec2 paint = crossing(vec2(p.x,edge),ponds.b,stone.gr,rake.b,distant);
	vec3 floor_ink = mix(vec3(.042,.056,.131),vec3(.011,.016,.052),.61*wet+.23*depth);
	floor_ink += paint.x*vec3(.344,.359,.451)*(.71+.24*ponds.b+.31*flake.b+.09*rake.y);
	floor_ink += vec3(.11,.139,.186)*paint.y;
	floor_ink += (.036+.074*(1.-wet))*(stone.r-.5)+.027*(rake.x-.5);
	vec3 lamps = shop_lights(x,depth);
	// The broad vertical streak is stationary. A much smaller moving normal
	// breaks its edges and leaves dark pockets between individual glints.
	float ridge = smoothstep(.50,.67,.61*flake.b+.39*swell.r+.24*fold);
	float streak = smoothstep(.79,.885,flake.g+.12*stone.g);
	float chop = (.34+.66*wet)*(.054+.145*flake.g+.98*ridge+.55*streak);
	float ruts = strip(y-823.-.004*p.x,4.2,2.1)+strip(y-853.-.004*p.x,5.7,2.8);
	// Runnels of standing water collect along the two old tyre tracks.
	float line = smoothstep(.74-.09*distant,.84+.11*distant,rake.b+.115*stone.g);
	chop = chop*(.83-.48*ruts) + line*(.12+.96*wet+.32*ruts);
	float ripple = strip(edge-790.,.57,.52)+.53*strip(edge-807.,.48,.43)*wet;
	chop += .39*ripple;
	lamps += rail_return(p,x,fold,ridge);
	vec3 reflected = lamps*(.061+.063*wet + chop*(.94-.06*depth));
	vec3 road = floor_ink+reflected*(1.-.49*paint.x);
	// A patch of bright cloud reflected on the open crossing. The deck
	// screens the far lane and the house shelters the curb. Use the same
	// normals as the passing carriage, before feet, grates and cast shadows.
	if (flash > .001 && y > 739.) {
		float open = smoothstep(739.,822.,y);
		float shelter = smoothstep(480.,580.,p.x);
		open *= mix(1.,.34*smoothstep(785.,886.,y),shelter);
		float reach = mix(46.,148.,depth);
		float along = x-cell_x+fold*(9.+25.*depth);
		float core = pool(along,reach);
		float sky = .16+.36*pool(along,331.)+.72*core;
		float gloss = .18+.55*chop+.28*ridge+.17*wet+.32*line+.31*rain.x;
		// Broken silver streaks inside the image of the strike. Neither
		// the rain nor the reflection has an independent flash clock.
		float glints = pool(along,12.+34.*depth)*(.16*wet+.7*streak+.3*line);
		vec3 blue = vec3(.39,.62,1.)*(sky*gloss) + vec3(.78,.86,1.)*glints;
		road += blue * (.68 * flash * open) * (1.-.51*paint.x) / (1. + 1.6*reflected);
	}
	if (y<790.) {
		float paving = smoothstep(122.,134.,abs(p.x-436.));
		float join = mod(p.x+.21*y,94.)-47.;
		float joint = strip(join,.85,.65);
		float curb = strip(edge-784.,4.,.71)*paving;
		float tile = strip(edge-771.,8.,1.)*paving;
		float drain = strip(mod(p.x,341.)-265.,25.,1.)*curb;
		float slot = mod(p.x+.34*edge,7.)-3.5;
		float grate = drain*strip(slot,1.51,.47)*strip(edge-784.,2.86,.51);
		road += tile*vec3(.047,.039,.074) + curb*vec3(.039,.033,.067);
		road += (.071*strip(join-1.28,.66,.59)-joint*.069)*(curb+tile);
		float contact = .26*strip(edge-771.,6.,6.)+.22*strip(edge-778.,1.,.83);
		float ceiling = dot(counter,vec3(pool(x-1018.,55.),pool(x-1138.,55.),pool(x-1258.,55.)));
		float throb = .26*ceiling + .24*fixtures.x*pool(x-965.,39.) + .24*fixtures.y*pool(x-1330.,39.);
		vec3 spill = vec3(1.,.51,.074)*throb*strip(y-770.,7.,13.);
		spill += vec3(.038,.097,.19)*pool(x-350.,65.)*strip(y-723.,22.,22.);
		road += (spill+lamps*contact*paving)*(1.-.76*curb)-reflected*.76*curb;
		// Narrow bevels pick up highlights above the shadow at the waterline.
		float lip = strip(edge-779.6,.73,.5)+.31*strip(edge-786.,.48,.44);
		road += (vec3(.139,.15,.245)+lamps*.52)*(.26+.83*rake.x)*lip*paving;
		road += vec3(.167,.193,.29)*drain*(strip(slot+1.92,.51,.46)+strip(edge-780.5,.72,.51));
		road *= (1.-.91*grate)*(1.-.73*paving*strip(edge-788.,1.26,.66));
	}
	// Fine silvery catches across rough stones around each reflected source.
	float facets = smoothstep(.87,.97,stone.b+.14*rake.x)*smoothstep(.21,.61,wet);
	road += facets*(1.-.54*distant)*(vec3(.066,.098,.19)+lamps*.375);
	if (p.x>850. && p.x<1320. && y<813.) {
		float rise = y-765.;
		vec2 q = vec2(mix(p.x,x,smoothstep(0.,32.,rise)),y+fold*rise*.22);
		if (p.x>988. && rise>=0.) road = stool_return(road,q,chop);
		float wheel = length(vec2(abs(q.x-912.)-32.,q.y-786.));
		float shadow = .64*strip(wheel-20.,2.3,1.)*(1.-smoothstep(5.,42.,rise));
		road *= 1.-shadow;
	}
	if (lantern.y>560. && abs(p.x-lantern.x)<102.) {
		road = lamp_mirror(road,vec2(x,y),fold,chop);
	}
	if (y >= 754. && y < mirror_bounds.y + mirror_bounds.w) {
		// The puddle reflects a continuous scene. Displace the finished
		// ink with the same wavefronts as the train and shop signs. Ridges
		// catch a sliver of the sky between dark facets of the silhouette.
		float depth_mix = smoothstep(773.,863.,y);
		vec2 shift = vec2((x-p.x)*(.31+.64*depth_mix)+.42*kick,
			(flake.b-.5)*(.71+7.4*depth_mix)+step_wave.y*2.5+ring.y*7.);
		vec2 uv = (p+shift-mirror_bounds.xy)/mirror_bounds.zw;
		vec4 ink = texture(silhouettes,uv);
		float shine = clamp(.15+.29*wet+.37*ridge+.23*line-.26*streak,.04,.91);
		float coat = mix(.91,shine,smoothstep(781.,854.,y));
		float bars = strip(mod(p.x+.34*edge,7.)-3.5,1.51,.47);
		float iron = strip(mod(p.x,341.)-265.,25.,1.)*strip(edge-784.,2.86,.51);
		coat *= (1.-iron*bars)*(1.-.15*paint.x)*(1.-.32*depth_mix);
		// Godot stores a transparent viewport with premultiplied colour.
		// Apply its alpha once, avoiding glowing transparent garment edges.
		vec3 pigment = ink.rgb*vec3(.75,.64,.83)+ink.a*vec3(.012,.025,.051);
		road += (pigment-road*ink.a)*coat;
	}
	road += (.41*lamps+vec3(.29,.369,.591))*(rain.x+1.63*rain.y)*(.37+.63*wet);
	road += (lamps*.71+vec3(.27,.42,.56))*ring.y;
	if (p.x<540. && y>=731.) {
		float back = y-731.;
		float foot = pier(p.x+fold*min(back*.16,8.));
		float shape = strip(foot, mix(26.,14.,smoothstep(0.,22.,back)), 1.2+min(back*.061,5.));
		road *= 1.-shape*(.81-.18*chop)*(1.-smoothstep(4.,64.,back));
		road += vec3(.12,.16,.32)*strip(foot-16.,2.,1.)*chop*(1.-smoothstep(3.,44.,back));
	}
	if (p.x>508. && y>=765.) {
		// Umbra right against the foundation. Break the reflected toe
		// at the kerb instead of painting a bright seam along the wall.
		float toe = smoothstep(513.,548.,p.x)*(1.-smoothstep(765.,780.,y));
		road *= 1.-.48*toe;
		if (p.x<866. && y<850.) {
			// Three pottery bases set back on a plinth. Distortion grows
			// away from the lip, damping the reflected steps between them.
			float v = y-765.;
			float u = mix(p.x,x,smoothstep(.0,41.,v));
			float dx = min(min(abs(u-537.),abs(u-601.)),abs(u-814.));
			float pot = strip(dx,9.+.12*v,2.+.055*v);
			float clay = pot*strip(v+fold*9.-21.,10.,3.);
			float rim = pot*strip(v+fold*9.-30.,1.7,1.2);
			float stair = u-612.-1.18*v;
			float spine = strip(stair,12.,2.+.11*v);
			float iron = strip(stair+39.,2.,1.+.08*v);
			float face = 1.-smoothstep(3.,72.,v);
			float warm = stairs.z*pool(u-679.,55.)+stairs.w*pool(u-813.,44.);
			road *= 1.-(.54*clay+.77*max(iron,spine))*face;
			vec3 glint = mix(vec3(.18,.21,.45),vec3(1.,.52,.23),min(1.,warm));
			road += glint*face*(.56*rim+.39*strip(stair+10.,1.8,2.2))*(.2+chop);
		}
	}
	float foreground = smoothstep(869.,1040.,y);
	float alpha = smoothstep(720.,739.,y+fold*4.);
	if (y < 745.) {
		// Perspective compresses the far row of windows. The darker
		// underside leads into small pools of moving amber on the cobbles.
		float lane = alley_mouth(p)*(1.-smoothstep(725.,745.,y));
		float travel = smoothstep(694.,740.,y);
		float source = 361.+(p.x-361.+fold*6.)/(.28+.31*travel);
		vec2 car = carriage(source,16.);
		float broken = smoothstep(.32,.82,.43*stone.r+.57*rake.b+.32*fold);
		vec3 bounce = vec3(1.,.555,.223)*car.x*(.13+.67*broken+.51*chop);
		float occlusion = .29*car.y*(1.-.63*car.x);
		vec3 dusk = vec3(.075,.103,.221)+.13*(stone.r-.5);
		vec3 lane_light = mix(dusk,road,.40+.44*travel)*(1.-occlusion)+bounce;
		road = mix(road,lane_light,lane);
		alpha += (1.-alpha)*lane*(.43+.34*travel);
		// The steel shoes sit above the water. Their short reflected
		// footings and the sill at the inn sit below the moving streaks.
		alpha *= 1.-strip(pier(p.x),27.,.9)*(1.-smoothstep(730.,732.,y));
	}
	COLOR = vec4(road*(1.-.74*foreground),alpha);
}
