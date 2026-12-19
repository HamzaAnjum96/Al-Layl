shader_type canvas_item;
render_mode unshaded;
uniform float clock;
uniform float flash;
uniform sampler2D bridge_light : filter_linear, repeat_disable;
uniform int dark_lamps;
uniform vec4 tug; // waterline centre, roll and lamp damage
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

// Perspective shortens both spacing and speed towards the east bank.
// A cell number persists with the car, its headlights and the reflection.
// Keep the same arithmetic as _traffic_hit in skyline.gd.
uniform float dark_cars[5];
struct Car {
	float x;
	float id;
	float size;
};

Car lane(float x, float sign_x) {
	float street=x*(1.+.00155*max(x,0.));
	float velocity=sign_x>0. ? 49. : -38.;
	float distance_along=street-velocity*clock;
	float cell=floor(distance_along/91.);
	float offset=mod(cell*31.,27.);
	float id=2.*cell+step(0.,sign_x);
	float size=mod(cell,6.)==4. ? 0. : 1.08+.081*mod(cell,4.);
	return Car(sign_x*(distance_along-91.*cell-33.-offset),id,size);
}

float power_of(Car car){
	for (int i=0; i<5; i++) {
		if (dark_cars[i] == car.id) return 0.;
	}
	return 1.;
}

// Draw only on the narrow road strip behind the steel. Premultiplied
// parts let one car occult the other when the two lanes cross.
vec4 motor(float dir, float pixel){
	Car car=lane(xy.x,dir);
	if(car.size==0. || abs(car.x)>32.) return vec4(0.);
	float factor=1.+.0031*max(0.,xy.x);
	float height=(591.+xy.x*.068-xy.y)*factor;
	vec2 p=vec2(car.x,height-(dir<0. ? 2.9 : .4))/car.size;
	float x=p.x;
	float y=p.y;
	float aa=max(.13,pixel*factor/car.size*.42);
	// Tapered saloon, upright windows, bonnet, fenders, wheel arches.
	float hood=max(abs(x)-8.15,abs(y-2.63)-1.58+.1*abs(x));
	float top=max(abs(x+1.)+.48*(y-4.)-5., abs(y-4.52)-1.9);
	float body=min(hood,top);
	float wheel=length(vec2(abs(x)-5.17,y-1.48))-1.61;
	float hull=min(body,wheel);
	float edge=1.-smoothstep(.0,aa,abs(body));
	float window=1.-smoothstep(-aa,aa,max(top+.61,3.93-y));
	float pillar=smoothstep(.12,.46,abs(x+1.));
	vec3 paint=mix(vec3(.089,.119,.277),vec3(.36,.207,.236),step(4.,mod(car.id,7.)));
	paint+=vec3(.26,.255,.33)*(edge+.54*smoothstep(3.55,5.4,y));
	paint=mix(paint,vec3(.065,.086,.221),1.-smoothstep(-aa,aa,wheel));
	// Fenders catch the mercury-blue bridge lamps, hubcaps the road.
	float hub=1.-smoothstep(.0,.5,abs(wheel+.86));
	float fender=1.-smoothstep(.0,.49,abs(wheel-.18));
	paint+=vec3(.35,.327,.431)*(hub+.71*fender*smoothstep(1.,3.,y));
	float chrome=(1.-smoothstep(.0,.21,abs(y-3.45)))*smoothstep(-8.,-.68,x);
	paint+=vec3(.384,.353,.477)*chrome;
	float key=power_of(car);
	vec3 glass=mix(vec3(.078,.086,.195),vec3(.417,.469,.78),smoothstep(-.91,4.,x));
	glass+=vec3(.37,.34,.48)*(1.-smoothstep(.0,.61,abs(x+.59*y+.74)));
	paint=mix(paint,glass,window*pillar);
	float opacity=1.-smoothstep(-aa,aa,hull);
	vec2 dl=p-vec2(7.56,2.81);
	vec2 dt=p-vec2(-7.63,2.68);
	float head=curve(dot(dl,dl)*.28)+.57*curve(dot(dl,dl)*.049);
	float tail=curve(dot(dt,dt)*.29)+.53*curve(dot(dt,dt)*.077);
	float mist=1.-smoothstep(.1,1.,abs(dl.y)/max(.6,dl.x*.22));
	mist*=step(.0,dl.x)*(1.-smoothstep(1.,19.,dl.x));
	float bounce=curve(y*.74)*curve((x-12.)*.19);
	vec3 light=vec3(1.,.893,.661)*(1.18*head+.41*mist+.49*bounce);
	light+=vec3(1.27,.146,.087)*tail;
	return vec4(paint*opacity + key*light, max(opacity,key*(.44*head+.36*tail+.16*mist+.11*bounce)));
}

vec3 wake(float x, float dir) {
	Car car=lane(x, dir);
	if(car.size==0. || abs(car.x)>27.) return vec3(0.);
	float dx=car.x/car.size;
	vec3 trace=vec3(.86,.885,1.)*curve((dx-7.56)*.18);
	trace+=vec3(.94,.16,.103)*curve((dx+7.63)*.19);
	return trace * power_of(car);
}

// The keel cuts the shore reflections. A short gold smear follows the
// wheelhouse in the disturbed water. The two Kelvin arms separate slowly
// toward the stern because the river is seen from just above the surface.
vec3 prop_wash(vec3 sky, float chop, float crest, float water_x) {
	vec2 p=xy-tug.xy;
	if (p.x>136. || p.x< -189. || p.y < -23. || p.y>66.) return sky;
	float d=p.y-tug.z*clamp(p.x,-39.,40.);
	float x=water_x-tug.x+(chop-.5)*min(29.,max(.0,d)*.84);
	float ripple=.33+.67*crest;
	float hull=1.-smoothstep(31.,43.,abs(x));
	float gap=smoothstep(-.7,.56,d)*(1.-smoothstep(1.,31.,d));
	sky=mix(sky,vec3(.054,.078,.213),hull*gap*(.76+.21*chop));
	vec3 cabin=vec3(.84,.333,.08)*curve((x-17.)*.143);
	int dark=int(tug.w);
	if ((dark & 1)==0) {
		cabin+=vec3(1.,.682,.344)*curve((x-26.)*.36);
		sky+=vec3(.26,.156,.079)*ripple*curve((x-94.)*.037)*curve(d*.13);
	}
	if ((dark & 2)==0) cabin+=vec3(1.,.467,.186)*curve((x+40.)*.32);
	if ((dark & 4)==0) cabin+=vec3(1.,.103,.06)*curve((x-10.)*.37);
	sky+=cabin*ripple*smoothstep(1.,9.,d)*(1.-smoothstep(12.,51.,d));
	float back=47.-p.x;
	float trailing=max(0.,back-86.);
	float fade=(1.-smoothstep(76.,223.,back))*smoothstep(-6.,7.,back);
	float river=d+(chop-.5)*(2.1+.06*trailing);
	float bow=abs(river)-.048*back;
	float foam=(1.-smoothstep(.19,2.51+trailing*.012,abs(bow)));
	float churn=(1.-smoothstep(.0,2.+trailing*.061,abs(river)))*smoothstep(76.,88.,back);
	float pattern=sin(back*.64+-clock*6.5+river*.73);
	float froth=.22+.64*chop+.26*crest+.12*pattern;
	float light=fade*(foam*.95+churn*.87)*froth;
	float bow_wave=curve((p.x-43.)*.22)*curve((river+.27*(p.x-43.))*.65);
	sky+=vec3(.537,.756,.996)*(light+1.49*bow_wave*froth);
	return sky;
}

// Each rain cell holds one expanding ellipse. Its far edge goes dark
// against a warm reflection, the near rim catches cold light. Flatten
// the ellipse as it approaches the far bank.
vec2 rain(vec2 p, float phase, float depth, float aa) {
	vec2 grid=vec2(p.x*.052,phase*.38);
	vec2 cell=floor(grid);
	float seed=rnd(cell);
	float u=fract(seed+clock*(1.49+.79*seed));
	vec2 centre=.34+.32*fract(vec2(seed*13.93,seed*21.37));
	vec2 q=fract(grid)-centre;
	float r=length(q*vec2(1.,1.27));
	float edge=r-.30*sqrt(u);
	float w=.026+.024*depth+aa*.027;
	float intensity=(1.-smoothstep(.18,1.,u))*smoothstep(.44,.68,seed)*smoothstep(.0,.04,u);
	intensity*=smoothstep(.02,.23,depth);
	return vec2(
		(1.-smoothstep(.0,w,abs(edge)))*intensity*(.55+q.y),
		(1.-smoothstep(.0,w,abs(edge+w)))*intensity
	);
}

vec4 river(float pixel) {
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
	vec2 rings=rain(xy,phase,depth,pixel);
	water_x+=2.8*(rings.x-rings.y);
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
	// A path of broken moonlight, crossed by the two streams of traffic.
	float silver=curve((water_x-322.-11.*drift)/(13.+32.*depth));
	float glitter=crest*(.21+.79*bright)+.32*thread;
	sky+=vec3(.28,.468,.79)*silver*(.12+glitter)*(.65+.52*chop);

	// The foot of the tower and the underside of the road split the
	// shimmering reflections. Lights high on a stay reach farther out
	// than the roadway. Short apricot marks cling to the ferry sheds.
	vec3 bulbs=texture(bridge_light,vec2((water_x+352.)/1024.,.5)).rgb;
	float h=distance_down+3.6*cross_wave+7.2*(chop-.5);
	float road=curve((h-33.+.055*(xy.x-210.))*.051);
	float span=curve((h-65.)*.032);
	float apron=curve(h*.092);
	float glass=road*bulbs.r+.77*span*bulbs.g+.73*apron*bulbs.b;
	float split=smoothstep(.57,.83,s+.23*t);
	sky*=1.-road*.23*(.57+chop);
	sky+=vec3(1.,.538,.24)*glass*(.07+.76*glitter+.81*split*crest)*(1.-.81*occlusion);
	vec3 traces=wake(water_x,1.)+wake(water_x,-1.)*.73;
	sky+=traces*(.052+.5*glitter)*(1.-.65*occlusion)*(1.-smoothstep(.04,.69,depth));
	sky=prop_wash(sky,chop,crest,water_x);
	sky*=1.-.39*rings.y;
	sky+=vec3(.32,.57,.89)*rings.x*(.38+.62*chop);
	sky+=vec3(.19,.25,.41)*flash*(.62+.32*crest);
	return vec4(sky,1.);
}

void fragment(){
	float pixel=fwidth(xy.x);
	if(xy.y<648.) {
		vec4 near_car=motor(1.,pixel);
		vec4 far_car=motor(-1.,pixel);
		vec4 result=near_car+far_car*(1.-near_car.a);
		// Convert the two composited layers back to straight alpha.
		COLOR=vec4(result.rgb/max(.001,result.a),result.a);
	} else {
		COLOR=river(pixel);
	}
}
