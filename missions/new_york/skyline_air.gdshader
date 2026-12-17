shader_type canvas_item;
render_mode unshaded;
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

void fragment(){
	vec2 uv=xy*vec2(1./530.,1./645.);
	vec3 sky=mix(vec3(.016,.025,.125),vec3(.065,.132,.46),smoothstep(.08,.63,uv.y));
	sky=mix(sky,vec3(.22,.365,.821),smoothstep(.42,.81,uv.y));
	sky=mix(sky,vec3(.747,.545,.847),smoothstep(.715,.93,uv.y));
	float slope=xy.y+.295*xy.x;
	vec2 brush=vec2(xy.x*.012,slope*.044);
	float mass=value_noise(brush*.32)+.32*value_noise(brush*.91)+.12*value_noise(brush*2.9);
	sky+=vec3(.069,.112,.25)*(mass-.57)*smoothstep(.13,.55,uv.y);
	float linear=value_noise(vec2(xy.x*.012,slope*.174));
	sky+=vec3(.076,.068,.225)*smoothstep(.84,1.23,mass)*linear;
	float tint=1.-smoothstep(63.,211.,length((xy-vec2(355.,525.))*vec2(.63,1.)));
	sky+=vec3(.106,.025,.067)*tint;
	sky+=vec3(.215,.121,.148)*(1.-smoothstep(5.,127.,length(xy-vec2(378.,509.))));
	sky+=vec3(.073,.09,.21)*smoothstep(.3,.82,uv.y)*(1.-smoothstep(.06,.58,uv.x));
	sky+=(random_cell(floor(xy*1.4))-.5)*.014;
	COLOR=vec4(sky,1.);
}
