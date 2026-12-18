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

float swell(vec2 p){
	vec2 a=floor(p);
	vec2 t=fract(p);
	t=t*t*(3.-2.*t);
	return mix(mix(rnd(a),rnd(a+vec2(1.,0.)),t.x),mix(rnd(a+vec2(0.,1.)),rnd(a+vec2(1.)),t.x),t.y);
}

float curve(float x) {
	return 1./(1.+x*x);
}

void fragment() {
	float distance_down=max(0.,xy.y-648.);
	float depth=clamp(distance_down/107.,0.,1.);
	// Long gently undulating marks recede close to the bank. The slower
	// transverse waves interrupt the crests and split the lamp traces.
	float phase=log(1.+distance_down*.023)*29.;
	float drift=sin(xy.x*.033+clock*.69+phase*.48);
	float cross_wave=sin(phase*1.4-xy.x*.089+clock*1.22);
	float y=phase+.17*drift+.072*cross_wave;
	float s=swell(vec2(xy.x*.092+clock*.36,y+clock*.27));
	float t=swell(vec2(xy.x*.047-clock*.24,y*2.24-clock*.43));
	float tide=swell(vec2(xy.x*.028,y*.38+clock*.31));
	float chop=.58*s+.30*t+.12*tide;
	float crest=1.-smoothstep(.03,.33,abs(fract(y+clock*.16+t*.43)-.5));
	crest*=.27+.74*s;
	float water_x=xy.x+(1.5+2.8*depth)*(drift*.39+cross_wave*.46+4.1*(s-.5));
	float sparkle=smoothstep(.33,.79,t)*crest;
	// The piers cast three indigo shadows across the reflected skyline.
	float occlusion=(1.-smoothstep(18.,33.,abs(water_x-164.)))+
		(1.-smoothstep(4.,14.,abs(water_x-357.)))+
		(1.-smoothstep(3.,11.,abs(water_x-443.)));
	float shade=.35+.39*cos(.038*water_x+.2)+.34*chop;
	vec3 night=mix(vec3(.092,.112,.31),vec3(.123,.238,.601),shade);
	vec3 sky=mix(night,vec3(.22,.24,.529),tide*.6);
	sky+=vec3(.23,.114,.103)*curve((water_x-349.)/72.)*(1.-.78*depth);
	sky+=vec3(.094,.124,.249)*max(.0,chop-.42);
	sky+=vec3(.066,.119,.233)*sparkle;
	sky*=.75+.47*(chop-.42)-.28*depth;
	sky+=vec3(.11,.144,.269)*smoothstep(.17,0.93,tide)*crest*.4;
	sky*=1.-.56*occlusion;

	// The bank is lined with individually switched lamps, indexed in the
	// same order as their retained geometry. Knock one out and its
	// entire light path disappears from the surface.
	float n=floor((water_x+1.)/36.);
	float dx=water_x-(17.+36.*n);
	float family=sin(n*1.63);
	float streak=curve(dx/(1.07+depth*1.34));
	float broken=curve(dx/(2.62+depth*5.5));
	float bright=smoothstep(.51,.88,s+.21*cross_wave);
	float pools=curve((xy.x-(17.+36.*n))/7.7);
	float broad=curve((xy.x-(17.+36.*n))/14.);
	vec3 lamp=mix(vec3(1.,.498,.336),vec3(1.,.734,.571),family*.51+.49);
	float power=streak*(.11+.22*chop)+broken*crest*(.12+1.18*bright);
	power+=smoothstep(.63,.85,chop)*streak*1.29;
	power+=pools*.11+broad*.19*exp(-distance_down*.071);
	power*=1.-smoothstep(.09,1.27,depth);
	power*=1.-.97*occlusion*(n==4. ? smoothstep(.03,.12,depth):1.);
	power*=.89+.28*family;
	// The original fifteen addresses come first, then ten west of the post.
	int slot=int(n>=0. ? n : 14.-n);
	if (n!=12. && (dark_lamps & (1 << slot))==0) {
		sky+=lamp*power;
	}

	// Scattered pinpoints from other illuminated offices and cold
	// moonlit crests are deliberately much fainter than the quay lamps.
	float glint=smoothstep(.69,.92,t)*smoothstep(.51,.82,tide);
	float thread=1.-smoothstep(.01,.14,abs(fract(y*2.43+s*.2+clock*.12)-.5));
	sky+=vec3(.36,.569,.877)*glint*thread;
	sky+=vec3(.041,.083,.188)*crest*smoothstep(.34,.87,t);
	sky+=vec3(.19,.25,.41)*flash*(.62+.32*crest);
	COLOR=vec4(sky,1.);
}
