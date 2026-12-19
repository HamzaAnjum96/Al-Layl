shader_type canvas_item;
render_mode unshaded;
uniform sampler2D grit : repeat_enable, filter_linear;
uniform float seconds;
uniform vec2 train;
uniform vec4 stairs = vec4(1.);
uniform vec4 alley = vec4(1.);
uniform vec3 head = vec3(1.);
uniform vec4 fixtures = vec4(1.);
uniform vec3 signs = vec3(1.);
uniform vec4 lights = vec4(1.);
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

// Three scales of broken colour: sky haze, pools under fixtures, hot
// streaks from narrow sources. Keep every source individually switchable.
vec3 glass(float x, float depth, float fold) {
	vec3 amber = vec3(1.,.45,.115);
	vec3 rose = vec3(1.,.087,.091);
	vec3 ice = vec3(.12,.61,1.);
	vec3 wash = vec3(.032,.04,.102);
	if (x < 660.) {
		float haze = pool(x-350.,238.);
		wash += vec3(.065,.157,.38)*haze;
		wash += vec3(.22,.42,.58)*(.55 + .35*fold)*pool(x-367.,47.);
		vec4 pools = vec4(pool(x-445.,14.),pool(x-411.,12.),pool(x-390.,8.),pool(x-53.,21.));
		float paper = dot(pools*alley,vec4(.63,.55,.32,.82)) + .78*head.z*pool(x+196.,23.);
		wash += vec3(.97,.58,.21) * (.67*pool(x-362.,8.)+paper);
		wash += rose*(pool(x-508.,26.)+.46*pool(x-445.,9.)+.55*pool(x-290.,12.));
		wash += amber*(.37*pool(x-153.,87.)+.78*pool(x-153.,29.))*signs.x;
		// The windows of the passing train graze the crowns of the puddles.
		float offset = (x-train.x)*train.y;
		float d = offset + 452.*clamp(floor(.5-offset/452.),0.,2.);
		float panes = strip(mod(d+17.,46.)-23.,13.,5.);
		float glow = strip(d,210.,19.)*(.14+.28*panes);
		wash += vec3(1.,.67,.286)*glow + vec3(.73,.87,1.)*(head.x*pool(offset-184.,18.)+head.y*pool(offset-206.,18.))*.31;
	}
	if(x>435.) {
		wash += vec3(.11,.15,.35)*pool(x-617.,211.);
		vec4 lamp = vec4(pool(x-651.,19.),pool(x-660.,19.),pool(x-679.,16.),pool(x-813.,19.));
		wash += amber*dot(lamp*stairs,vec4(.19,.34,.92,.64));
		wash += vec3(1.,.68,.26)*pool(x-bar.x,21.)*step(1.,bar.y);
		wash += vec3(1.,.12,.048)*signs.y*(pool(x-876.,26.)+.33*pool(x-887.,54.));
	}
	if(x>785.) {
		// Top floor is high above this viewing angle. It contributes a
		// soft ambient veil. The low counter casts longer, sharper streaks.
		float counter = strip(x-1148.,177.,37.);
		float framing = strip(mod(x+18.,70.)-35.,6.,6.);
		float post = strip(mod(x+39.,117.)-58.,8.,7.);
		vec3 neon = ice*levels.z*.14 + rose*levels.y*.21 + amber*levels.x*.085;
		wash += neon * pool(x-1173.,390.)*(.4+depth);
		float high = pool(x-1438.,58.);
		wash += vec3(.068,.137,.26)*high;
		float spill = fixtures.z*pool(x-1410.,31.) + fixtures.w*pool(x-1475.,29.);
		wash += vec3(.12,.69,1.06)*spill*(.45+.68*strip(mod(x,18.)-9.,4.,4.));
		float cone = fixtures.x*pool(x-965.,22.) + fixtures.y*pool(x-1330.,22.);
		wash += vec3(1.23,.116,.052)*cone;
		wash += vec3(1.1,.21,.078)*pool(x-1544.,26.)*signs.z*.53;
		float bowls = .38*pool(x-1085.,92.) + .38*pool(x-1214.,82.);
		vec3 fire = vec3(1.18,.62,.132)*(.39+bowls);
		fire *= .76+.43*framing + .46*post + fold*.41;
		fire *= 1.-.46*strip(mod(x-947.,131.)-65.,20.,14.);
		float streak = pool(x-1009.,15.) + pool(x-1115.,18.) + pool(x-1266.,13.);
		wash += counter*fire*(.59+streak);
		wash += vec3(1.,.54,.064) * .42*streak;
		wash += vec3(.16,.22,.52)*pool(x-1770.,196.);
	}
	return wash;
}

// Worn road paint is geometry on the ground, not a distorted reflection.
float crossing(vec2 p, float coarse, float speck) {
	float dy = p.y-777.;
	float width = 128.+1.24*dy;
	float bands = strip(p.x-352.+.82*dy,width,1.25);
	float distance_y = 99.*log(1.+max(dy,0.)/99.);
	float stripe = strip(mod(distance_y,13.8)-5.,3.65,.59);
	float zebra = bands*stripe*smoothstep(0.,4.,dy);
	float stop = strip(p.x-539.-.33*dy,5.+dy*.057,1.2)*smoothstep(16.,21.,dy);
	float dash = strip(p.y-878.,3.6,1.3)*strip(mod(p.x+21.,431.)-215.,117.,1.6)*smoothstep(590.,600.,p.x);
	return max(max(stop,zebra),dash*.53)*smoothstep(.11,.53,speck+.23*coarse);
}

void fragment() {
	vec2 p = world;
	float y = p.y;
	float depth = clamp((y-740.)/170.,0.,1.);
	vec3 ponds = texture(grit,p*vec2(.000165,.00092)).rgb;
	vec3 aggregate = texture(grit,p*vec2(.0075,.019)).rgb;
	vec3 flake = texture(grit,p*vec2(.0014,.015)+vec2(.0016,-.006)*seconds).rgb;
	vec3 swell = texture(grit,p*vec2(.00045,.004)+vec2(.0,.004)*seconds).rgb;
	float wet = smoothstep(.29,.58,ponds.r*.51+.21*swell.b+.14*flake.g+.14*aggregate.r);
	float fold = flake.r-.5+.44*(swell.g-.5)+.17*(aggregate.r-.5);
	vec2 ring = wave(hit,p,fold,flake.g)+wave(wake,p,fold,flake.g);
	float x = p.x + fold*(13.+44.*depth) + ring.x*29.;
	float edge = y + .76*aggregate.r;
	float paving = smoothstep(115.,127.,abs(p.x-407.));
	float joint = strip(mod(p.x+17.,94.)-47.,1.1,.68);
	float curb = strip(edge-784.,4.,1.)*paving;
	float tile = strip(edge-771.,8.,1.)*paving;
	float grate = strip(mod(p.x,7.)-3.5,1.3,.78)*curb*strip(mod(p.x,341.)-265.,25.,1.);
	float paint = crossing(vec2(p.x,edge),ponds.b,aggregate.g);
	vec3 floor_ink = mix(vec3(.087,.079,.175),vec3(.026,.029,.091),.49*wet+depth*.45);
	floor_ink += tile*vec3(.074,.052,.079)+paint*vec3(.37,.39,.48);
	floor_ink += curb*(.041-.074*grate) - joint*.058*(curb+tile) - .06*paving*strip(y-788.,1.25,.69);
	floor_ink += (.051+.076*(1.-wet))*(aggregate.r-.5)+.033*(swell.r-.5);
	vec3 lamps = glass(x,depth,fold);
	float rake = .32+.68*smoothstep(.13,.8,abs(fold)*1.44+flake.g*.58);
	float gritline = smoothstep(.5,.71,flake.b+.22*fold-.11*ponds.g);
	float shimmer = (.27+.76*wet)*(.035+1.52*gritline*rake+.15*flake.g);
	shimmer += .5*paving*strip(edge-779.,.78,.58)+.36*strip(edge-790.,.74,.56);
	// Warm contact at the curb. Narrow vertical highlights survive where
	// the road is smoothest, interrupted by the storm drain and passing feet.
	float contact = .21*strip(edge-771.,4.,7.)+.19*strip(edge-778.,1.,.83);
	contact += .18*strip(edge-805.,.82,.78)*wet;
	vec3 reflected = lamps*(.058+.085*wet + shimmer*(.99-.28*depth)+contact*paving);
	float throb = strip(x-1141.,168.,32.)*.19 + .28*fixtures.x*pool(x-965.,42.) + .28*fixtures.y*pool(x-1330.,42.);
	reflected += vec3(1.,.51,.062)*throb*strip(y-771.,5.,18.);
	reflected += vec3(.041,.076,.18)*pool(x-341.,77.)*strip(y-722.,12.,13.);
	reflected *= (1.-.83*curb-.67*paint);
	// A very dark undertray interrupts the zebra. The first brake streaks
	// appear immediately behind the bumper and retain their own fracture.
	if (p.x < 530.) {
		float car = strip(x-143.,74.,15.) * smoothstep(772.,787.,y);
		float side = strip(x-260.,52.,11.)*smoothstep(755.,771.,y);
		float squash = max(car,side) * (1.-smoothstep(792.,866.,y));
		float wheel = pool(x-233.,17.) + pool(x-321.,14.)+pool(x-93.,16.);
		reflected *= 1.-.87*squash;
		floor_ink *= 1.-.68*squash;
		reflected += vec3(.22,.38,.75)*wheel*shimmer*squash*.58;
		float brake = lights.x*pool(x-86.,19.) + lights.y*pool(x-191.,20.);
		vec3 red = vec3(1.41,.039,.023)*brake;
		float sheet = .17 + .87*shimmer + .16*gritline;
		reflected += red*sheet*smoothstep(759.,781.,y)*(1.-smoothstep(857.,977.,y));
		reflected += vec3(1.,.68,.19)*pool(x-180.,20.)*lights.z*shimmer*smoothstep(844.,925.,y);
		reflected += vec3(1.,.68,.306)*pool(x-359.,32.)*lights.w*sheet*strip(y-778.,21.,16.);
	}
	reflected += (lamps*.56+vec3(.27,.37,.45))*ring.y;
	float foreground = smoothstep(902.,1210.,y);
	vec3 road = (floor_ink + reflected) * (1.-.74*foreground);
	// The side lane is painted by the viaduct. Feather the broken edge
	// across a handful of rows where its cobbles meet the deeper puddles.
	float alpha = smoothstep(719.,737.,y+fold*5.);
	COLOR = vec4(road,alpha);
}
