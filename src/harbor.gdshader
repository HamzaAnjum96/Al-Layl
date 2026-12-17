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
uniform bool deck_light = true;
uniform float horizon = 503.;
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
	float phase = max(r-1.,.943-length(d-vec2(.409,-.352)));
	float halo = max(0.,phase);
	ambient += vec3(.162,.156,.15)*exp(-halo*2.56);
	ambient += vec3(.24,.126,.058)*exp(-halo*9.8);
	vec3 ivory = mix(vec3(1.,.99,.927),vec3(1.,.801,.483),smoothstep(.39,1.,d.y));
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

vec3 water(vec2 p, float pixel) {
	float z = max(0.,p.y-horizon);
	float t = seconds*.69;
	float x = p.x - moon.x;
	float shore = p.x - arcade_shift;
	float band = log2(1.+.0075*z);
	float dz = pixel*.01082 / (1.+.0075*z);
	// Anchor the ripples on the channel. Parallax should move the path
	// of the moon, not tow the water along with the light. Break up the
	// horizontal rows with a low crossing swell underneath all three.
	float channel = shore-420.;
	float swell = .23*sin(channel*.017-8.1*band+t*.87) +
			.12*sin(channel*.024+15.3*band-.51*t);
	vec2 a = crest(vec2(channel/127. + .029*t, 19.*band-.187*t+swell), t,19.*dz);
	vec2 b = crest(vec2((channel+68.)/221. - .012*t, 12.*band+.19+.112*t-.64*swell), t+2.,12.*dz);
	vec2 c = crest(vec2(channel/87. - .058*t, 26.*band-.173*t+.52*swell), t+4.,26.*dz);
	float curve = sin(z*.243+t)*20.+sin(z*.085-1.4*t)*14.;
	float path = x - curve - z*.16;
	float glint = exp(-.0076*abs(path));
	float near = smoothstep(0.,180.,z);
	vec3 sea = mix(vec3(.174,.202,.468),vec3(.077,.077,.246),near);
	sea += vec3(.075,.258,.426)*glint;
	// Broken reflections of the eight bays under the causeway. Keep
	// their warm and cold faces on the same plane as the silhouettes.
	float colonnade = smoothstep(520.,604.,shore)*(1.-smoothstep(27.,122.,z));
	float arch = abs(fract((shore-558.+curve*.3+4.*a.x)/40.+.5)-.5);
	sea += vec3(.041,.053,.103)*colonnade*(.61-smoothstep(.195,.41,arch));
	sea += vec3(.18,.221,.318)*((a.y-.53)*a.x + (b.y-.46)*b.x);
	sea += vec3(.085,.114,.2)*c.x*(c.y-.36);
	float flash = max(a.x*smoothstep(.6,.975,glint+.25*a.y),b.x*smoothstep(.7,1.,glint+.218*b.y));
	vec3 ray = mix(vec3(.258,.529,1.),vec3(1.,.941,.789),glint);
	sea = mix(sea,ray,flash);
	sea += vec3(.156,.251,.35)*glint*c.x;
	// Reflections of the pier lanterns and the little stern lamp.
	float amber = exp(-abs(shore-638.-curve*.3)*.032)+.77*exp(-abs(shore-758.-curve*.7)*.04);
	amber += .7*exp(-abs(shore-128.+curve*.6)*.024);
	if (deck_light) {
		amber += exp(-abs(p.x-347.-mooring.x+curve*.39)*.04);
		amber += .62*exp(-abs(p.x-234.-mooring.x-curve*.4)*.042);
	}
	sea += vec3(1.,.443,.087)*amber*(.168+1.17*a.x+.37*b.x+.44*c.x)*(1.-near*.74);
	// A reflection breaks beneath the keel. The pale rim of the bow and
	// the hull's blue trim scatter in the same moving ripples as the lamps.
	vec2 keel = p-vec2(345.,534.)-mooring;
	float shadow = (1.-smoothstep(109.,180.,abs(keel.x+curve*.66)))*(1.-smoothstep(2.,44.,keel.y));
	sea *= 1.-shadow*clamp(.882-.523*b.x-.381*c.x,0.,1.);
	float wake = 1.-smoothstep(0.,16.,abs(keel.y-4.+1.4*swell));
	float bow = smoothstep(0.,.75, 1.-abs(abs(keel.x-7.)-133.)*.024);
	sea += vec3(.21,.39,.61)*wake*(.22+.78*bow)*(a.x+.55*b.x+.87*c.x);
	return sea;
}

void fragment() {
	float pixel = fwidth(plate.x);
	if(plate.y < horizon) COLOR = vec4(air(plate,max(.16,.655*pixel)),1.);
	else {
		vec3 base = mix(vec3(.174,.202,.468),vec3(.077,.077,.246),smoothstep(horizon,horizon+180.,plate.y));
		vec2 edge = smoothstep(channel_corner-vec2(55.),channel_corner,plate);
		float cover = max(edge.x,edge.y);
		if(cover<1.) base = mix(water(plate,pixel),base,cover);
		COLOR = vec4(base,1.);
	}
}
