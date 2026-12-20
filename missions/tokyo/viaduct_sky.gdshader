shader_type canvas_item;
render_mode unshaded;
uniform sampler2D weather : filter_linear, repeat_enable;
uniform float seconds;
uniform bool moonless = false;
varying vec2 at;

void vertex() { at = VERTEX - vec2(430.,560.); }

float shaft(vec2 delta, float pitch) {
	float beam = delta.x + pitch * delta.y;
	return (1.-smoothstep(.1,.22,abs(beam)/max(.1,-delta.y))) *
		smoothstep(-316., -6., delta.y) * (1.-step(.0,delta.y));
}

float light_at(vec2 v) {
	return 1. / (1. + dot(v,v));
}

// Bent noise samples from the same small tile as the pavement. Pigment
// builds up on the underside of each shelf, with streamers below it.
vec3 shelf(vec3 sky, vec2 p, float moon, float high) {
	vec2 uv = p*vec2(.016,.034);
	vec3 w = texture(weather,uv/64.).rgb-.5;
	vec3 e = texture(weather,(uv*2.39+vec2(3.,1.)+1.3*w.gb)/64.).rgb-.5;
	vec3 s = texture(weather,(uv*vec2(7.,8.)+e.br+1.4*w.rg)/64.).rgb-.5;
	vec3 f = texture(weather,(uv*vec2(18.,22.)+1.55*s.rg)/64.).rgb-.5;
	float detail = .094*s.g+.048*f.b;
	float smoke = .61*w.r+.29*e.b+detail;
	float wind = uv.y+.42*w.g+.16*e.r+.53*sin(.32*uv.x);
	float wave = sin(wind*1.84);
	float body = smoke + .21*wave + .06*e.g;
	float vapour = smoothstep(-.31,.36,body);
	float film = smoothstep(-.006,.085,body);
	float edge = smoothstep(-.105,.028,body)*(1.-smoothstep(.02,.145,body));
	float slope = .25+.75*smoothstep(-.42,.2,cos(wind*1.84));
	vec3 shade = mix(vec3(.013,.018,.107), vec3(.081,.155,.401), high);
	vec3 ice = vec3(.121,.205,.32)+vec3(.175,.27,.36)*moon;
	vec3 wash = sky + ice*(.2*smoke+.28*vapour);
	wash = mix(wash,shade,.71*film*vapour);
	wash += ice*(.21+.19*moon)*edge*slope;
	wash += ice*.18*smoothstep(.1,.77,wave)*smoothstep(.19,.66,vapour);
	return wash;
}

// Sunlight on the thin lunar limb. A faint indigo disc between the
// horns lets the cloud detail show through at the highest magnification.
vec3 crescent(vec3 sky, vec2 delta, float air) {
	float d = length(delta);
	float inner = length(delta - vec2(12.,-9.));
	float edge = max(d-28.6,28.6-inner);
	float glow = light_at(vec2(edge*.19,0.));
	vec3 white = mix(vec3(1.,.858,.63),vec3(1.,.994,.89),smoothstep(-23.,20.,-delta.y));
	sky += vec3(.155,.118,.106)*glow;
	sky = mix(sky,vec3(.24,.41,.78),.18*(1.-smoothstep(25.,30.,d)));
	sky += vec3(.024,.026,.054) * light_at(vec2((d-55.)*.095,0.));
	float soft = max(fwidth(edge)*.7,.23);
	vec3 light = white - vec3(.018,.037,.048)*air;
	return mix(sky,light,1.-smoothstep(-soft,soft,edge));
}

void fragment() {
	float h = smoothstep(-9.,292.,at.y);
	vec3 zenith = mix(vec3(.01,.015,.084),vec3(.033,.068,.193),smoothstep(-286.,0.,at.y));
	vec3 blue = mix(zenith,vec3(.119,.284,.612),h*h);
	vec2 delta = at - vec2(427.,170.);
	float moon = moonless ? .0 : light_at(delta/vec2(84.,75.));
	float lift = light_at((at-vec2(308.,295.))/vec2(166.,75.));
	blue += vec3(.108,.164,.243)*moon;
	blue += vec3(.267,.128,.08)*lift;
	vec2 air = vec2(at.x + seconds*3.6, at.y + .226*at.x);
	blue = shelf(blue,air,moon,h);
	blue += vec3(.076,.116,.145)*moon*moon;
	if (!moonless) { blue += vec3(.156,.109,.075)*light_at((delta+vec2(11.,-6.))/32.); }
	float t = sin(seconds*.37);
	float cast = shaft(at-vec2(115.,330.),.4+t*.34) + shaft(at-vec2(465.,325.),-.58-t*.5);
	blue += cast*vec3(.051,.064,.117);
	blue += vec3(.121,.113,.13)*smoothstep(173.,292.,at.y);
	COLOR = vec4(moonless ? blue * vec3(.72,.73,.83) : crescent(blue,delta,h),1.);
}
