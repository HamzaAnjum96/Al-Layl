shader_type canvas_item;
render_mode unshaded;
uniform sampler2D grit : repeat_enable, filter_linear;
uniform float seconds;
uniform float train;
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

void fragment() {
	vec2 p = world;
	float y = p.y;
	float depth = clamp((y-648.)/270.,0.,1.);
	float reach = smoothstep(626.,675.,y);
	// Independent scales keep the boundary of the puddles anchored while
	// surface ripples refract the signs. A bullet pushes a short circular wave.
	vec2 ripple = (p-hit.xy)*vec2(.84,3.6);
	float age = seconds-hit.z;
	float ring = strip(length(ripple)-age*209.,3.,2.)*(1.-smoothstep(.03,.74,age));
	vec3 ponds = texture(grit,p*vec2(.000165,.00092)).rgb;
	vec3 aggregate = texture(grit,p*vec2(.0075,.019)).rgb;
	vec3 flake = texture(grit,p*vec2(.0014,.015)+vec2(.0016,-.006)*seconds).rgb;
	vec3 swell = texture(grit,p*vec2(.00045,.004)+vec2(.0,.004)*seconds).rgb;
	float wet = smoothstep(.32,.57,ponds.r*.58 + .22*swell.b+.12*flake.g+.08*aggregate.r);
	float fold = flake.r-.5+.44*(swell.g-.5)+.18*(aggregate.r-.5);
	float x = p.x + (fold*83.+ring*19.)*(.22+.78*depth);
	float edge = y + .76*aggregate.r;
	float paint = 0.;
	// Flush, narrow service drain, aggregate curb, joints and worn stop line.
	float joint = strip(mod(p.x+17.,94.)-47.,1.1,.68);
	float curb = strip(edge-679.,5.,1.);
	float tile = strip(edge-661.,12.,1.);
	float grate = strip(mod(p.x,9.)-4.5,2.,.8)*curb*strip(mod(p.x,310.)-215.,44.,1.);
	float marks = strip(edge-784.,2.6,1.) * strip(mod(p.x+55.,288.)-144.,96.,2.);
	float stop = strip(p.x-1360.-.29*(y-682.),8.+5.*depth,1.2)*smoothstep(692.,694.,y);
	float zebra = strip(mod(y-717.,37.)-18.,10.,1.2) * smoothstep(700.,704.,y)
		* strip(p.x-1551.-.45*(y-701.),128.+47.*depth,1.);
	paint = max(max(stop,zebra),marks*.6) * smoothstep(.14,.5,aggregate.g+.2*ponds.b);
	vec3 floor_ink = mix(vec3(.080,.078,.20),vec3(.018,.024,.079),.5*wet+depth*.45);
	floor_ink += tile*vec3(.052,.047,.06)+paint*vec3(.14,.159,.229);
	floor_ink += curb*(.055-.092*grate) - joint*.054*(curb+tile) - .065*strip(y-685.,1.8,.7);
	floor_ink += (.048+.065*(1.-wet))*(aggregate.r-.5)+.033*(swell.r-.5);
	// Horizontal strips of warm white in the lantern mirrors give way to
	// magenta and blue in the blind spots between machines.
	float x1 = x-322.;
	float x2 = x-805.;
	float x3 = x-1118.;
	float rake = .32+.68*smoothstep(.13,.8,abs(fold)*1.44+flake.g*.58);
	float gold = .34*pool(x1,147.)+.25*pool(x1+57.,44.)+.61*pool(x1-29.,30.);
	gold += .87*(pool(x-163.,20.)+pool(x-484.,18.));
	float red = pool(x2,199.)*(.34+.58*pool(x2+46.,32.)+.69*pool(x2-67.,29.));
	red += (.34+.46*rake)*pool(x2,211.)*strip(mod(x+12.,47.)-24.,10.,8.);
	float blue = .85*pool(x3,56.)+.36*pool(x3+45.,21.)+.34*pool(x3-33.,22.);
	float cab = smoothstep(1.9,2.7,train)*(1.-smoothstep(5.,5.72,train))+
		smoothstep(10.2,10.95,train)*(1.-smoothstep(13.4,14.,train));
	float coach = train < 8.3 ? (1945.-x)-1050.*(train-2.2) : (x-1195.)-1050.*(train-10.5);
	float glass = strip(mod(coach,143.)-71.,37.,15.);
	vec3 lamps = vec3(1.,.365,.085)*gold*(.44+.56*levels.x)
		+ vec3(1.,.068,.42)*red*levels.y + vec3(.05,.66,1.)*blue*levels.z
		+ vec3(.95,.13,.066)*pool(x-1413.,23.)*.62
		+ (vec3(.09,.13,.25)+vec3(.85,.57,.22)*cab*glass*.72)*pool(x-1580.,315.);
	float gritline = smoothstep(.53,.74,flake.b+.22*fold-.11*ponds.g);
	float shimmer = (.14+.96*wet)*(.08+1.38*gritline*rake+.20*flake.g);
	shimmer += .52*strip(edge-674.,.78,.58)+.28*strip(edge-687.,.84,.44);
	vec3 reflected = lamps*(.08+.13*reach + shimmer*(.91-.29*depth));
	reflected *= (1.-.74*curb-.31*paint);
	reflected += (lamps+.32)*ring;
	float foreground = smoothstep(902.,1210.,y);
	vec3 road = (floor_ink + reflected) * (1.-.74*foreground);
	COLOR = vec4(road,1.);
}
