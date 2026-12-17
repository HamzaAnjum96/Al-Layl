shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene: hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 centre;
uniform float scope;
uniform float flash;

float grain(vec2 p) {
	vec3 v = fract(p.xyx*vec3(.1031,.11369,.13787));
	v += dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z)-.5;
}

void fragment(){
	vec2 screen=SCREEN_UV;
	vec2 point=UV*vec2(1600.,900.);
	vec3 col=textureLod(scene,screen,0.).rgb;
	// Antialias hard boundaries while keeping our flat fields of colour intact.
	vec2 one=SCREEN_PIXEL_SIZE*.41;
	vec3 x=textureLod(scene,screen+one,0.).rgb+textureLod(scene,screen-one,0.).rgb;
	vec3 y=textureLod(scene,screen+vec2(-one.x,one.y),0.).rgb+textureLod(scene,screen+vec2(one.x,-one.y),0.).rgb;
	col=mix(col,(x+y)*.25,.36);
	float margin=smoothstep(.26,.72,length((UV-.5)*vec2(1.,.94)));
	vec3 cold=vec3(.043,.043,.168);
	float warm=smoothstep(.23,.73,col.r-col.b*.33);
	col += vec3(.0,.004,.059)*(1.-warm);
	col *= vec3(1.035,1.,1.01)-vec3(.145,.173,.029)*margin;
	col = mix(cold,col,smoothstep(.0,.19,length(col))*.16+.84);
	float radius = length(point-centre);
	float field=1.-smoothstep(541.,544.,radius);
	float edge = smoothstep(421.,543.,radius);
	vec3 lens = mix(vec3(.026,.024,.094)+col*vec3(.193,.186,.303),col*(1.-.136*edge),field);
	lens=mix(lens,vec3(.031,.013,.059),1.-smoothstep(4.,5.7,abs(radius-543.)));
	col=mix(col,lens,scope);
	float fibre = grain(floor(point*.76))*.032 + grain(floor(point*1.42))*.044;
	col+=fibre*(.52+.48*smoothstep(.05,.41,col.r));
	col+=vec3(.4,.233,.083)*flash*(.7+margin);
	COLOR=vec4(col,1.);
}
