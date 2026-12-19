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

void fragment() {
	float h = smoothstep(-57.,334.,at.y);
	vec3 high = mix(vec3(.016,.027,.121),vec3(.042,.093,.259),smoothstep(-192.,85.,at.y));
	vec3 blue = mix(high,vec3(.285,.486,.875),h*h);
	// Wisps on the upper fringe of a cloud shelf. Keep the vanishing
	// point behind the apartment block and the wind off the bay.
	vec2 air = vec2(at.x*.008+seconds*.037,(at.y+.235*at.x)*.033);
	vec3 streak = texture(weather, air/64.).rgb;
	vec3 broken = texture(weather, (air*3.8+streak.gb*.9)/64.).rgb;
	float front = .57*streak.r+.25*broken.g+.18*broken.b;
	blue += vec3(.076,.115,.18)*(smoothstep(.33,.83,front)-.51)*smoothstep(-135.,215.,at.y);
	blue -= vec3(.026,.036,.05)*(1.-smoothstep(.24,.61,front));
	blue += vec3(.044,.058,.074)*smoothstep(.61,.90,front);
	float t = sin(seconds*.37);
	float cast = shaft(at-vec2(115.,330.),.4+t*.34) + shaft(at-vec2(465.,325.),-.58-t*.5);
	blue += (.3+.32*streak.b)*cast * vec3(.059,.12,.23);
	vec2 moon = (at-vec2(424.,164.))/vec2(128.,117.);
	blue += vec3(.128,.161,.23)*exp(-dot(moon,moon)*1.3);
	blue += vec3(.09,.117,.083)*exp(-dot(moon,moon)*6.);
	COLOR = vec4(blue,1.);
}
