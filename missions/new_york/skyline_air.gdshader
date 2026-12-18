shader_type canvas_item;
render_mode unshaded;
uniform bool stack=false;
uniform float wind=0.;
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
	float bloom=length((xy-vec2(369.,483.))*vec2(.65,1.));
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
	float moon=1.-smoothstep(7.,213.,distance(xy,vec2(311.,315.)));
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

	// The searchlights fan out from rooftops behind the stone silhouettes.
	float beams=shaft(vec2(103.,515.),angles.x)+shaft(vec2(327.,523.),angles.y);
	air+=vec3(.155,.188,.257)*beams*(.29+.54*noise+.34*sheet);
	air+=(random_cell(floor(xy*1.4))-.5)*.017;
	return vec4(air,1.);
}

// The plume rises almost vertically, then the breeze takes it towards
// the river. Two noise scales roll at different rates around that path.
vec4 steam(){
	float h=-xy.y/54.;
	float trail=34.*h*h+3.*h;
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

void fragment(){
	COLOR=stack ? steam() : sky();
}
