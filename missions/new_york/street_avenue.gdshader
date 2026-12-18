shader_type canvas_item;
render_mode unshaded;

// All surfaces meet at the same pitched curb. Slabs catch broad, still
// pools of light. Only standing water on the asphalt breaks the image.
uniform float clock;
uniform vec3 impact = vec3(0.,0.,-2.);
uniform float lobby;
uniform float hotel;
uniform float lightning;
uniform vec4 lamps;
uniform vec4 lamp_x;
uniform vec3 pane_x;
uniform vec3 entry;
uniform vec4 uprights;
uniform vec4 foot;
varying vec2 world;

#include "res://missions/new_york/depth.gdshaderinc"
void vertex(){
	world=VERTEX;
	VERTEX += depth_offset(world);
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
	vec4 a=max(vec4(0.),1.-abs(vec4(x)-lamp_x)/width);
	return dot(lamps,a*a);
}
float windows(float x,float width){
	return hotel*(pool(x,pane_x.x,width)+pool(x,pane_x.y,width)+pool(x,pane_x.z,width));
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
	float threshold=mix(foot.y,foot.w,clamp((x-foot.x)/(foot.z-foot.x),0.,1.))-.004*x;
	float west=1.-smoothstep(210.,620.,x);
	// Faint indirect amber from the side street beyond the corner.
	float alley = pool(x,1701.,131.);
	vec3 col=vec3(0.);
	if(y<782.){
		float along=y-threshold;
		float t=clamp(along/(782.-threshold),0.,1.);
		float seam=765.+.0025*x;
		float row=step(seam,y);
		// Wide dressed flags, fan perspective and a staggered second row.
		float across=(x-entry.x+11.)/(1.+.0029*(y-783.));
		float unit=across/102.+.5+.51*row;
		float joint=abs(fract(unit+.5)-.5)*102.;
		float tile=hash(vec2(floor(unit),row));
		float channel=strip(y-seam,.88);
		float line=max(channel,strip(joint,1.12));
		float glint=max(strip(y-seam-1.1,.61),strip(joint-1.16,.52));
		float light=lobby*(pool(x,entry.x,184.+t*67.)*.31+pool(x,entry.x+3.,96.+t*35.)*.70);
		light+=.88*lamp(x,65.+t*17.)+.33*windows(x,44.+t*14.);
		// Gold light escapes the doorway as a fan. Interrupt the fan with
		// shadows from the revolving door and the two planters.
		float gate=x-entry.x-t*18.;
		float shadow=strip(gate+48.,9.+t*9.)+strip(gate-31.,5.+t*4.);
		light+=lobby*pool(gate,0.,78.+t*42.)*(.47-.38*shadow);
		light*=1.-.69*(strip(x+55.*t-entry.y,26.+t*8.)+strip(x-49.*t-entry.z,22.+t*7.));
		light*=1.26-.32*t;
		light+=.19*alley;
		// Bounces from the curb give wet seams an occasional thin glint.
		float rain = mottling(vec2(x*.05, y*.91 + .21*sin(clock*2.+x*.07)));
		float glimmer = smoothstep(.56,.79,rain);
		light += (lamp(x,80.)+.55*lobby*pool(gate,0.,142.)) * (.26+glimmer*.4);
		vec3 stone=mix(vec3(.108,.115,.238),vec3(.172,.222,.397),west);
		stone+=tile*vec3(.062,.052,.07);
		stone*=.92+.14*rough+.086*texture_scale;
		col=stone*(1.-.53*min(1.,light))+amber(max(0.,light)*(.84+rough*.17));
		col+=vec3(.115,.187,.29)*(.54+tile*.46)*smoothstep(.62,.92,rough);
		col*=.46+.54*smoothstep(.1,6.,along);
		col+=vec3(.13,.23,.59)*glimmer*(.27+.43*west);
		col*=1.-line*.51;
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
		float warmth=.21*alley+.37*windows(x,51.)+.9*lamp(x,52.)+lobby*pool(x,entry.x+8.,175.);
		col=mix(vec3(.104,.107,.204),vec3(.41,.216,.188),clamp(warmth,.0,1.));
		col*=.58+.5*tile+.31*rough;
		col += vec3(.48,.225,.078)*warmth*(.47+.2*texture_scale);
		col*=1.-.72*smoothstep(3.,10.,h);
		col+=strip(h-1.,1.8)*mix(vec3(.21,.24,.395),vec3(.77,.47,.21),min(1.,warmth))*(.86+.18*rough);
		col*=1.-.73*strip(joint,1.29);
		col*=1.-.44*strip(h-3.2,.79);
	}else{
		// Broken mirror under the curb. The pools and wheel tracks stay
		// put while capillary waves displace the reflected architecture.
		float d = clamp((y - 792.) / 108., 0., 1.);
		float track = strip(y-820.+.003*x,7.)+.65*strip(y-874.+.003*x,9.);
		float stain = mottling(vec2(x*.013,y*.057));
		float ripple = mottling(vec2(x*.053, y*.53 + .13*sin(clock*2.1 + x*.11)));
		float flake = mottling(vec2(x*.088, y*1.42 + ripple*.63));
		float pool_mask = .58*stain + .27*rough + .15*ripple - .075*track;
		float wet = smoothstep(.37, .475, pool_mask);
		float rim = strip(pool_mask-.445, .024);
		float gutter = 1. - smoothstep(2.,13.,y-792.);
		float sheen = max(wet, gutter*.81);

		// A miss can still break up a lamp reflection. Expand a wake in
		// the plane of the road and let the rain reclaim it.
		float age = clock-impact.z;
		float wake = 0.;
		if (age >= 0. && age < .86) {
			float dist = length((p-impact.xy)*vec2(1.,4.4));
			float phase = dist - 64.*(1.-exp(-age*1.72));
			wake = (strip(phase,4.7)-.68*strip(phase+6.,4.3)) * (1.-smoothstep(.09,.85,age));
		}
		float wave = ripple*.76 + flake*.24 + .25*wake;
		float chip = smoothstep(.59,.77,wave);
		float scatter = (wave-.5)*(26.+d*32.) + (flake-.5)*9. + (rough-.5)*10.;
		float u = x + scatter - .026*d*(x-entry.x);
		float sky = .94*pool(u,220.,399.) + .45*pool(u,1490.,316.)
			+ .64*pool(u,-214.,243.) + .38*pool(u,1868.,203.);
		float lines = strip(y-798.5,1.3)*.8 + strip(y-812.+.0035*x,1.7)*.28
			+ strip(y-861.+.007*x,1.6)*.26;
		vec3 horizon = vec3(.17,.31,.73)*(.4+.83*sky);
		col = mix(vec3(.091,.076,.192),vec3(.022,.031,.121),.27+.72*sheen);
		col *= .83 + .42*rough + .27*texture_scale - .24*track;
		col += horizon * (.19*sky + sheen*(.062+.13*wave+chip*.24) + .11*rim);
		col += horizon * lines * (.39+.74*wave);
		float cold = pool(u,-143.,13.) + .67*pool(u,1810.,23.) + pool(u,119.,12.) + pool(u,196.,24.) + pool(u,435.,26.)
			+ .64*pool(u,pane_x.x+44.,11.) + .53*pool(u,pane_x.y+45.,19.) + pool(u,foot.z+37.,24.);
		col += vec3(.19,.38,.92)*cold*(.12+sheen*(wave+chip)*.46);

		// The bright brass glazing and the mullions in the revolving door
		// each have a core, softened shoulders, then an orange penumbra.
		float door = pool(u,uprights.x,16.) + .64*pool(u,uprights.y,13.) + pool(u,entry.x,18.)
			+ .85*pool(u,uprights.w,9.) + .46*pool(u,uprights.z,6.);
		float brass = pool(u,uprights.x+4.,5.) + pool(u,entry.x+2.,7.) + pool(u,uprights.w,4.);
		float direct = lamp(u,24.+d*11.) + .51*windows(u,17.) + .7*lobby*door;
		float glow = lamp(u,69.+d*26.) + .37*windows(u,46.) + .57*lobby*pool(u,entry.x,155.)
			+ .37*pool(u,1701.,114.);
		float spec = lamp(u,10.) + .43*windows(u,7.) + .68*lobby*brass;
		float cast = (1.05-.36*d) * (.84+.29*pool(x,entry.x,264.));
		float cloud = (.18+.14*wave+.15*sheen)*glow;
		// Interleaved trails of water catch a horizontal glimmer at
		// grazing angles. Let a few narrow still patches mirror the sky.
		float trough = mottling(vec2(x*.015, y*.362 + rough*.21));
		float facet = smoothstep(.49,.57,trough);
		float edge = strip(trough-.564,.061);
		col += horizon * (.46+.34*wave) * facet * (.08+.26*sheen);
		col += horizon * (.11+.53*sheen) * edge;
		float flare = (direct+spec*.74) * (.20 + sheen*(.61+wave*.66));
		float glitter = chip*(.29*glow+direct*.75) + lines*(glow*.36+.2*direct);
		float energy = cast*(cloud+flare + glitter + .15*glow*rim);
		energy *= (.69+.26*wave + .2*rough + .14*texture_scale) * (1.-.54*facet);
		energy += (.37*edge+.13*rim)*(glow+.32*direct);
		energy += (.05+.55*chip)*lines*glow;
		vec3 amber_pool = vec3(1.,.385,.125)*min(1.,energy)
			+ vec3(.18,.46,.17)*max(0.,energy-.55)
			+ vec3(0.,.05,.52)*max(0.,energy-1.32);
		col = col*(1.-min(1.,energy)*.67) + amber_pool;
		col += vec3(.095,.092,.235)*rim*(.15+.48*chip);
		col *= .42+.58*smoothstep(792.,796.,y);
		col += mix(vec3(.36,.57,.98),vec3(1.,.76,.44),min(1.,glow)) * max(0.,wake)*.57;
	}
	col+=vec3(.20,.31,.65)*lightning*(.28+.24*rough);
	col+=(grain*.037+texture_scale*.034)*vec3(.84,.87,1.);
	COLOR=vec4(col,1.);
}
