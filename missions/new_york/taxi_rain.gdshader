shader_type canvas_item;
render_mode unshaded;

// A shallow strip under the cab. Reuse both source paintings and the
// avenue's grain, so only the wet patches mirror the canopy and axles.
// No extra viewport or copy of the street is needed.
uniform sampler2D coach : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D tyre : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D grit : filter_linear, repeat_enable;
uniform vec3 lenses;
uniform vec4 weather; // clock, lightning, hotel marquee, river lantern
uniform vec2 crush;
uniform vec2 parked;
uniform float passing;
uniform vec2 marker;
uniform float sign_light;
varying vec2 xy;
void vertex() { xy=VERTEX; }

float soften(float x, float radius) {
	float t=x/radius;
	float a=max(0.,1.-t*t);
	return a*a;
}

void fragment() {
	float x=xy.x, y=xy.y;
	float w=min(abs(x-47.),abs(x-184.));
	// The far tyres meet the road behind the near ones. Keep a thin dark
	// contact at the rubber and let light through under the running board.
	float far_tyre=min(abs(x-80.),abs(x-217.));
	float chassis=soften(max(0.,abs(x-124.)-89.),51.)*soften(y+3.,9.);
	float feet=soften(y-.4,3.6)*soften(w,28.)+soften(y+3.,5.)*soften(far_tyre,24.);
	float shadow=min(.96,.87*chassis+.76*feet);
	float dist=max(0.,y);
	vec2 p = xy + parked;
	vec3 rip = texture(grit,p/vec2(1710.,146.)+vec2(.016,.009)*weather.x).rgb;
	vec3 sliver = texture(grit,p/vec2(805.,77.)+vec2(-.013,.012)*weather.x).rgb;
	vec3 mortar = texture(grit,p/vec2(980.,265.)).rgb;
	float depth = texture(grit,p/vec2(5200.,1380.)).g;
	float wet = smoothstep(.31,.54,depth*.58+mortar.r*.17+sliver.g*.25);
	float chip = smoothstep(.46,.58,rip.r*.54 + sliver.g*.46);
	float nick = smoothstep(.55,.64,sliver.r*.5+rip.b*.5);
	vec2 bend = (rip.gb-.5)*vec2(13.,3.5) + (sliver.gb-.5)*vec2(7.,1.8);
	bend *= .66+.45*(1.-wet);
	bend += (mortar.gb-.5)*vec2(29.,6.)*nick;
	bend *= smoothstep(0.,14.,dist);
	float j = x+bend.x+.064*dist;
	float h = dist+bend.y;
	float sheen = .25+.75*wet;
	float glimmer = .33+.70*chip+.63*nick;
	float opacity=0.;
	vec3 reflection=vec3(0.);
	if (x<275. && y>0.) {
		// Unfold the image at the tyre contacts. Tipping the chassis
		// when one tyre bursts leaves the opposite contact stationary.
		float incline = dot(crush,vec2(-1.,1.))*6.5/137.;
		float fall = crush.x*6.5 + incline*(j-47.);
		vec2 car = vec2(j-h*incline,-h*1.32-fall);
		vec2 uv = (car + vec2(10.,87.))/vec2(268.,88.);
		vec4 body = textureLod(coach,uv,2.95);
		vec2 wheel = car-vec2(j<112. ? 47. : 184.,-20.4);
		vec4 rubber = textureLod(tyre,(wheel+vec2(22.))/vec2(48.,44.),2.85);
		vec3 steel = mix(rubber.rgb, body.rgb, body.a);
		float mask = max(rubber.a,body.a);
		float roof = soften(max(0.,abs(j-114.)-12.),5.)*soften(car.y+87.,6.)*sign_light;
		float lamp = weather.z*smoothstep(0.,200.,j);
		float river = weather.w*(1.-smoothstep(20.,172.,j));
		reflection=steel*(vec3(.32,.4,.67)+vec3(.58,.36,.21)*(lamp+river+.5*passing));
		reflection+=vec3(.72,.36,.09)*roof;
		float glass = soften(car.y+68.,17.)*soften(j-109.,85.);
		reflection+=glass*(marker.x*vec3(.55,.46,.28)+marker.y*vec3(.51,.046,.021));
		reflection+=vec3(.32,.39,.61)*weather.y;
		reflection*=.72+.36*chip;
		float rake = .23+.44*wet+.28*chip-.29*nick;
		float edge = smoothstep(0.,3.,dist)*(1.-smoothstep(23.,74.,dist));
		opacity = clamp(rake,.06,.79)*max(mask,roof)*edge;
	}

	// Each headlamp has its own hot reflection, ragged tail and broad
	// pool of light further up the street. Losing one extinguishes all three.
	float left=soften(j-211.-dist*.15,10.+dist*.17)*lenses.x;
	float right=soften(j-236.-dist*.09,8.+dist*.15)*lenses.y;
	float fleck=soften(j-211.-dist*.15,3.8)*lenses.x+soften(j-236.-dist*.09,3.3)*lenses.y;
	float hot=soften(h-31.+5.*crush.y,11.);
	float streak=(left+right)*soften(y-26.,58.);
	float gleam=smoothstep(-1.,9.,y)*(.68*streak+.43*fleck+.65*hot*(left+right));
	gleam*=glimmer*(.34+.74*sheen)*(1.-smoothstep(50.,82.,y));
	float tail=soften(j-3.,11.+dist*.18)*soften(y-24.,32.)*glimmer*lenses.z;
	float f=x-245.;
	float a=soften(f-105.+crush.y*14.,141.)*soften(y-14.-f*.065-crush.y*2.,12.+max(f,0.)*.068);
	float b=soften(f-82.+crush.y*14.,115.)*soften(y-3.-f*.038-crush.y*2.,9.+max(f,0.)*.032);
	float pool=dot(vec2(a,b),lenses.xy)*(.25+.4*glimmer+.21*mortar.b);
	float bright=min(1.,pool*.77+gleam*.8);
	float alpha=clamp(opacity+shadow+bright+tail*.63,0.,1.);
	vec3 rgb=vec3(.021,.023,.066)*shadow+reflection*opacity*(1.-shadow);
	// Cool white light catches the puddle at each contact, broken by
	// the rubber exactly where the tyre visibly flattens against it.
	float pressure_lost = x<112. ? crush.x : crush.y;
	float heel = soften(w,26.)*(1.-soften(w,8.+11.*pressure_lost));
	rgb += vec3(.18,.27,.39)*heel*soften(y-.88,1.27)*shadow;
	if (x>228. && y<30.) {
		// The wet air in a pair of headlight beams. Taper each cone
		// separately so the distant one can survive the other going out.
		float advance=max(0.,f);
		float angle=.16+.048*(crush.y-crush.x);
		float drop=y+42.-angle*f-7.*crush.y;
		float beam = lenses.x*soften(drop-4.,11.+advance*.151)
			+lenses.y*soften(drop+2.,8.+advance*.124);
		float aer = beam*smoothstep(228.,255.,x)*(1.-smoothstep(12.,219.,f));
		// Short, backlit streaks of falling rain move through the beam.
		vec2 fall = vec2(x+.38*y,y-weather.x*254.);
		vec2 path = fall/vec2(17.,32.);
		vec2 jet = texture(grit,(floor(path)+.5)/64.).rg;
		vec2 dist_to_drop = fract(path)-mix(vec2(.1,.26),vec2(.9,.74),jet);
		float droplet = soften(dist_to_drop.x,.049)*soften(dist_to_drop.y,.21);
		float fog = aer*(.125+.055*rip.g+.28*droplet);
		rgb += vec3(1.,.69,.35)*fog;
		alpha += (1.-alpha)*fog;
	}
	rgb+=vec3(.98,.087,.036)*tail*.71;
	rgb+=vec3(.94,.36,.079)*bright+vec3(.21,.51,.3)*bright*bright;
	COLOR=vec4(rgb/max(alpha,.001),alpha);
}
