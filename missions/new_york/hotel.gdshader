shader_type canvas_item;
render_mode unshaded;

// Brass catches the moving projector without a second render of the facade.
// Window edges are local stage coordinates, independent of the scope.
uniform vec4 lamps[24];
uniform float hand;
uniform float lightning;
uniform float clock;
uniform float blade;
uniform float marquee;

void vertex() {
	vec2 p = VERTEX;
	vec3 ink = COLOR.rgb;
	float value = dot(ink,vec3(.29,.60,.11));
	float ridge = smoothstep(.044,.43,value);
	if (p.x>382. && p.x<1207. && p.y>185. && p.y<649.) {
		vec2 cell = (p-vec2(455.,241.))/vec2(135.,119.);
		vec2 i = clamp(floor(cell+.5),vec2(0.),vec2(5.,3.));
		vec3 warmth = lamps[int(i.x)+6*int(i.y)].rgb;
		vec2 d = abs((cell-i)*vec2(135.,119.));
		float edge = (1.-smoothstep(50.,66.,d.x))*(1.-smoothstep(43.,58.,d.y));
		float sill = smoothstep(.346,.39,cell.y-i.y);
		ink += warmth*edge*(.11+.43*ridge+.29*sill);
	}
	float shaft = 1.-smoothstep(23.,123.,abs(p.x-hand+.25*(p.y-450.)));
	ink += vec3(.47,.67,1.)*(lightning*.68 + shaft*.34)*(.06+ridge*.68);
	if(p.x<565. && p.y>164. && p.y<641.){
		float warm = (1.-smoothstep(372.,550.,p.x))*smoothstep(160.,245.,p.y)*(1.-smoothstep(520.,638.,p.y));
		ink += vec3(1.,.047,.101)*blade*warm*(.036+.39*ridge);
		// A fading channel of glass occasionally shivers on the fourth letter.
		if(blade>0. && p.x<362. && p.y>420. && p.y<490.){
			float stutter = smoothstep(.945,.985,sin(clock*1.12))*smoothstep(.32,.85,sin(clock*39.));
			ink *= 1.-stutter*.53;
		}
	}
	if (p.y<32. && abs(p.x-1066.)<18. && ink.r>.7) {
		// Aviation beacon on the aerial.
		ink *= .16+.84*smoothstep(.09,.83,cos(clock*2.25));
	}
	if (p.y>643.) {
		float lamp = 1.-smoothstep(178.,359.,abs(p.x-793.));
		ink += vec3(.04,.94,.94)*marquee*lamp*(.036+.18*ridge);
	}
	COLOR.rgb = ink;
}
