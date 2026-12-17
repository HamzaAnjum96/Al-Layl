shader_type canvas_item;
render_mode unshaded;

// All surfaces meet at the same pitched curb. Slabs catch broad, still
// pools of light. Only standing water on the asphalt breaks the image.
uniform float lobby;
uniform float hotel;
uniform float lightning;
uniform vec4 lamps;
varying vec2 world;
void vertex(){
	world=VERTEX;
}

float hash(vec2 p){
	vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
float mottling(vec2 p){
	vec2 a=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(a),hash(a+vec2(1.,0.)),f.x),
		mix(hash(a+vec2(0.,1.)),hash(a+vec2(1.,1.)),f.x),f.y);
}
float pool(float x,float center,float width){
	float span=(x-center)/width;
	return max(0.,1.-span*span);
}
float strip(float delta,float width){
	return 1.-smoothstep(width*.48,width,abs(delta));
}
float lamp(float x,float width){
	vec4 a=max(vec4(0.),1.-abs(vec4(x)-vec4(555.,806.,1118.,1385.))/width);
	return dot(lamps,a*a);
}
float windows(float x,float width){
	return hotel*(pool(x,622.,width)+pool(x,1217.,width)+pool(x,1320.,width));
}
vec3 amber(float a){
	// Burnt sienna at the edges of a patch, pale amber at its core.
	return vec3(.82,.265,.102)*min(1.,a)+vec3(.26,.385,.146)*max(0.,a-.50)
		+vec3(.06,.24,.25)*max(0.,a-1.14);
}
void fragment(){
	vec2 p=world;
	float x=p.x;
	float y=p.y-.004*x;
	float grain=hash(floor(p*1.7))-.5;
	float texture_scale=mottling(p*vec2(.25,.69))-.5;
	float rough=mottling(p*vec2(.031,.14));
	float threshold=746.+.0045*x;
	float west=1.-smoothstep(210.,620.,x);
	vec3 col=vec3(0.);
	if(y<782.){
		float along=y-threshold;
		float t=clamp(along/(782.-threshold),0.,1.);
		float seam=765.+.0025*x;
		float row=step(seam,y);
		// Wide dressed flags, fan perspective and a staggered second row.
		float across=(x-951.)/(1.+.0029*(y-783.));
		float unit=across/102.+.5+.51*row;
		float joint=abs(fract(unit+.5)-.5)*102.;
		float tile=hash(vec2(floor(unit),row));
		float channel=strip(y-seam,.88);
		float line=max(channel,strip(joint,1.12));
		float glint=max(strip(y-seam-1.1,.61),strip(joint-1.16,.52));
		float light=lobby*(pool(x,960.,184.+t*67.)*.31+pool(x,965.,96.+t*35.)*.70);
		light+=.88*lamp(x,65.+t*17.)+.33*windows(x,44.+t*14.);
		// Gold light escapes the doorway as a fan. Interrupt the fan with
		// shadows from the revolving door and the two planters.
		float gate=x-962.-t*18.;
		float shadow=strip(gate+48.,9.+t*9.)+strip(gate-31.,5.+t*4.);
		light+=lobby*pool(gate,0.,78.+t*42.)*(.47-.38*shadow);
		light*=1.-.69*(strip(x+55.*t-767.,26.+t*8.)+strip(x-49.*t-1072.,22.+t*7.));
		light*=1.13-.46*t;
		vec3 stone=mix(vec3(.108,.115,.238),vec3(.172,.222,.397),west);
		stone+=tile*vec3(.062,.052,.07);
		stone*=.92+.14*rough+.086*texture_scale;
		col=stone*(1.-.53*min(1.,light))+amber(max(0.,light)*(.84+rough*.17));
		col+=vec3(.115,.187,.29)*(.54+tile*.46)*smoothstep(.62,.92,rough);
		col*=.46+.54*smoothstep(.1,6.,along);
		col*=1.-line*.55;
		col+=glint*(.43+.33*tile)*mix(vec3(.086,.102,.19),vec3(.45,.35,.19),min(light,1.));
		col*=1.-.46*strip(y-778.,.93);
		col+=vec3(.091,.093,.14)*strip(y-779.4,.65);
	}else if(y<792.){
		// Vertical stone face. A narrow bevel is the only place where a
		// reflection runs continuously across the width of the pavement.
		float h=y-782.;
		float unit=(x-18.)/117.;
		float joint=abs(fract(unit+.5)-.5)*117.;
		float tile=hash(vec2(floor(unit),1.));
		float warmth=.37*windows(x,51.)+.9*lamp(x,52.)+lobby*pool(x,970.,175.);
		col=mix(vec3(.104,.107,.204),vec3(.41,.216,.188),clamp(warmth,.0,1.));
		col*=.48+.5*tile+.31*rough;
		col*=1.-.60*smoothstep(3.,10.,h);
		col+=strip(h-1.,1.8)*mix(vec3(.21,.24,.395),vec3(.77,.47,.21),min(1.,warmth))*(.86+.18*rough);
		col*=1.-.73*strip(joint,1.29);
		col*=1.-.44*strip(h-3.2,.79);
	}else{
		float depth=clamp((y-792.)/108.,0.,1.);
		float stain=mottling(p*vec2(.009,.052));
		float broken=mottling(p*vec2(.047,.47));
		float film=.59*stain+.30*rough+.11*broken;
		float wet=smoothstep(.43,.515,film);
		float rim=strip(film-.486,.03);
		// The two tyre paths carry less water than the gutter. Asphalt
		// aggregate is fixed in place while rain catches isolated edges.
		float tracks=strip(y-820.+.003*x,10.)+.72*strip(y-874.+.003*x,12.);
		float grainlight=clamp(.52+.35*grain+.18*texture_scale,0.,1.);
		float thin=mottling(p*vec2(.083,1.19));
		float sheen=wet*(1.-.46*tracks);
		float spread=(broken-.5)*(6.+depth*14.)+(rough-.5)*10.+(thin-.5)*3.;
		float u=x+spread+depth*(x-950.)*.044;
		float shine=smoothstep(.43,.93,.72*broken+.28*thin);
		float horizon=strip(y-799.,6.);
		float sky=pool(u,240.,349.)*.46+pool(u,1500.,296.)*.31;
		col=mix(vec3(.055,.064,.157), vec3(.113,.149,.30),stain);
		col*=.83+.16*rough+.16*grainlight-.19*tracks;
		col+=vec3(.064,.10,.22)*(sky+.24)*(.84+sheen);
		col=mix(col,col*.36+vec3(.016,.019,.060),sheen*.74);
		float cold=pool(u,107.,28.)+.53*pool(u,449.,16.)+pool(u,1494.,21.);
		col+=vec3(.11,.24,.53)*(cold+sky*.41)*(.13+sheen*.52+shine*.25);
		// Long reflected shapes follow their sources. Leave dark gaps
		// between the brass uprights of the hotel and the entrance glow.
		float light=.79*lamp(u,59.+depth*19.)+.47*windows(u,41.);
		float bars=pool(u,908.,12.)+.62*pool(u,945.,9.)+pool(u,984.,13.)+.72*pool(u,1032.,8.);
		float gate=lobby*(pool(u,967.,192.)*.38+pool(u,967.,89.)*.51+bars*.81);
		float hot=1.22*lamp(u,12.+depth*3.)+.43*windows(u,14.);
		float energy=(light+gate)*(.37+.74*sheen+.20*shine)+hot*(.10+.28*shine+.98*sheen);
		energy*=1.18-.43*depth;
		col+=amber(energy)*(.72+.27*grainlight);
		col+=vec3(.090,.126,.205)*rim*(.28+.37*shine);
		col+=mix(vec3(.046,.09,.20),vec3(.38,.17,.066),min(gate+light,1.))*horizon*(.18+wet*.57);
		col*=.41+.59*smoothstep(792.,798.,y);
	}
	col+=vec3(.20,.31,.65)*lightning*(.28+.24*rough);
	col+=(grain*.037+texture_scale*.034)*vec3(.84,.87,1.);
	COLOR=vec4(col,1.);
}
