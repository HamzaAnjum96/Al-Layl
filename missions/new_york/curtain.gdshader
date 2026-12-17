shader_type canvas_item;
render_mode unshaded;
uniform vec4 light : source_color;
uniform vec4 scene;
uniform float seed;
uniform float breadth;
uniform vec2 puncture;
uniform vec2 motion;
varying vec2 st;
void vertex(){st = VERTEX / vec2(108.,88.);}
void fragment(){
	vec2 uv = st;
	float u = min(uv.x,1.-uv.x)*108.;
	float v = uv.y - .62;
	float age = max(0.,motion.y);
	float flutter = sin(age*19.)*(1.-smoothstep(0.,1.56,age));
	float width = max(6.,breadth*(breadth<40. ? .69+.94*v*v : 1.) + motion.x*uv.y*uv.y*3.);
	float dist = u-width;
	float p = u*13.7/width+uv.y*(.31+fract(seed*.731)) + flutter*.54;
	float wave = .5+.5*sin(p*1.68+.48*sin(p));
	float fold = .18+.43*wave*wave + .23*smoothstep(.5,1.,wave);
	vec3 night = vec3(.012,.019,.073)+vec3(.07,.104,.20)*fold;
	vec3 amber = mix(vec3(.29,.043,.061),light.rgb,.81);
	vec3 silk = mix(vec3(.048,.015,.058),amber,fold);
	float edge = 1.-smoothstep(.12,1.5,abs(dist));
	float trim = 1.-smoothstep(.2,.64,abs(dist+2.));
	silk += (edge*.73+trim*.35)*vec3(1.,.53,.18);
	if(abs(v)<.021 && breadth<40.) silk=mix(silk,vec3(.97,.62,.23)*fold,.7);
	vec3 col = mix(night,silk,scene.x);
	col += vec3(.29,.45,.83)*fold*(scene.y+.47*scene.z);
	col += vec3(.57,.12,.026)*scene.w*fold*uv.x;
	float a = 1.-smoothstep(-.2,.37,dist);
	if(motion.y>=0.){
		vec2 d=uv-puncture;
		float rip=abs(d.x+.031*d.y+sin(d.y*37.)*.008+flutter*.009);
		float gap=(1.-smoothstep(.0,.24,abs(d.y)))*(.014+.041*smoothstep(0.,.35,age));
		if(abs(gap-rip)<.007 && gap>.0) col+=vec3(.33,.13,.05);
		if (rip<gap) a*=.14;
	}
	COLOR=vec4(col,a);
}
