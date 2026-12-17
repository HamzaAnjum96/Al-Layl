shader_type canvas_item;
render_mode unshaded;
uniform float clock;
uniform float flash;
uniform int dark_lamps;
varying vec2 xy;

void vertex() {
	xy=VERTEX;
}

float rnd(vec2 v){
	vec3 z=fract(v.xyx*vec3(.491,.1031,.3027));
	z+=dot(z,z.yzx+13.61);
	return fract((z.x+z.y)*z.z);
}

void fragment() {
	float depth=clamp((xy.y-648.)/105.,0.,1.);
	float angle=xy.y-648.-.001*xy.x;
	float lines=angle*(.99-.34*depth);
	float line=floor(lines);
	float y=fract(lines);
	float seed=rnd(vec2(line,1.));
	float chop=sin(xy.x*.042+seed*71.+clock*.82+angle*.36);
	float curl=sin(xy.x*.13+line*.69+clock*-1.28);
	float offset=(chop*.7+curl*.28+sin(angle*.72+clock*1.17)*.84);
	float undulate=sin(xy.x*.054+xy.y*.78+clock*1.34+chop)+.23*curl;
	float water_x=xy.x+offset*(3.36+11.*depth);
	float shimmer=.58+.4*undulate;
	float wave=1.-smoothstep(.07,.53,abs(fract(y+.092*curl)-.54));
	float color_mix=.55+.39*sin(xy.x*.023+angle*.023+offset*.23);
	vec3 silver=mix(vec3(.175,.214,.489),vec3(.14,.36,.765),color_mix);
	vec3 body=mix(silver,vec3(.06,.122,.34),depth);
	// Violet wash behind the towers and moving pools of blue beneath the span.
	body+=vec3(.255,.12,.126)*(1.-smoothstep(42.,152.,abs(water_x-331.)))*(1.-depth*.81);
	body+=vec3(.058,.094,.198)*wave*shimmer*(.36+seed);
	body*=.72+.26*shimmer;
	float pier=1.-smoothstep(12.,25.,abs(water_x-164.));
	float rail=1.-smoothstep(6.,12.,abs(water_x-357.));
	body*=1.-.49*(pier+rail);
	// Each amber quay lamp breaks into loosely aligned golden flecks.
	float n=floor((water_x+1.)/36.);
	float cell_x=mod(water_x+1.,36.)-18.;
	float stripe=abs(cell_x);
	float family=rnd(vec2(n,73.));
	float thin=1.-smoothstep(.6,2.2+2.4*depth,stripe);
	float veil=1.-smoothstep(0.,14.+5.*depth,stripe);
	float high=1.-smoothstep(.1,.4,abs(y-.5));
	float hit=.55+.55*cos(3.*seed+2.41*line+clock*.81+family*23.);
	vec3 lamp=mix(vec3(1.32,.59,.34),vec3(.55,.83,1.),step(.82,family));
	float intensity=(thin*.96*wave+veil*veil*.24)*(.058+hit*hit)*(.79+family*.26);
	if ((dark_lamps & (1 << int(clamp(n,0.,14.))))==0) {
		body+=lamp*intensity*(1.-smoothstep(.14,1.18,depth));
	}
	vec2 broken=vec2(xy.x/(18.+21.*depth),lines);
	float glint=step(.85,rnd(floor(broken)));
	float end=smoothstep(.09,.43,abs(fract(broken.x)-.5));
	body+=vec3(.159,.212,.34)*glint*(1.-end)*high*(.4+.8*shimmer);
	body+=vec3(.22,.28,.45)*flash*(.56+wave*.3);
	COLOR=vec4(body,1.);
}
