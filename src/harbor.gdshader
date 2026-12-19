shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Vertex space stays in art points even when looking through the scope.
varying vec2 plate;
uniform vec2 moon = vec2(420.,177.);
uniform vec2 mooring = vec2(0.);
uniform float arcade_shift = 0.;
uniform float seconds = 0.;
uniform float moon_size = 61.;
uniform vec4 zenith: source_color = vec4(.0627,.0745,.239,1.);
uniform vec4 sky_blue: source_color = vec4(.21,.306,.686,1.);
uniform vec4 haze: source_color = vec4(.51,.541,.87,1.);
// Independent air at the horizon and on the near channel. The sky wash
// builds from the waterline so the zenith keeps the ink of a night sky.
uniform vec4 sky_fog : source_color = vec4(.62,.71,.95,.33);
uniform vec4 channel_fog : source_color = vec4(.32,.46,.79,.19);
uniform bool deck_light = true;
uniform vec2 pier = vec2(127., 0.);
uniform float horizon = 503.;
uniform float squall = .28;
// The near wall and deck occlude the rest of the channel. Extend these
// limits when instancing the waterfront behind a wider opening.
uniform vec2 channel_corner = vec2(906.,714.);

void vertex() {
	plate = VERTEX;
}

// Two intersecting circles give the moon an uninterrupted sharp cusp at 4×.
vec3 air(vec2 p, float pixel) {
	vec2 d = (p-moon)/moon_size;
	float r = length(d);
	float altitude = p.y + 29.*cos(.004*p.x+.89);
	vec3 ambient = mix(zenith.rgb, sky_blue.rgb, smoothstep(-30.,327.,altitude));
	ambient = mix(ambient,haze.rgb,smoothstep(224.,436.,altitude));
	// The western sky keeps a little violet afterglow between layers
	// of cool haze, with the moon strongest on the lower cusp.
	ambient += vec3(.04,.144,.178)*exp(-.089*r*r);
	float west = (1.-smoothstep(80.,810.,p.x))*smoothstep(150.,375.,altitude);
	ambient += vec3(.208,.043,.024)*west;
	vec3 night_air = sky_fog.rgb + (haze.rgb - vec3(.51,.541,.87)) * .80;
	ambient = mix(ambient, night_air, sky_fog.a*smoothstep(159.,460.,altitude));
	float phase = max(r-1.,.943-length(d-vec2(.409,-.352)));
	float halo = max(0.,phase);
	ambient += vec3(.162,.156,.15)*exp(-halo*2.56);
	ambient += vec3(.24,.126,.058)*exp(-halo*9.8);
	// A broad silver aureole and a faint second edge in the mist.
	vec3 lunar = mix(vec3(.59,.68,1.),vec3(.45,.86,1.),squall);
	float bow = max(0.,1.-abs(r-1.88)*4.4);
	float drift = .78 + .21*sin(seconds*.76 + .43);
	ambient += lunar * (.033*bow*bow + .105*exp(-halo*.91)) * drift;
	vec3 ivory = mix(vec3(1.,1.,.978),vec3(.91,.88,.72),smoothstep(.39,1.,d.y));
	return mix(ambient,ivory,1.-smoothstep(-pixel/moon_size,pixel/moon_size,phase));
}

float rand1(float x){
	return fract(fract(x*.1031)*(x+5.33)*6.32);
}

// Staggered tapering strokes. Their ends always fit inside one cell, so
// scrolling across any cell boundary leaves a continuous patch of water.
// The row_size argument is the height of a screen pixel in cell space.
vec2 crest(vec2 coord, float t, float row_size) {
	float row = floor(coord.y);
	float stagger = rand1(mod(row*23.,107.));
	coord.x += stagger;
	float n = rand1(mod(floor(coord.x)*11. + row*37., 97.));
	float phase = t*(.7+.33*n) + n*6.283;
	float sway = sin(phase);
	vec2 d = fract(coord) - vec2(.5+.064*sway,.5);
	float taper = .253+.080*cos(phase*1.56) + .031*stagger;
	d.x *= 1. / taper;
	// A short hooked crest on one end and a long tail on the other.
	float bend = (.5-n)*d.x;
	d.y += .098*bend + (.044+.016*sway)*(abs(d.x+.61*sway)-.52);
	float profile = max(abs(d.x), abs(.61*d.x+.2+.26*sway));
	float height = .205+.054*sway + .049*n;
	float side = max(profile - 1., abs(d.y) - height*(1.-profile));
	float aa = clamp(row_size*.56,.023,.139);
	return vec2(1. - smoothstep(-aa,aa,side),n);
}

// A strike on the water briefly draws two arcs, leaving open ends.
// Work only within the visible harbour strip. Each cell hosts one drop.
float rain_ring(vec2 p, float pixel) {
	vec2 cell = floor(p / vec2(75.,18.));
	float seed = rand1(mod(cell.x*41. + cell.y*13., 347.));
	float pulse = seconds * (.62 + .57*seed) + seed*16.;
	float age = fract(pulse);
	float stage = floor(pulse) + seed*24.;
	// Perspective compresses the ring vertically on the water.
	vec2 center = vec2(.5,.5) + (vec2(rand1(stage),rand1(stage+21.))-.5)*.47;
	vec2 d = (fract(p / vec2(75.,18.)) - center)*vec2(75.,88.);
	float distance_from_hit = length(d);
	float radial = abs(distance_from_hit - (1.+16.*age*(2.-age)));
	float arc = 1.-smoothstep(.3,1.,abs(d.x)*.055);
	float aa = max(pixel * 1.85,.23);
	float life = 1. - smoothstep(.055,.65,age);
	float rim = 1.-smoothstep(1.35-aa,1.35+aa,radial);
	float lens = 1. - smoothstep(.0,4.+aa,distance_from_hit);
	return (rim*arc + lens*max(0.,1.-age*13.))*life*(.29+.71*seed);
}

vec3 water(vec2 p, float pixel) {
	float z = max(0.,p.y-horizon);
	float t = seconds*.58;
	float shore = p.x - arcade_shift;
	float band = log2(1.+.0075*z);
	float dz = pixel*.01082 / (1.+.0075*z);
	// The bridge throws a broad, cool shadow to the right of the dhow.
	// Only the channel on the left catches direct moonlight.
	float moonlit = 1.-smoothstep(434.,662.,shore+z*.39);
	float near = smoothstep(-10.,161.,z);
	vec3 sea = mix(vec3(.231,.277,.625),vec3(.105,.099,.302),near);
	// Cooler green sky in the rain carries into the water.
	sea += (sky_blue.rgb-vec3(.212,.306,.686))*vec3(.18,.72,.29)*(1.-.74*near);
	sea *= .73+.27*moonlit;
	vec3 river_mist = channel_fog.rgb + (sky_blue.rgb - vec3(.212,.306,.686)) * .58;
	sea = mix(sea, river_mist, channel_fog.a*(1.-near));
	float channel = shore-420.;
	float swell = .23*sin(channel*.017-8.1*band+t*.87) +
			.12*sin(channel*.024+15.3*band-.51*t);
	vec2 a = crest(vec2(channel/167. + .029*t, 14.*band-.187*t+swell), t,14.*dz);
	vec2 b = crest(vec2((channel+68.)/287. - .012*t, 8.*band+.19+.112*t-.64*swell), t+2.,8.*dz);
	// Ribbons of light from the archway dissolve in its own shadow.
	float curve = sin(z*.232+t)*13.+sin(z*.073-1.4*t)*12.;
	float arch = abs(fract((shore-558.+curve*.24+3.*a.x)/40.+.5)-.5);
	// The far bank's oil lamps reach into the westerly channel.
	float bank = min(min(abs(shore+211.+curve*.15),abs(shore+133.+curve*.11)),abs(shore+37.+curve*.19));
	sea += vec3(.55,.237,.059)*(.18+a.x)*(1.-smoothstep(0.,12.,bank))*(1.-smoothstep(1.,48.,z));
	float colonnade = smoothstep(490.,573.,shore)*(1.-smoothstep(4.,74.,z));
	sea += vec3(.044,.051,.071)*colonnade*(.59-smoothstep(.195,.41,arch));
	sea += vec3(.136,.160,.25)*(.20+.96*moonlit)*((a.y-.53)*a.x + (b.y-.46)*b.x);
	float amber = .63*exp(-abs(shore-638.-curve*.3)*.027)*colonnade;
	if (deck_light) {
		amber += .56*exp(-abs(p.x-347.-mooring.x+curve*.39)*.055);
		amber += .58*exp(-abs(p.x-234.-mooring.x-curve*.4)*.042);
	}
	sea += vec3(.68,.229,.08)*amber*(.184+.73*a.x+.42*b.x)*(1.-near*.76);
	// A narrow trail of broken highlights crossing the open water,
	// with a few sharp brush marks at the crest of each long ripple.
	float x = p.x - moon.x + 49. + z*.61;
	float path = exp(-.016*abs(x-curve));
	sea += vec3(.092,.204,.371)*path*moonlit;
	vec2 lip = crest(vec2(channel/109.-.057*t,24.*band-.219*t+.41*swell), t+4.,24.*dz);
	float gleam = smoothstep(.33,.94,path+.11*lip.y);
	float flash = max(lip.x*gleam,b.x*smoothstep(.34,.92,path+.17*b.y));
	sea = mix(sea,vec3(.581,.715,.952),flash*moonlit);
	sea += vec3(.13,.228,.29)*a.x*path*moonlit;
	// Darken the water under the keel and break the edge with a blue rim.
	vec2 keel = p-vec2(345.,534.)-mooring;
	float shadow = (1.-smoothstep(104.,178.,abs(keel.x+curve*.66)))*(1.-smoothstep(1.,34.,keel.y));
	sea *= 1.-shadow*clamp(.78-.225*b.x-.15*lip.x,0.,1.);
	float wake = 1.-smoothstep(0.,11.,abs(keel.y-4.+1.4*swell));
	float bow = smoothstep(0.,.75, 1.-abs(abs(keel.x-7.)-133.)*.024);
	sea += vec3(.172,.302,.48)*wake*(.22+.78*bow)*(a.x+.55*b.x);

	// Translate and break up a compressed reflection of the hull.
	// The long disturbance follows the same mooring offset as the boat.
	float depth = max(0.,keel.y);
	float chop = 11.*a.x - 18.*b.x + 12.*lip.x + curve*.76;
	float hull = (1.-smoothstep(119.,166.,abs(keel.x+chop))) *
			(1.-smoothstep(10.,53.,depth + chop*.18));
	float reflected = smoothstep(-2.,4.,keel.y);
	sea = mix(sea,vec3(.037,.058,.192),.65*hull*reflected*(1.-lip.x*.74));
	// The blue edge of the bow and the golden rail catch opposite slopes.
	float slice = smoothstep(.22,.72,lip.x + a.x*.37 + b.x*.22);
	float rail = 1.-smoothstep(2.,10.,abs(depth-22.-chop*.27));
	vec3 trim = deck_light ? vec3(.68,.286,.072) : vec3(.32,.37,.79);
	sea += trim * hull*reflected*rail*slice;
	if(deck_light) {
		float glimmer = .93+.08*sin(seconds*4.);
		float hot = max(0.,1.-abs(keel.x-2.+chop)*.030);
		hot += .88*max(0.,1.-abs(keel.x+111.+chop)*.026);
		hot *= (1.-smoothstep(29.,124.,depth)) * reflected;
		sea += vec3(.87,.385,.086)*glimmer*hot*(.12+.84*slice+.25*a.x);
	}
	// The foreground pier flame is attached to the crane, never to the
	// far bank. Its glints widen only in the exposed near channel.
	if (pier.y > 0.) {
		float offset = abs(p.x - pier.x + .61*chop);
		float pool = exp(-offset*.031);
		float sliver = 1.-smoothstep(2.,14.,offset);
		float energy = pier.y*smoothstep(6.,99.,z)*(.28+.72*slice);
		sea += energy*(vec3(.68,.226,.05)*pool+vec3(.79,.52,.24)*sliver*lip.x);
	}
	// A shorter trail leads towards the yellow arcade lights.
	float torch = max(0.,1.-abs(shore-639.+chop*.36)*.053);
	sea += vec3(.79,.34,.061)*torch*colonnade*(.073+slice+.2*b.x);
	float drops = rain_ring(vec2(p.x,z),pixel);
	vec3 silver = mix(vec3(.51,.68,.99),vec3(.92,.58,.35),min(1.,amber));
	sea += silver * drops * (.29 + .19*squall);
	return sea;
}

void fragment() {
	float pixel = fwidth(plate.x);
	if(plate.y < horizon) COLOR = vec4(air(plate,max(.16,.655*pixel)),1.);
	else {
		vec3 base = mix(vec3(.162,.198,.421),vec3(.074,.077,.22),smoothstep(horizon,horizon+180.,plate.y));
		vec2 edge = smoothstep(channel_corner-vec2(55.),channel_corner,plate);
		float cover = max(edge.x,edge.y);
		if(cover<1.) base = mix(water(plate,pixel),base,cover);
		COLOR = vec4(base,1.);
	}
}
