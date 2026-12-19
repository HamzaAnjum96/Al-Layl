shader_type canvas_item;
render_mode unshaded;
uniform bool stack=false;
uniform bool funnel=false;
uniform bool veil=false;
uniform float wind=0.;
uniform float draft=.5;
varying vec2 xy;

void vertex(){
	xy = VERTEX;
}

float random_cell(vec2 q){
	vec3 z=fract(q.xyx*vec3(.8731,.6171,.8263));
	z+=dot(z,z.yzx+15.87);
	return fract((z.x+z.y)*z.z);
}

float value_noise(vec2 q) {
	vec2 g=floor(q);
	vec2 v=fract(q);
	v=v*v*(3.-2.*v);
	return mix(mix(random_cell(g),random_cell(g+vec2(1.,0.)),v.x),
		mix(random_cell(g+vec2(0.,1.)),random_cell(g+1.),v.x),v.y);
}

uniform vec2 angles = vec2(.5,-.5);

// Axial beams pick up the warm light trapped in the cloud above the city.
// Soft extinction at the zenith and a narrower core keep the edges airy.
float shaft(vec2 lamp, float slope) {
	float rise = max(0., lamp.y-xy.y);
	float span = 3. + .097*rise;
	float ray = abs(xy.x-lamp.x-slope*rise)/span;
	float energy = 1.-smoothstep(.17,1.16,ray);
	energy += .47*(1.-smoothstep(.0,1.98,ray));
	return energy * (1.-smoothstep(24.,329.,rise))*smoothstep(0.,24.,rise);
}

vec4 sky(){
	// The storm hangs low over a narrow band of sodium haze.
	float h=xy.y;
	vec3 air=mix(vec3(.022,.032,.155),vec3(.071,.133,.401),smoothstep(56.,325.,h));
	air=mix(air,vec3(.16,.263,.685),smoothstep(301.,469.,h));
	air=mix(air,vec3(.683,.474,.777),smoothstep(408.,558.,h));
	float bloom=length((xy-vec2(255.,475.))*vec2(.65,1.));
	air+=vec3(.26,.086,.089)*(1.-smoothstep(3.,194.,bloom));
	air+=vec3(.14,.08,.022)*(1.-smoothstep(0.,73.,bloom));

	// The coarse billows roll past a faster wind-sheared leading edge.
	// Each colour band follows the same warped surface as its moonlit lip.
	float slope=h+xy.x*.284;
	vec2 brush=vec2(xy.x*.012,slope*.048);
	vec2 gust=vec2(.081,.006)*wind;
	float roll=value_noise(brush*.27+gust*.21);
	float curl=value_noise(brush+roll*.85+gust);
	float tuft=value_noise(brush*2.36+gust*2.6);
	float fibre=value_noise(brush*vec2(2.3,6.1)+gust*2.85);
	float noise=.46*roll+.30*curl+.16*tuft+.08*fibre;
	float sdf=slope+noise*53.+tuft*3.;
	float moon=1.-smoothstep(7.,213.,distance(xy,vec2(311.,298.)));
	float lip=min(abs(sdf-377.),abs(sdf-524.));
	float w=4.+15.*curl+8.*tuft;
	float sheet=(1.-smoothstep(w*.2,w+.4,lip))*(.44+.48*roll+.18*fibre);
	float silver=(1.-smoothstep(.0,.29,abs(lip/w-.42)))*smoothstep(.31,.75,curl);
	float plume=smoothstep(.32,.85,noise)*smoothstep(176.,374.,h);
	float cloudbank=slope+22.*noise+12.*roll+8.*curl;
	float brink=max(397.-cloudbank,cloudbank-474.);
	float storm=smoothstep(-3.,.45,brink);
	float rim=1.-smoothstep(.0,3.8,abs(brink+1.4));
	float underside=1.-smoothstep(0.,16.,abs(brink+4.8));
	air+=(noise-.58)*vec3(.125,.188,.28);
	air+=vec3(.128,.221,.389)*(.45*sheet+.32*silver+.2*plume)*(.7+.55*moon);
	air*=1.-storm*(.38-.18*noise)*(1.-smoothstep(21.,70.,brink));
	air+=vec3(.265,.345,.554)*(rim*.47+underside*.42)*(.18+1.27*moon)*(.41+.9*noise);
	air+=vec3(.047,.088,.188)*moon;
	// Warm air trapped near the horizon, seen under a bow of dark cloud.
	float skyline = 1.-smoothstep(352.,516.,h);
	float bank = 1.-smoothstep(.0,96.,abs(xy.x-248.));
	air+=vec3(.284,.061,-.02)*bank*(1.-skyline)*(.63+.37*roll);

	// The searchlights fan out from rooftops behind the stone silhouettes.
	float beams=shaft(vec2(103.,515.),angles.x)+shaft(vec2(327.,523.),angles.y);
	air+=vec3(.181,.217,.285)*beams*(.34+.61*noise+.39*sheet);
	// Rubies in the rain where the city's amber glow meets the blue
	// ceiling. Keep a dark channel around the mast to separate its tip.
	float line=1.-smoothstep(3.,71.,abs(h-447.+17.*roll));
	float ash=1.-smoothstep(4.,94.,abs(xy.x-253.));
	air+=line*(.32+.68*curl)*vec3(.124,.011,-.049);
	air-=ash*(1.-smoothstep(18.,90.,abs(h-384.)))*vec3(.117,.081,.052);
	air+=(random_cell(floor(xy*1.4))-.5)*.017;
	return vec4(air,1.);
}

// The plume rises almost vertically, then the breeze takes it towards
// the river. Two noise scales roll at different rates around that path.
vec4 steam(){
	float h=-xy.y/54.;
	float trail=(17.+39.*draft)*h*h+3.*h;
	float axis=xy.x+trail;
	vec2 flow=vec2(axis*.137,-h*7.2+wind*1.12);
	float shape=value_noise(flow*.49);
	float curl=value_noise(flow*1.17+shape*2.31-wind*.22);
	float soot=value_noise(flow*2.3+curl);
	float w=1.52+h*(8.+17.*shape);
	float offset=(shape-.5)*h*14.+(curl-.5)*5.*h;
	float density=1.-smoothstep(.0,1.,abs((axis+offset)/w));
	density*=.18+.56*curl+.26*soot;
	density*=1.-smoothstep(.23,1.,h);
	density*=1.-smoothstep(8.,16.,xy.x);
	vec3 tint=mix(vec3(.68,.736,.962),vec3(.86,.812,.95),shape);
	return vec4(tint,density*.66);
}

// A warmer mist below the crown and a faster blue scud at mast height.
// Keep clear air between them so the receding rooftop silhouettes separate.
vec4 river_fog() {
	float axis=xy.y+.137*xy.x;
	vec2 q=vec2(xy.x*.012+.11*wind,axis*.054+.027*wind);
	float roll=value_noise(q*.41);
	float cloud=value_noise(q+1.75*roll);
	float fringe=value_noise(q*vec2(2.8,4.3)+wind*.19+cloud*.63);
	float bank=axis+roll*39.+cloud*18.+fringe*2.;
	float high=1.-smoothstep(4.,33.,abs(bank-476.));
	float low=1.-smoothstep(0.,56.,abs(bank-553.));
	float threads=1.-smoothstep(.0,6.4,abs(bank-461.));
	float airy=(.14+.58*cloud+.28*fringe);
	float cross_breeze=1.-smoothstep(0.,19.,abs(xy.y+xy.x*.06+14.*roll+9.*cloud-489.));
	float mist=.29*high*airy+.41*low*airy+.16*threads*cloud+.34*cross_breeze*airy;
	mist*=smoothstep(324.,376.,xy.y)*(1.-smoothstep(516.,569.,xy.y));
	vec3 tint=mix(vec3(.359,.528,.941),vec3(.864,.588,.831),low*.75);
	float glow=1.-smoothstep(0.,64.,distance(xy,vec2(249.,422.)));
	tint+=vec3(.52,.099,-.196)*glow;
	return vec4(tint,mist);
}

// The tug steams upriver against the wind. Successive billows leave
// the stack vertically, then peel to leeward in the slipstream.
vec4 exhaust() {
	float dx=max(.0,-xy.x);
	float travel=dx*.0087;
	float h=-xy.y;
	float axis=(2.92-1.3*draft)*sqrt(max(0.,dx)) + 1.5;
	float rise=h-axis+1.23*sin(dx*.29+wind*1.71)*travel;
	float width=4.+travel*26.;
	vec2 cell=vec2((dx-26.*wind)*.082,rise*.17-.67*travel);
	float curl=value_noise(cell*.46);
	float soot=value_noise(cell+curl*2.87);
	float eddy=value_noise(cell*2.24+wind*.27);
	float tint=.47*curl+.35*soot+.18*eddy;
	float smoke=1.-smoothstep(.24,1.,abs(rise/width+(tint-.5)*1.5));
	smoke*=(1.-smoothstep(1.25,4.8,xy.x))*(1.-smoothstep(.12,.91,travel));
	smoke*=smoothstep(.0,4.,h)*(1.-smoothstep(30.,46.,h));
	vec3 hue=mix(vec3(.086,.106,.231),vec3(.461,.552,.793),tint);
	hue+=vec3(.24,.153,.116)*max(0.,-rise/width);
	return vec4(hue,(.7+.22*soot)*smoke);
}

void fragment(){
	if (funnel) COLOR=exhaust();
	else if (stack) COLOR=steam();
	else if (veil) COLOR=river_fog();
	else COLOR=sky();
}
