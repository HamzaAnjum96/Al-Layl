shader_type canvas_item;
render_mode unshaded, blend_add;
// One patch ahead of the lens and one narrow strip at the wheels.
// Both follow the same carriage as the hit test. Only the rain lives
// in street coordinates, so the light picks up drops as it passes.
uniform sampler2D grain : repeat_enable, filter_linear;
uniform vec4 lead; // position of the lens, on/off, mission time
uniform vec2 route; // car width, train length
uniform float reduced;
varying vec2 pos;
varying float wake;

void vertex() {
	pos = VERTEX;
	wake = UV.x;
	if (wake < .5 && lead.z < .5) VERTEX = vec2(0.);
}

float haze(vec2 p){
	vec2 n = texture(grain, p/64.).rg;
	return n.x*.62+n.y*.38;
}

vec3 cone(vec2 p){
	float reach = max(0., -p.x);
	float t = reach / 352.;
	float y = p.y - reach*.12;
	float wind = lead.w;
	vec2 world = p + lead.xy;
	vec2 air = (world-vec2(-21.,-9.)*wind) * vec2(.023,.042);
	float density = haze(air)*.68 + .32*haze(air*2.85+wind*.092);
	// Rain catches the core in short raked streaks. Break the outside
	// edge of the cone into two softer lobes from the lamp's visor.
	float spread = 5.2+reach*.224;
	float angle = y/spread + .31*(density-.5);
	float arc = abs(angle);
	float lens = (1.-smoothstep(.33,1.08,arc))*.43;
	lens += (1.-smoothstep(.05,.42,arc))*.39;
	lens += .14*(1.-smoothstep(.0,.18,abs(angle+.64)));
	float fringe = 1.-smoothstep(.45,1.56,arc);
	float dust = (.41+.98*density)*lens+.29*density*fringe;
	vec2 falling = vec2(world.x+world.y*.34,world.y-wind*471.);
	vec2 q = falling/vec2(11.,52.);
	vec2 id = floor(q);
	vec2 seed = texture(grain,(id+.5)/64.).rg;
	vec2 drop = fract(q)-(.19+.62*seed);
	float fleck = (1.-smoothstep(.006,.081,abs(drop.x))) * (1.-smoothstep(.034,.18,abs(drop.y)));
	float fade = (1.-smoothstep(.0,1.,t))*(1.-smoothstep(-1.,4.,p.x));
	float dash = fleck * smoothstep(.42,.82,seed.x) * (1.-reduced);
	return vec3(1.,.63,.255)*dust*fade*.53+vec3(1.,.92,.67)*dash*fringe*fade*.56;
}

vec3 spray(vec2 p){
	float age = p.x+lead.x;
	float x = mod(p.x,route.x);
	// Three bogies per carriage. Each throws a fine sheet of water
	// back over the rail. No per-particle nodes or readback needed.
	float axle = x<47.?330.-route.x:x<198.?47.:x<330.?198.:330.;
	float behind = x-axle;
	float k = clamp(behind/137.,0.,1.);
	float rise = -p.y;
	float foot = smoothstep(0.,24.,p.x)*(1.-smoothstep(route.y-5.,route.y+112.,p.x));
	vec2 ripple = vec2((age+lead.w*79.)*64./240.,.15*rise-.42*lead.w);
	float drift = haze(ripple*.25);
	float spit = haze(ripple);
	float cloud = smoothstep(-6.,2.,rise)*(1.-smoothstep(1.,10.+26.*k+drift*7.,rise));
	float splash = sin(k*3.14159)*(.26+.74*drift);
	float lace = 1.-smoothstep(.1,1.7,abs(rise-3.-k*(15.+9.*spit)+17.*k*k));
	float water = cloud*(.22+.62*splash)*(.33+spit);
	water += .44*lace*spit*splash*(1.-reduced);
	float hot = lead.z*(1.-smoothstep(1.,144.,p.x));
	vec3 glow = mix(vec3(.345,.527,.92),vec3(1.,.52,.19),hot);
	return glow * water * foot * .46;
}

void fragment(){
	if (wake < .5) COLOR = vec4(cone(pos),1.);
	else COLOR = vec4(spray(pos),1.);
}
