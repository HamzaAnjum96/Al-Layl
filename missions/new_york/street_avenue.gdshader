shader_type canvas_item;
render_mode unshaded;

// All surfaces meet at the same pitched curb. Slabs catch broad, still
// pools of light. Only standing water on the asphalt breaks the image.
uniform float clock;
uniform sampler2D grit : filter_linear, repeat_enable;
uniform vec3 impact = vec3(0.,0.,-2.);
uniform float lobby;
uniform float library = 1.;
uniform float lightning;
uniform vec4 lamps;
uniform vec4 lamp_x;
uniform vec3 pane_x;
uniform vec3 entry;
uniform vec4 uprights;
uniform vec4 piers;
uniform vec2 source_depth; // elevated line, pharmacy and alley lamp
// Independent lamp, red sign and mains indicators, then each storefront.
// Express is the moving interval on the track and the two car lenses.
uniform vec4 district; // w is the caged kitchen light
uniform vec2 kitchen; // projected centre and signed parallax at the door
uniform vec4 shops;
uniform vec4 express;
varying float foot;
varying vec2 world;
varying vec2 travel;

#include "res://missions/new_york/depth.gdshaderinc"
void vertex(){
	world=VERTEX;
	foot=UV.y+1.;
	travel = depth_offset(world);
	VERTEX += travel;
}

float hash(vec2 p){
	vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
float pool(float x,float center,float width){
	float span=(x-center)/width;
	return max(0.,1.-span*span);
}
float strip(float delta,float width){
	return 1.-smoothstep(width*.48,width,abs(delta));
}
float lamp(float x,float width){
	vec4 a=max(vec4(0.),1.-abs(vec4(x)-lamp_x)/width);
	return dot(lamps,a*a);
}
float windows(float x,float width){
	return district.z*(pool(x,pane_x.x,width)+pool(x,pane_x.y,width)+library*pool(x,pane_x.z,width));
}
vec3 amber(float a){
	// Burnt sienna at the edges of a patch, pale amber at its core.
	return vec3(.82,.265,.102)*min(1.,a)+vec3(.26,.385,.146)*max(0.,a-.50)
		+vec3(.06,.24,.25)*max(0.,a-1.14);
}
// Skylight from the break between the two buildings and each local
// source scattered on the sidewalk. Distinct dry and wet footprints
// prevent the neon from simply painting the whole alley red.
const vec4 SHOP_X = vec4(1534.,1654.,1767.,1875.);
const vec3 CORAL = vec3(1.,.127,.164);
const vec3 SKY = vec3(.154,.353,.93);
vec3 storefront(float x, float spread) {
	vec4 dx = (x - SHOP_X)/spread;
	vec4 lit = shops*max(vec4(0.), 1.-dx*dx);
	return vec3(1.,.565,.241)*(lit.x+.79*lit.y)
		+ vec3(.90,.256,.12)*lit.z + vec3(.96,.749,.404)*lit.w;
}
vec3 alley_light(float x, float v, float neon) {
	float well = pool(x,1417.,83.+v*29.);
	float glow = district.x*pool(x,1455.+5.*v,58.+v*33.);
	float bank = district.z*pool(x,1378.,52.);
	vec3 doors = storefront(x,44.+v*25.);
	vec3 lamp_spill = vec3(1.,.58,.235)*(glow*.64+bank*.118);
	vec3 ambient = SKY*(.16*well+.40*pool(x,1417.,22.+21.*v));
	return ambient + lamp_spill + doors*.44 + CORAL*neon*.38*pool(x,1532.,64.);
}

// Use the current block position, including parallax, for the moving
// band of compartment lights. A wide, low sheen leads the reflected car
// and the sharper window streaks are confined to open stretches of water.
vec4 rail_glow(float rx,float v,float wet,float breakage){
	if (express.x>=express.y || rx<express.x-207. || rx>express.y+83.)
		return vec4(0.);
	float lengthways = (rx-express.x)*(456./440.);
	float car = mod(lengthways,456.);
	float doors = mod(car-63.5+82.5,165.)-82.5;
	float row = mod(car-90.,165.);
	float mullion = abs(mod(row,29.)-14.5);
	float band = smoothstep(13.,31.,car)*(1.-smoothstep(419.,443.,car));
	float window = strip(mullion,13.)*step(90.,car)*step(row,116.)+.68*strip(abs(doors)-10.,9.);
	float track = strip(v-84.,43.);
	float streak = strip(v-84.,17.);
	float lit = (window*.65*streak+.14*track)*band*wet*breakage;
	float spill = .19*wet*band+.082;
	vec3 carriage = vec3(.95,.47,.15)*(lit+.48*spill*track);
	carriage += vec3(.4,.59,.89)*strip(v-72.,2.2)*breakage*wet*band*.47;
	// The leading white lamp fans forward, while the ruby rear marker
	// draws a much shorter, thinner trace in the wake of the last car.
	float head = express.z*(pool(rx,express.x-49.,148.)*.22 + strip(rx-express.x-11.,25.));
	float tail = express.w*strip(rx-express.y+9.,27.);
	float lens_splash = (.11+wet*breakage)*strip(v-76.,41.);
	vec3 hot = vec3(1.,.79,.43)*head + vec3(1.,.102,.063)*tail;
	float sides = step(express.x,rx)*step(rx,express.y);
	// Steel interrupts the reflected hotel. The darkest passage
	// lies just below the broken streak of compartment lights.
	float cover = sides*wet*strip(v-80.,29.)*(.35+.22*strip(v-68.,9.));
	return vec4(sides*carriage+hot*lens_splash,cover);
}

void fragment(){
	vec2 p=world;
	float x=p.x;
	float y=p.y-.004*x;
	float grain=hash(floor(p*1.7))-.5;
	float texture_scale=texture(grit,p/vec2(256.,93.)).r-.5;
	float rough=texture(grit,p/vec2(2070.,458.)).b;
	float threshold=foot-.004*x;
	float west=1.-smoothstep(210.,620.,x);
	float neon = district.y*(.94+.06*sin(clock*7.5));
	vec3 col=vec3(0.);
	if(y<782.){
		float along=y-threshold;
		float t=clamp(along/(782.-threshold),0.,1.);
		float seam=765.+.0025*x;
		float row=step(seam,y);
		// Wide dressed flags, fan perspective and a staggered second row.
		float across=(x-entry.x+11.)/(1.+.0029*(y-783.));
		float unit=across/102.+.5+.51*row;
		float joint=abs(fract(unit+.5)-.5)*102.;
		float tile=hash(vec2(floor(unit),row));
		float channel=strip(y-seam,.88);
		float line=max(channel,strip(joint,1.12));
		float glint=max(strip(y-seam-1.1,.61),strip(joint-1.16,.52));
		float light=lobby*(pool(x,entry.x,184.+t*67.)*.31+pool(x,entry.x+3.,96.+t*35.)*.70);
		light+=.88*lamp(x,65.+t*17.)+.33*windows(x,44.+t*14.);
		// Gold light escapes the doorway as a fan. Interrupt the fan with
		// shadows from the revolving door and the two planters.
		float gate=x-entry.x-t*18.;
		float shadow=strip(gate+48.,9.+t*9.)+strip(gate-31.,5.+t*4.);
		light+=lobby*pool(gate,0.,78.+t*42.)*(.47-.38*shadow);
		light*=1.-.69*(strip(x+55.*t-entry.y,26.+t*8.)+strip(x-49.*t-entry.z,22.+t*7.));
		light*=1.26-.32*t;
		vec3 side = x>1210. ? alley_light(x,t,neon) : vec3(0.);
		// Diffuse movement on the pavement. Leave the bright, sharp
		// image for the water beyond the curb.
		if (express.y>express.x) {
			float passing = smoothstep(express.x-91.,express.x+17.,x) *
				(1.-smoothstep(express.y-12.,express.y+48.,x));
			float bars = strip(abs(mod(x-express.x,440.)-220.)-79.,76.);
			light+=.096*passing*(.39+.61*bars);
		}
		// Bounces from the curb give wet seams an occasional thin glint.
		float rain = texture(grit,vec2(x*.05, y*.91 + .21*sin(clock*2.+x*.07))/64.).r;
		float glimmer = smoothstep(.56,.79,rain);
		light += (lamp(x,80.)+.55*lobby*pool(gate,0.,142.)) * (.26+glimmer*.4);
		vec3 stone=mix(vec3(.108,.115,.238),vec3(.172,.222,.397),west);
		stone+=tile*vec3(.062,.052,.07);
		stone*=.92+.14*rough+.086*texture_scale;
		col=stone*(1.-.53*min(1.,light))+amber(max(0.,light)*(.84+rough*.17));
		col+=vec3(.115,.187,.29)*(.54+tile*.46)*smoothstep(.62,.92,rough);
		col+=side*(.7+.33*rough+.21*glimmer);
		// The plinth cuts the lamp fan. Keep the power leads legible on
		// the dark side even with red neon and the street lamp both lit.
		if(x>1270. && x<1478.) {
			float shade = strip(x-1376.+19.*t,65.)*(1.-smoothstep(.07,.79,t));
			col*=1.-.78*shade;
		}
		// The kitchen light reaches the flags at the foot of the granite
		// step. Keep the wet streak on the filament's sightline through
		// the bend in the pavement. The plinth clips its right shoulder.
		if (district.w>.5 && abs(x-kitchen.x)<47.) {
			float dx=x+travel.x-drift.x*lens.x*kitchen.y-kitchen.x;
			float pool_width=24.+t*17.;
			float cone=pool(dx,-t*6.,pool_width)*(1.-smoothstep(.14,1.,t));
			float notch=1.-smoothstep(7.,19.,dx);
			float edge=1.-smoothstep(0.,4.,abs(along-4.));
			float ribbon=strip(dx+texture_scale*5.,4.+8.*t);
			float facet=.62*glimmer+.41*rough+.25*edge;
			col+=vec3(1.,.474,.137)*cone*notch*(.29+.24*facet);
			col+=vec3(1.,.746,.392)*ribbon*facet*(1.-t)*.68;
		}
		col*=.46+.54*smoothstep(.1,6.,along);
		col+=vec3(.13,.23,.59)*glimmer*(.27+.43*west);
		// The trestle bears on the flagstones. Its iron shoes cut
		// the light from the shopfront and the river behind them.
		vec2 track = p + travel - drift*lens*source_depth.x;
		vec4 px = abs(track.x-piers);
		float pier = min(min(px.x,px.y),min(px.z,px.w));
		float shoe = strip(track.y-760.,6.)*strip(pier,24.);
		float cast_iron = strip(pier,13.)*strip(track.y-769.,15.);
		col*=1.-max(.72*shoe,.51*cast_iron);
		col*=1.-line*.51;
		col+=glint*(.43+.33*tile)*mix(vec3(.086,.102,.19),vec3(.45,.35,.19),min(light,1.));
		col*=1.-.46*strip(y-778.,.93);
		col+=vec3(.091,.093,.14)*strip(y-779.4,.65);
	}else if(y<792.){
		// Vertical stone face. A narrow bevel is the only place where a
		// reflection runs continuously across the width of the pavement.
		float h=y-782.;
		float unit=(x-18.)/117.;
		float joint=abs(fract(unit+.5)-.5)*117.;
		float tile=hash(vec2(floor(unit),1.));
		float warmth=.37*windows(x,51.)+.9*lamp(x,52.)+lobby*pool(x,entry.x+8.,175.);
		col=mix(vec3(.104,.107,.204),vec3(.41,.216,.188),clamp(warmth,.0,1.));
		col*=.58+.5*tile+.31*rough;
		col += vec3(.48,.225,.078)*warmth*(.47+.2*texture_scale);
		if (x>1210.) col+=alley_light(x,.84,neon)*(.23+.56*strip(h-1.,1.8));
		col*=1.-.89*smoothstep(2.2,8.,h);
		col+=strip(h-1.,1.8)*mix(vec3(.21,.24,.395),vec3(.77,.47,.21),min(1.,warmth))*(.86+.18*rough);
		col*=1.-.73*strip(joint,1.29);
		col*=1.-.44*strip(h-3.2,.79);
	}else{
		// The stone drains toward the gutter. Treat water depth as fixed
		// relief, independent of the ripples travelling across the film.
		float d = clamp((y - 792.) / 108., 0., 1.);
		float lane = y + .005*x;
		float track = strip(lane-826.,6.)+.74*strip(lane-884.,8.);
		vec3 bed = texture(grit,p/vec2(5200.,1380.)).rgb;
		vec3 mortar = texture(grit,p/vec2(980.,265.)).rgb;
		float water = .58*bed.g+.25*rough+.17*mortar.r-.064*track;
		float pool_edge = strip(water-.406,.022);
		float gutter = 1.-smoothstep(3.,12.,y-792.);
		float wet = max(smoothstep(.393,.539,water),.78*gutter);
		// Star-shaped splashes catch brief arcs of light. Their concentric
		// wakes then refract whatever the puddle is reflecting underneath.
		vec2 cell = p/vec2(86.,19.);
		vec3 seed = texture(grit,(floor(cell)+.5)/64.).rgb;
		vec2 delta = fract(cell)-.5 - .30*(seed.rg-.5);
		float t = fract(clock*(.78+.69*seed.g)+seed.b);
		float radius = .32*t;
		float front = length(delta)-radius;
		float pulse = smoothstep(.02,.13,t)*(1.-smoothstep(.15,.90,t));
		float ring = (strip(front,.035)-.56*strip(front+.068,.039))*pulse;
		float lip = ring*delta.y*5.;

		// A glancing impact produces a broader wave across the same surface.
		float age = clock-impact.z;
		float wake = 0.;
		if (age >= 0. && age < .86) {
			float dist = length((p-impact.xy)*vec2(1.,4.4));
			float phase = dist - 64.*(1.-exp(-age*1.72));
			wake = (strip(phase,4.7)-.68*strip(phase+6.,4.3)) * (1.-smoothstep(.09,.85,age));
		}
		vec3 rip = texture(grit,p/vec2(1710.,146.)+vec2(.016,.009)*clock).rgb;
		vec3 sliver = texture(grit,p/vec2(805.,77.)+vec2(-.013,.012)*clock).rgb;
		float facet = smoothstep(.435,.525,mortar.b*.68+rip.r*.32);
		float nick = smoothstep(.57,.66,sliver.r*.5+rip.b*.5);
		float edge = strip(.55*rip.r+.45*mortar.g-.565,.049);
		// Nearly still in deep puddles. A thin film breaks the mirror
		// into jagged gold flecks and overlapping royal-blue brushstrokes.
		vec2 bend = (rip.gb-.5)*vec2(15.,3.4) + (sliver.gb-.5)*vec2(11.,4.);
		bend *= .29+.83*(1.-wet)+.46*facet;
		bend += (mortar.gb-.5)*vec2(33.,4.)*nick;
		bend += (ring*delta + .77*wake)*vec2(41.,11.);
		// Sample the reflected image in the source's plane. Water,
		// aggregate, trampling and impacts still use the road coordinates.
		float ray_x = x + travel.x + bend.x - .028*d*(x-entry.x);
		float u = ray_x - drift.x*lens.x*elevation.w;
		float v = y + bend.y - 792.;
		float sky = .88*pool(u,220.,399.) + .45*pool(u,1490.,316.)
			+ .64*pool(u,-214.,243.) + .38*pool(u,1868.,203.);

		// Dark, matte bitumen in the gaps. Long broken seams and isolated
		// chips keep the carriageway distinct from the river behind it.
		vec3 horizon = vec3(.19,.32,.68)*(.43+.84*sky);
		float aggregate = .83+.41*rough+.27*texture_scale;
		col = mix(vec3(.097,.081,.196),vec3(.034,.039,.106),wet);
		col *= aggregate - .23*track;
		col += horizon * (.105*sky+wet*(.13+.12*rip.g+.12*facet)+.16*pool_edge);
		float course = abs(fract((lane-804.)/42.+.5)-.5)*42.;
		float stone = (x-entry.x)/(1.+d*.28)+.47*floor((lane-804.)/42.)*116.;
		float joint = abs(fract(stone/116.+.5)-.5)*116.;
		float gap = max(strip(course,.97),strip(joint,1.78));
		float bevel = max(strip(course-1.,.66),strip(joint-1.74,.88));
		float thin = (1.-.72*wet)*smoothstep(.21,.82,bed.b);
		float cold = pool(u,-143.,13.) + .67*pool(u,1810.,23.) + pool(u,119.,12.)
			+ pool(u,196.,24.) + pool(u,435.,26.)
			+ .64*pool(u,pane_x.x+44.,11.) + .53*pool(u,pane_x.y+45.,19.) + pool(u,elevation.y+37.,24.);
		col += vec3(.22,.36,.78)*cold*(.045+wet*(.2*facet+.46*nick));
		// The actual posts cast a broken blue-black lattice in the first
		// band of water along the river. Leave the pale, lit caps intact.
		float iron = abs(fract((u+4.+.08*v)/93.5)-.5)*93.5;
		float fence = strip(iron,5.1)+strip(v-24.,2.)+.7*strip(v-44.,1.2);
		col *= 1.-.49*min(1.,fence)*west*wet*(1.-smoothstep(35.,54.,v));

		// The lamps run down in vertical streaks. Two narrow banks of
		// golden light touch the street directly below the revolving drum.
		vec4 bars = abs(vec4(u)-uprights);
		float mullion = min(min(bars.x,bars.y),min(bars.z,bars.w));
		float gate = abs(u-entry.x);
		float drum = strip(gate,136.)*(1.-smoothstep(46.,68.,v));
		float panes = drum*(1.-.83*strip(mullion,8.));
		float brass = drum*(.86*strip(mullion-4.,3.)+.74*strip(gate,11.));
		// Coffer lights form a wider, reflected fan below the doorway.
		float fan = strip(gate,254.)*smoothstep(55.,68.,v)*(1.-smoothstep(82.,94.,v));
		float ray = gate/(31.+.35*(v-56.));
		float beam = abs(fract(ray+.5)-.5);
		float coffers = fan*(1.-.83*strip(beam,.134))*(1.-.56*strip(v-73.,2.4));
		float steps = strip(gate,126.)*(strip(v-5.,1.55)+.7*strip(v-11.,1.3));
		float fire = lamp(u,22.+d*9.)+.52*windows(u,24.);
		float sharp = lamp(u,8.+d*2.)+.43*windows(u,8.);
		float glow = lamp(u,65.+d*19.)+.32*windows(u,55.)+.55*lobby*pool(u,entry.x,183.);
		float light = .81*fire + sharp*.55 + lobby*(.55*panes+.45*coffers+.55*brass+.66*steps);
		float cast = (1.07-.26*d)*(.9+.23*pool(x,entry.x,264.));
		float glint = (.11+1.13*wet)*(.63+sliver.b*.34+.33*nick);
		float energy = cast*(glow*(.20+.18*wet)+light*glint);
		energy *= (.79+.16*rough+.13*texture_scale)*(1.-.38*facet);
		energy += (.19*edge+.34*nick+.10*pool_edge)*(glow+.53*light);
		energy *= 1.-thin*gap*.76;
		col += horizon * (.035+.10*wet)*edge;
		col *= 1.-.63*gap*thin;
		col = col*(1.-min(1.,energy)*.68)+amber(max(0.,energy));
		vec3 sky_glint = mix(vec3(.43,.59,1.),vec3(1.,.79,.46),min(1.,glow+light));
		col += sky_glint*(bevel*thin*.24 + (.12+.33*wet)*max(0.,lip)+.57*max(0.,wake));
		col *= 1.-wet*.56*max(0.,-lip);
		// Break vertical sources into reflected fragments. The distant
		// opening stays cold when the mains, shop or alley lamp goes out.
		float film = (.51+.32*sliver.r+.56*nick+.34*edge)*(1.-.49*facet);
		if (x>1190.) {
			u = ray_x - drift.x*lens.x*source_depth.y;
			float mirror = (.074+1.09*wet)*film;
			float lamp_dx = u-1455.;
			float sign_dx = u-1532.;
			float far_light = pool(u,1414.,35.)*(.54+.35*strip(v-28.,27.));
			float yard = district.x*(.44*pool(u,1455.,44.)+.98*strip(lamp_dx,14.+d*5.));
			float hot = .96*strip(lamp_dx,6.)*district.x;
			float copper = (strip(u-1360.,8.)+strip(u-1397.,8.))*.57;
			float cans = district.z*copper*(1.-smoothstep(27.,54.,v));
			// Paired glass highlights skirt the dark centre of the neon box.
			float letters = .46+.54*strip(mod(v,16.)-8.,6.);
			float red = neon*(.32*pool(u,1532.,64.) + letters *
				(.76*strip(sign_dx,21.)+.54*strip(abs(sign_dx)-13.,6.)));
			vec3 shop = storefront(u,33.+8.*d)*(1.-smoothstep(46.,93.,v));
			vec3 glow_east = CORAL*red + SKY*far_light + .58*shop;
			glow_east += vec3(1.,.486,.133)*(yard+cans) + vec3(.56,.58,.36)*hot;
			// A short, broken reflection on the road. Use this lamp's own
			// depth rather than pinning the glint to the pharmacy.
			float door_dx=ray_x-drift.x*lens.x*kitchen.y-kitchen.x;
			float door=strip(door_dx,6.+4.*d)*(1.-smoothstep(4.,48.,v));
			glow_east+=vec3(.84,.446,.137)*district.w*door;
			col+=glow_east*mirror*(1.-.57*thin*gap);
			col+=.12*alley_light(u,1.,neon)*(.27+wet);
		}
		// Unlike the fixed hotel far beyond the street, the elevated
		// line is nearly overhead. Use the screen-aligned track centre.
		float rail_x = x + travel.x + bend.x;
		vec4 trail = rail_glow(rail_x,v,wet,film);
		// Each column blocks the reflected train on the same sightline.
		// The pier owns a dark broken streak even on an empty track.
		vec4 dx = abs(vec4(x+travel.x-drift.x*lens.x*source_depth.x)-piers);
		float pillar = min(min(dx.x,dx.y),min(dx.z,dx.w));
		float obscured = strip(pillar,14.+4.*d);
		trail *= 1.-obscured;
		col *= 1.-.58*obscured*wet*film;
		col*=1.-trail.a;
		col+=trail.rgb*(1.-.49*min(col,vec3(1.)));
		col *= .38+.62*smoothstep(792.,797.,y);
	}
	col+=vec3(.20,.31,.65)*lightning*(.28+.24*rough);
	col+=(grain*.037+texture_scale*.034)*vec3(.84,.87,1.);
	COLOR=vec4(col,1.);
}
