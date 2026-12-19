shader_type canvas_item;
render_mode unshaded;
uniform sampler2D grit : repeat_enable, filter_linear;
uniform float seconds;
uniform vec2 train;
uniform ivec3 dark_panes;
uniform vec3 beacon;
uniform vec4 stairs = vec4(1.);
uniform vec4 alley = vec4(1.);
uniform vec3 head = vec3(1.);
uniform vec4 fixtures = vec4(1.);
uniform vec3 signs = vec3(1.);
uniform vec4 lights = vec4(1.);
uniform vec3 counter = vec3(1.);
uniform vec4 seats = vec4(1.,0.,1.,0.);
uniform vec4 cab; // rear bulb heights and indicator levels
uniform vec2 axles = vec2(764.,749.);
uniform vec2 bar;
uniform vec3 wake;
uniform vec3 levels;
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
	vec2 delta = (p-origin.xy)*vec2(1.,4.25);
	float crest = length(delta) + 3.*fold - age*(238.-84.*age);
	float arc = strip(crest,3.,2.7) + .52*strip(crest+12.,2.4,2.);
	float trough = strip(crest+6.,3.8,3.);
	float fade = (1.-smoothstep(.065,1.05,age))*(.28+.91*glint);
	float flash = strip(crest,7.,6.)*(1.-smoothstep(.0,.14,age));
	return vec2((arc-trough)*sign(delta.x),.65*arc-.12*trough+flash)*fade;
}

// Long shutter streaks broken by the ripple field. Each parabolic column
// has a coloured penumbra and a much smaller incandescent core.
float shaft(float delta, float w) {
	float a = pool(delta, w);
	return a*(.37+.91*a)+.109*pool(delta, 2.3*w);
}

// Each 452-unit coach has three pairs of windows. The two rear cars
// carry one more by the aisle. Keep the broken tube with its own window.
float train_light(float offset) {
	int car = int(clamp(floor(.5-offset/452.),0.,2.));
	float local = offset + 452.*float(car) + 223.;
	float bank = clamp(floor((local-21.)/114.),0.,3.);
	float pane = local-bank*114.;
	float right = step(76.5,pane);
	int bit = min(6,int(bank*2.+right));
	float bulb = float(1-((dark_panes[car] >> bit)&1));
	float end = car == 0 ? 352. : 422.;
	float row = smoothstep(22.,38.,local)*(1.-smoothstep(end-12.,end,local));
	return row*(.037+.277*bulb*strip(pane-57.-39.*right,12.,4.));
}

vec3 shop_lights(float x, float depth) {
	vec3 amber = vec3(1., .50, .121);
	vec3 ice = vec3(.127, .70, 1.);
	vec3 light = vec3(.0);
	if (x < 620.) {
		// A cool path back to the vanishing point. The viaduct masks
		// most of the train. Its three rows of lit windows skim the water.
		light += vec3(.056, .132, .32)*pool(x-358., 157.);
		light += vec3(.28, .67, 1.)*(shaft(x-364., 9.)+.34*shaft(x-334., 7.));
		vec4 pools = vec4(shaft(x-445.,10.),shaft(x-411.,8.),shaft(x-390.,5.),shaft(x-53.,17.));
		float paper = dot(pools*alley, vec4(.87,.69,.4,.94)) + .88*head.z*shaft(x+196.,24.);
		light += vec3(1.,.49,.19)*paper;
		light += vec3(.21,.42,.86)*(.47*shaft(x-478.,5.)+.53*shaft(x-288.,8.));
		light += amber*(.25*pool(x-153.,70.)+.89*shaft(x-153.,18.))*signs.x;
		float offset = (x-train.x)*train.y;
		float glow = train_light(offset);
		light += beacon*(.14+.29*depth)*shaft(x-411.5,5.);
		float beams = head.x*shaft(offset-184.,11.)+head.y*shaft(offset-206.,11.);
		light += vec3(1.,.67,.35)*glow + vec3(.73,.87,1.)*beams*.57;
	}
	if (x>480.) {
		vec4 lamp = vec4(pool(x-651.,16.),pool(x-660.,12.),shaft(x-679.,10.),shaft(x-813.,12.));
		light += amber*dot(lamp*stairs, vec4(.16,.31,.91,.71));
		light += vec3(.046,.101,.27)*pool(x-660.,154.)*(.83+depth);
		light += vec3(1.,.67,.26)*shaft(x-bar.x,14.)*step(1.,bar.y)*(.57+.48*depth);
		light += vec3(1.,.233,.081)*signs.y*(1.1*shaft(x-876.,14.)+.2*pool(x-876.,51.));
	}
	if (x>811.) {
		// The high bay windows cast a family of broad, soft colours.
		// Street-level reflections occlude these around the counter.
		float bar_front = strip(x-1148.,173.,26.);
		float panes = strip(mod(x-960.,92.)-46.,39.,9.);
		vec3 neon = ice*levels.z*.28 + vec3(1.,.084,.32)*levels.y*.145 + amber*levels.x*.074;
		light += neon*panes*strip(x-1180.,236.,42.)*depth;
		light += vec3(.04,.122,.3)*pool(x-1444.,58.);
		float spill = fixtures.z*shaft(x-1410.,19.) + fixtures.w*shaft(x-1475.,19.);
		light += vec3(.28,.824,1.08)*spill*(.4+.59*strip(mod(x,18.)-9.,4.,3.));
		float paper = fixtures.x*shaft(x-965.,17.) + fixtures.y*shaft(x-1330.,17.);
		light += (1.36-.31*depth)*vec3(1.,.126,.065)*paper;
		light += vec3(1.,.21,.078)*shaft(x-1544.,16.)*signs.z*.72;
		// Cool seams split the amber streaks below each stool.
		float key = mix(counter.x,counter.y,smoothstep(1053.,1109.,x));
		key = mix(key,counter.z,smoothstep(1162.,1218.,x));
		float bowls = .5*shaft(x-1087.,15.)+.57*shaft(x-1214.,14.);
		float sparks = shaft(x-1018.,9.) + shaft(x-1138.,13.) + shaft(x-1258.,11.);
		float screen = strip(mod(x+18.,70.)-35.,8.,7.);
		vec3 fire = vec3(1.,.61,.22)*(.14+bowls+.27*screen+1.12*sparks);
		light += bar_front*fire*(.051+.949*key);
		light += vec3(.078,.119,.39)*pool(x-1765.,170.);
	}
	return light;
}

// Equal-width paint bands in road coordinates. Gaps grow towards the lens.
float crossing(vec2 p, float coarse, float speck, float distant) {
	float dy = p.y-776.;
	float width = 110.+.78*dy;
	float bands = strip(p.x-453.+1.36*dy,width,1.18+1.51*distant);
	float distance_y = 91.*log(1.+max(dy,0.)/91.);
	float stripe = strip(mod(distance_y,10.95)-5.,3.15,.36+.76*distant);
	float zebra = bands*stripe*smoothstep(0.,5.,dy);
	return zebra*smoothstep(.032,.30,speck+.14*coarse);
}

// Three-quarter cab mirror. Use the rear axle contact and the shallower
// front tyre contact to recover the foreshortened line of the running board.
vec3 cab_mirror(vec3 road, vec2 p, float fold, float polish, float chop) {
	float x = p.x;
	float side = clamp((x-216.)/109.,0.,1.);
	float ground = 789.+5.*smoothstep(90.,234.,x)-20.*smoothstep(234.,322.,x);
	float drop = p.y-ground;
	float low = 772.-side*18.;
	float sy = ground-drop*1.17 + fold*(4.+max(drop,0.)*.26);
	float body = strip(x-207.,140.,7.) * smoothstep(669.,728.,sy) * smoothstep(-14.,0.,drop);
	float shade = strip(x-207.,155.,19.) * (1.-smoothstep(1.,34.,drop))*smoothstep(-30.,-3.,drop);
	road *= 1.-.86*max(body*polish,shade);
	// Reflected sill, chrome strip and wheel rims, visible in the gaps
	// between the red brake beams. Cab height changes when a tyre gives way.
	float sag = mix(cab.x,cab.y,clamp((x-88.)/100.,0.,1.))-734.;
	float bumper = strip(sy-low+9.-sag,2.9,1.4)*strip(x-201.,132.,10.);
	float rim = length((vec2(x,sy)-vec2(234.,axles.x))*vec2(2.,1.));
	float hub = length((vec2(x,sy)-vec2(322.,axles.y))*vec2(2.,1.));
	float wheels = strip(rim-18.,2.8,2.1)+strip(hub-15.,2.3,2.)+.43*strip(min(rim,hub),8.,4.);
	float bodyline = strip(sy-low+40.,6.,4.)*strip(x-278.,57.,9.);
	road += vec3(.28,.34,.61)*bumper*body*chop;
	road += vec3(.84,.52,.28)*wheels*body*(.16+.74*chop);
	road += vec3(.47,.242,.08)*bodyline*body*chop;
	// On dry patches only the very brightest lights survive.
	float left = lights.x*shaft(x-87.,18.);
	float right = lights.y*shaft(x-189.,17.);
	float brakes = left*strip(sy-cab.x,10.,6.)+right*strip(sy-cab.y,10.,6.);
	float sheet = smoothstep(-10.,8.,drop)*(1.-smoothstep(78.,159.,drop));
	vec3 red = vec3(1.34,.018,.018)*(left+right) + vec3(.83,.29,.18)*brakes;
	red += vec3(.98,.37,.025)*(right*cab.z+left*cab.w);
	road += red*sheet*(.069+.88*chop);
	road += vec3(1.,.68,.21)*shaft(x-182.,17.)*lights.z*chop*smoothstep(858.,918.,p.y);
	road += vec3(1.,.72,.34)*shaft(x-352.,18.)*lights.w*(.18+chop)*strip(p.y-790.,30.,26.);
	return road;
}

// Independent glints at a scale below the long streaks. Stagger the cells
// so consecutive raindrops never arrive along a single perspective line.
vec2 drops(vec2 p) {
	vec2 tiles = p*vec2(.032,.127);
	vec3 seed = texture(grit,(floor(tiles)+.5)/64.).rgb;
	vec2 d = fract(tiles)-.5-(seed.xy-.5)*.38;
	float age = fract(seconds*(.94+.32*seed.z)+seed.x);
	float radius = .045+.25*age;
	float delta = length(d)-radius;
	float edge = strip(delta,.055,.043);
	float fade = (1.-smoothstep(.1,.68,age));
	float spark = strip(length(d),.058,.033)*(1.-smoothstep(.08,.31,age));
	return vec2(edge*fade*(.5+d.y*2.),spark)*(.33+.67*seed.y);
}

// Thin wooden legs interrupt the light immediately below each seat. Use
// the same base pivot as the two loose stools when a shot topples one.
float stools(vec2 p) {
	float x = p.x;
	float y = 765.-p.y;
	float axis = x<1050. ? 1020. : (x<1204. ? 1170. : 1290.);
	vec2 d = vec2(x-axis,y);
	if (x>1050. && x<1150.) {
		d = mat2(vec2(seats.x,-seats.y),seats.yx)*vec2(x-1106.,y) + vec2(14.,0.);
	} else if (x>1178. && x<1264.) {
		d = mat2(vec2(seats.z,-seats.w),seats.wz)*vec2(x-1218.,y) - vec2(14.,0.);
	}
	float relief = strip(abs(d.x)-14.-.14*d.y,1.82,1.26)*strip(d.y+18.,18.,1.2);
	float cushion = strip(d.x,14.,1.9)*strip(d.y+36.,4.,2.4);
	return .72*max(cushion,relief)*(1.-smoothstep(0.,43.,-y));
}

void fragment() {
	vec2 p = world;
	float y = p.y;
	float depth = clamp((y-755.)/155.,0.,1.);
	// Soften subpixel crests on small phones without disturbing the footprint
	// of lights, grilles or paint as the scope magnifies the road.
	float distant = smoothstep(1.,2.4,fwidth(y));
	vec3 ponds = texture(grit,p*vec2(.000163,.00123)).rgb;
	vec3 stone = texture(grit,p*vec2(.0068,.0162)).rgb;
	vec3 flake = texture(grit,p*vec2(.00124,.0106)+vec2(.0004,-.0028)*seconds).rgb;
	vec3 swell = texture(grit,p*vec2(.00037,.0032)+vec2(.0,.0024)*seconds).rgb;
	vec3 rake = texture(grit,p*vec2(.00046,.0153)).rgb;
	float wet = smoothstep(.31,.61,ponds.r*.51+.20*swell.b+.29*rake.y);
	float fold = flake.r-.5+.36*(swell.g-.5)+.23*(stone.r-.5)+.34*(rake.r-.5);
	vec2 ring = wave(hit,p,fold,flake.g)+wave(wake,p,fold,flake.g);
	float x = p.x + fold*(7.+22.*depth) + ring.x*32.;
	float edge = y + .44*stone.r;
	float paving = smoothstep(122.,134.,abs(p.x-436.));
	float joint = strip(mod(p.x+17.,94.)-47.,1.1,.68);
	float curb = strip(edge-784.,4.,1.)*paving;
	float tile = strip(edge-771.,8.,1.)*paving;
	float drain = strip(mod(p.x,341.)-265.,25.,1.)*curb;
	float slot = mod(p.x+.34*edge,7.)-3.5;
	float grate = drain*strip(slot,1.68,.76)*strip(edge-784.,3.6,.56);
	float paint = crossing(vec2(p.x,edge),ponds.b,stone.g,distant);
	vec3 floor_ink = mix(vec3(.057,.071,.164),vec3(.012,.019,.058),.6*wet+depth*.31);
	floor_ink += tile*vec3(.042,.033,.071)+paint*vec3(.47,.492,.588);
	floor_ink += curb*.063-joint*.064*(curb+tile)-.045*paving*strip(y-788.,1.25,.69);
	floor_ink += vec3(.082,.099,.16)*drain*(strip(slot+2.1,.56,.51)+strip(edge-780.,.72,.51));
	floor_ink += (.044+.069*(1.-wet))*(stone.r-.5)+.032*(rake.x-.5);
	vec3 lamps = shop_lights(x,depth);
	// The broad vertical streak is stationary. A much smaller moving normal
	// breaks its edges and leaves dark pockets between individual glints.
	float ridge = smoothstep(.51,.76,.73*flake.b+.27*swell.r+.17*fold);
	float streak = smoothstep(.69,.91,flake.g+.16*stone.g);
	float chop = (.41+.59*wet)*(.046+.22*flake.g+.92*ridge+.54*streak);
	float ruts = strip(y-823.-.004*p.x,4.2,2.1)+strip(y-853.-.004*p.x,5.7,2.8);
	// Runnels of standing water collect along the two old tyre tracks.
	float line = smoothstep(.71-.12*distant,.88+.12*distant,rake.b+.22*stone.g);
	chop = chop*(.92-.41*ruts) + line*(.08+.77*wet+.35*ruts);
	float ripple = strip(edge-790.,.69,.54)+.71*strip(edge-807.,.58,.54)*wet;
	chop += .52*paving*strip(edge-779.,.78,.58)+.37*ripple;
	float contact = .24*strip(edge-771.,6.,6.)+.22*strip(edge-778.,1.,.83);
	vec3 reflected = lamps*(.094+.108*wet + chop*(1.01-.22*depth)+contact*paving);
	float ceiling = dot(counter,vec3(pool(x-1018.,55.),pool(x-1138.,55.),pool(x-1258.,55.)));
	float throb = .26*ceiling + .24*fixtures.x*pool(x-965.,39.) + .24*fixtures.y*pool(x-1330.,39.);
	reflected += vec3(1.,.51,.074)*throb*strip(y-770.,7.,16.);
	reflected += vec3(.038,.097,.19)*pool(x-350.,65.)*strip(y-723.,22.,22.);
	reflected *= (1.-.71*curb-.64*paint);
	vec3 road = (floor_ink+reflected)*(1.-.81*grate);
	// Fine silvery catches across rough stones around each reflected source.
	float facets = smoothstep(.79,.909,stone.b+.13*rake.x)*smoothstep(.31,.77,wet);
	road += facets*(1.-.54*distant)*(vec3(.046,.068,.13)+lamps*.33);
	if (p.x>850. && p.x<1320. && y<813.) {
		float rise = y-765.;
		vec2 q = vec2(mix(p.x,x,smoothstep(0.,32.,rise)),y+fold*rise*.22);
		float shadow = stools(q);
		float wheel = length(vec2(abs(q.x-912.)-32.,q.y-786.));
		shadow += .64*strip(wheel-20.,2.3,1.)*(1.-smoothstep(5.,42.,rise));
		road *= 1.-shadow;
	}
	if (p.x < 440.) {
		road = cab_mirror(road,vec2(x,y),fold,.76+.24*wet,chop);
	}
	vec2 rain = drops(p)*(1.-.47*distant);
	road += (.31*lamps+vec3(.18,.248,.39))*(.94*rain.x+1.24*rain.y);
	road += (lamps*.71+vec3(.27,.42,.56))*ring.y;
	float foreground = smoothstep(901.,1170.,y);
	float alpha = smoothstep(719.,737.,y+fold*5.);
	COLOR = vec4(road*(1.-.74*foreground),alpha);
}
