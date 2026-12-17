shader_type canvas_item;
render_mode unshaded;
// One shared fabric program. "motion" is driven by the stage clock, never TIME.
uniform vec4 light:source_color;
uniform float seed;
uniform vec4 scene;  // power, lightning, sweep, match
uniform vec4 motion; // clock, breeze, passing figure, time since impact
uniform vec2 puncture;
varying vec2 st;
void vertex(){st=VERTEX/vec2(31.,52.8);}

void fragment(){
	vec2 uv=st;
	float h=fract(.417*seed+.19);
	float age=max(0.,motion.w);
	float pull=smoothstep(.0,.38,age);
	float flutter=sin(age*17.)*(1.-smoothstep(.2,1.6,age));
	float crest=.48+.19*cos(seed*7.2);
	float swing=motion.y*sin(motion.x*1.73+seed*.87+uv.y*2.)*.06;
	// A backlit seam widens into two folds held by a weighted cord.
	float tie=.53+.16*h;
	float pleat=1.-smoothstep(.0,.52,abs(uv.y-tie));
	float fullness=step(.41,h)*.25+.033;
	float belly=pleat*fullness+.035*uv.y;
	float x=uv.x-crest-uv.y*uv.y*(swing+flutter*.18);
	float part=abs(x)-belly-.11*pull;
	float rise=uv.y+.018*sin(uv.x*11.+seed);
	float scale=1.+.46*pleat;
	float phase=(x-sign(x)*belly)*(4.6+h*1.5)*scale+.12*sin(2.5*uv.y+seed);
	float f=fract(phase);
	float valley=smoothstep(.0,.21,f)*(1.-smoothstep(.27,.93,f));
	float broad=sin(phase*3.14159)*.055;

	float halo=1.-smoothstep(.0,.84,length((uv-vec2(.18,.50))*vec2(1.,1.4)));
	float sheen=.16+valley*.5+broad;
	vec3 ink=vec3(.029,.033,.097);
	vec3 warm=light.rgb;
	vec3 silk=mix(ink,warm*vec3(.84,.54,.46),sheen*(.41+.66*halo));
	silk+=vec3(1.,.55,.23)*(.17+.43*halo)*(1.-smoothstep(.0,.038,abs(part)));
	vec3 wall=mix(ink,warm,.22+.54*halo);
	// Continue the clear window's wainscot and a sliver of the wall
	// moulding behind the sheer. Keep the shadow of the header straight.
	float rail=.66;
	float bay=abs(fract(uv.x*1.31+.11)-.5);
	float low=step(rail,uv.y);
	wall*=1.-low*(.42+.22*step(.43,bay));
	wall*=1.-.36*step(.0,uv.y-rail)*step(uv.y,rail+.025);
	if(abs(uv.y-rail)<.006 || abs(uv.y-rail-.042)<.004) wall+=warm*.37;
	if(abs(bay-.38)<.008) wall=mix(wall,ink,.28);
	float slant=uv.y-uv.x*.32;
	wall*=1.-.19*step(.55,fract(slant*10.))*step(0.,slant)*step(slant,.24);
	// The voile diffuses the reflected glow even where the outer
	// velvet is tied back. It rips in place with the glass.
	vec3 sheer=wall;
	wall=mix(wall,warm,.075+.056*valley);
	wall*=.96+.052*sin(uv.x*43.+swing);
	if(fract(seed*.377)>.72){
		silk=mix(silk,vec3(.064,.06,.117)+.35*warm*sheen,.49);
	}
	vec3 fabric=mix(wall,silk,smoothstep(-.006,.006,part));
	// A scattering of tiny embroidered dashes and a gilt tie.
	if(part>0.){
		float band=abs(uv.y-tie);
		if(band<.018 && fullness>.20) fabric=mix(fabric,vec3(.99,.68,.27)*(.26+.69*valley),.83);
		float stitch=step(.81,fract(uv.y*35.))*step(.93,f);
		fabric+=.09*stitch*vec3(.97,.64,.33);
	}
	// Self-shadow behind the curved pelmet. Add a small split after a hit.
	float valance=.068+.10*abs(cos(uv.x*3.14159))+.022*h;
	if(rise<valance)fabric=mix(ink,warm*.45,.14+valley*.37);
	if(abs(rise-valance)<.007)fabric=.57*warm;
	if(motion.w>=0.){
		vec2 tear=uv-puncture;
		float drift=.14*tear.y + .018*sin(33.*tear.y) + .011*sin(101.*tear.y);
		float d=abs(tear.x+drift+flutter*.04);
		float rip=(1.-smoothstep(0.,.21,abs(tear.y)))*(.038+.026*pull);
		if(d<rip)fabric=sheer*.72;
		if(abs(d-rip)<.005 && rip>.003) fabric=mix(ink,fabric,.28);
	}
	float shadow_x=(motion.z-100.)*.027;
	vec2 shadow=vec2((uv.x-shadow_x)*.78,uv.y-.345);
	float cut=min(length(shadow)-.107,length(shadow*vec2(1.,.45)-vec2(0.,.219))-.182);
	float shade=(1.-smoothstep(-.01,.095,cut))*(1.-smoothstep(121.,143.,motion.z));
	fabric*=1.-.69*shade;
	vec3 night=vec3(.023,.036,.099)+vec3(.046,.065,.114)*sheen;
	vec3 col=mix(night,fabric,scene.x);
	col+=vec3(.98,.36,.065)*scene.w*halo*(.13+.42*sheen);
	float rim=1.-smoothstep(.3,.55,abs(uv.x-.5));
	col*=.67+.33*rim;
	float glint=1.-smoothstep(.0,.115,abs(uv.x+uv.y*.78-.84));
	col+=vec3(.18,.30,.57)*(.12+scene.z*.39+scene.y*.78)*(.11+glint+.54*valley);
	COLOR=vec4(col,1.);
}
