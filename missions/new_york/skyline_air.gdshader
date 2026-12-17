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

vec4 sky(){
	// Dark cobalt at the zenith, cornflower above the roofs. The glow
	// rises from the streets behind the skyline and fades into the cloud.
	float h=xy.y;
	vec3 air=mix(vec3(.031,.043,.203),vec3(.081,.165,.485),smoothstep(80.,298.,h));
	air=mix(air,vec3(.224,.377,.807),smoothstep(294.,493.,h));
	air=mix(air,vec3(.738,.567,.79),smoothstep(426.,608.,h));
	float bloom=length((xy-vec2(377.,474.))*vec2(.7,1.));
	air+=vec3(.19,.048,.029)*(1.-smoothstep(3.,175.,bloom));
	air+=vec3(.123,.047,.031)*(1.-smoothstep(0.,58.,bloom));

	// Wind-stretched cloud planes. Each ragged edge has a brighter
	// lower lip, fine fibres and a long, soft wake toward the bridge.
	float slope=xy.y+xy.x*.286;
	vec2 brush=vec2(xy.x*.013,slope*.051);
	float roll=value_noise(brush*.27);
	float curl=value_noise(brush + roll*.65);
	float tuft=value_noise(brush*2.36);
	float fibre=value_noise(brush*vec2(2.3,6.1));
	float noise=.59*roll+.26*curl+.1*tuft+.05*fibre;
	float sdf=slope+noise*58.+tuft*3.;
	float moon=1.-smoothstep(10.,200.,distance(xy,vec2(305.,311.)));
	float sheet=min(abs(sdf-365.),abs(sdf-521.));
	float w=4.+15.*curl+8.*tuft;
	float cloud=(1.-smoothstep(w*.21,w+.4,sheet))*(.44+.48*roll+.18*fibre);
	float silver=(1.-smoothstep(.0,.32,abs(sheet/w-.42)))*smoothstep(.31,.75,curl);
	float plume=smoothstep(.36,.79,noise)*smoothstep(176.,374.,h);
	air+=(noise-.58)*vec3(.064,.112,.23);
	air+=vec3(.139,.186,.34)*(.53*cloud+.26*silver+.3*plume)*(.65+.55*moon);
	air+=vec3(.032,.06,.17)*moon;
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
