shader_type canvas_item;
render_mode unshaded, blend_add;
uniform vec4 bulbs[18];
uniform int damage;
uniform float powered;
uniform float clock;
uniform float flash;
varying vec2 plane;
varying vec2 street;
varying float form;

#include "res://missions/new_york/depth.gdshaderinc"

void vertex(){
	int id = int(floor(.5*UV.x));
	plane = 2.*vec2(UV.x-float(id)*2., UV.y)-1.;
	street = VERTEX;
	VERTEX += drift*lens*(depth_at(VERTEX)-.04);
	form = 0.;
	if(id==0){
		COLOR.rgb *= 1.+.43*flash;
		form = 1.;
	} else if(id<=18){
		vec3 source=bulbs[id-1].rgb;
		COLOR.rgb = mix(COLOR.rgb,source,.57)*max(source.r, source.b);
	} else {
		int bulb = (id<25) ? id-20 : id-25;
		COLOR.a *= ((damage & (1 << bulb)) == 0) ? powered : 0.;
		form = id==29 ? 1. : (id>24 ? 2. : 0.);
	}
}

float hash(vec2 p) {
	vec3 m=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	m+=dot(m,m.yzx+33.33);
	return fract((m.x+m.y)*m.z);
}

float mist(vec2 p) {
	vec2 cell=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(cell),hash(cell+vec2(1,0)),f.x),
		mix(hash(cell+vec2(0,1)),hash(cell+vec2(1)),f.x),f.y);
}
void fragment() {
	vec2 p=plane;
	float amount = 1.;
	if(form>1.5){
		p.x /= max(.02,(p.y+.66)*.69);
		amount *= smoothstep(-.66,-.4,p.y);
	} else if(form>.5){
		vec2 q = street*vec2(.013,.044) + vec2(.32*clock,.12*sin(clock*.57));
		amount = .32+.88*mist(q)+.18*mist(q*2.73);
	}
	float d=dot(p,p);
	float fall = max(0.,1.-d);
	COLOR.a *= amount*fall*fall/(1.+3.9*d);
}
