shader_type canvas_item;
render_mode unshaded;
uniform sampler2D weather : filter_linear, repeat_enable;
uniform float seconds;
varying vec2 at;

void vertex() { at = VERTEX - vec2(430.,560.); }

float shaft(vec2 delta, float pitch) {
	float beam = delta.x + pitch * delta.y;
	return (1.-smoothstep(.1,.22,abs(beam)/max(.1,-delta.y))) *
		smoothstep(-316., -6., delta.y) * (1.-step(.0,delta.y));
}

// A wind-sheared shelf crossing the bay. Reuse the pebble texture for the
// large bank, its billowy upper fringe and the smaller shreds of vapour.
void fragment() {
	float h = smoothstep(-25.,330.,at.y);
	vec3 high = mix(vec3(.013,.027,.115),vec3(.044,.085,.232),smoothstep(-192.,85.,at.y));
	vec3 blue = mix(high,vec3(.305,.484,.86),h*h);
	vec2 air = vec2(at.x*.011+seconds*.041,(at.y+.256*at.x)*.034);
	vec3 base = texture(weather,air/64.).rgb;
	vec3 curd = texture(weather,(air*2.65+base.gb*1.39)/64.).rgb;
	vec3 mist = texture(weather,(air*vec2(5.,7.)+curd.gr*1.25)/64.).rgb;
	vec3 fine = texture(weather,(air*vec2(14.,15.)+mist.gb)/64.).rgb;
	float bank = dot(vec4(base.r,curd.g,mist.g,fine.b),vec4(.52,.26,.145,.075));
	float height = smoothstep(-140.,183.,at.y);
	blue += vec3(.061,.111,.178)*(smoothstep(.28,.75,bank)-.42)*height;
	float billow = .5+.5*sin(air.y*2.+base.g*2.+1.3*curd.r+.65*mist.b+.22*fine.r);
	blue += vec3(.051,.081,.141)*height*pow(billow,4.)*smoothstep(.25,.74,bank);
	float line = bank-.2*curd.r+.19*base.b;
	blue += vec3(.049,.063,.098)*smoothstep(.56,.73,line);
	blue -= vec3(.024,.044,.078)*(1.-smoothstep(.36,.64,bank));
	vec2 moon = (at-vec2(427.,170.))/vec2(106.,104.);
	float light = exp(-dot(moon,moon));
	blue += vec3(.15,.18,.215)*light + vec3(.115,.097,.08)*pow(light,6.);
	float t = sin(seconds*.37);
	float cast = shaft(at-vec2(115.,330.),.4+t*.34) + shaft(at-vec2(465.,325.),-.58-t*.5);
	blue += (.3+.32*base.b)*cast * vec3(.045,.072,.138);
	COLOR = vec4(blue,1.);
}
