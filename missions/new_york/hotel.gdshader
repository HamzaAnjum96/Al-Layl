shader_type canvas_item;
render_mode unshaded;

// Retained stonework. Each recessed pair shares one source of indirect
// light. A switch changes those colours without re-laying the geometry.
uniform vec4 lamps[24];
uniform float hand;
uniform float lightning;
uniform float clock;
uniform float marquee = 1.;
uniform float mains = 1.;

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
		float edge = 1.-smoothstep(49.,57.,abs(d.x));
		float side = 1.-smoothstep(26.4,32.,abs(d.y));
		float sill = 1.-smoothstep(.5,4.,abs(d.y-28.4));
		float head = 1.-smoothstep(1.,3.,abs(d.y+30.));
		ink += warmth*edge*(side*(.025+.238*ridge)+ridge*(.17*head+.235*sill));
		float rain = sin(p.x*.14+p.y*.59+clock*2.);
		ink += vec3(.18,.34,.47)*ridge*sill*smoothstep(.58,.96,rain);
	}
	// With the lamps out, slate-blue skylight replaces the warm bounce
	// across the sandstone, strongest along the polished cut faces.
	if (p.y>136. && p.y<647.) {
		vec3 moon = ink*vec3(.67,.80,.94)+vec3(.006,.047,.126)*ridge;
		ink = mix(moon,ink,mains);
	}
	if (p.y>=647.) {
		float canopy = 1.-smoothstep(82.,150.,abs(p.x-800.));
		ink += vec3(1.,.56,.13)*marquee*canopy*(.025+.086*ridge);
		// Downstairs only the moon remains when mains power goes out.
		vec3 cold = vec3(.019,.023,.066)+vec3(.094,.119,.187)*value;
		ink = mix(cold,ink,mains);
	}
	float shaft = 1.-smoothstep(28.,114.,abs(p.x-hand+.24*(p.y-450.)));
	ink += vec3(.43,.65,1.)*(lightning*.65 + shaft*.29)*(.06+ridge*.66);
	COLOR.rgb = ink;
}
