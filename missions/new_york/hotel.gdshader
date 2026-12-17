shader_type canvas_item;
render_mode unshaded;

// Transoms and polished sills borrow light from the two panes below them.
// Local coordinates keep the highlights registered even at full zoom.
uniform vec4 lamps[24];
uniform float hand;
uniform float lightning;
uniform float clock;
uniform float marquee;

void vertex() {
	vec2 p = VERTEX;
	vec3 ink = COLOR.rgb;
	float value = dot(ink,vec3(.29,.60,.11));
	float ridge = smoothstep(.044,.43,value);
	if (p.x>562. && p.x<1038. && p.y>141. && p.y<641.) {
		vec2 cell = (p-vec2(625.5,181.4))/vec2(116.,85.);
		vec2 i = clamp(floor(cell+.5),vec2(0.),vec2(3.,5.));
		vec3 warmth = lamps[int(i.x)+4*int(i.y)].rgb;
		vec2 d = (cell-i)*vec2(116.,85.);
		float edge = 1.-smoothstep(49.,58.,abs(d.x));
		float side = 1.-smoothstep(26.4,33.,abs(d.y));
		float sill = 1.-smoothstep(.5,4.,abs(d.y-28.4));
		float head = 1.-smoothstep(2.8,5.,abs(d.y+32.));
		ink += warmth*edge*(side*(.03+.25*ridge)+ridge*(.64*head+.41*sill));
		float rain = sin(p.x*.14+p.y*.59+clock*2.);
		ink += vec3(.18,.34,.47)*ridge*sill*smoothstep(.58,.96,rain);
	}
	// The moonlit edge grows brighter as a beam moves along a rib.
	float shaft = 1.-smoothstep(28.,114.,abs(p.x-hand+.24*(p.y-450.)));
	ink += vec3(.43,.65,1.)*(lightning*.65 + shaft*.29)*(.06+ridge*.66);
	if(p.y>650.) {
		float canopy = 1.-smoothstep(82.,150.,abs(p.x-800.));
		ink += vec3(1.,.56,.13)*marquee*canopy*(.025+.086*ridge);
	}
	COLOR.rgb = ink;
}
