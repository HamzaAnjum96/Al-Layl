shader_type canvas_item;
render_mode unshaded;

// A shared light field across the two sides of the stair. Coordinates
// remain in the elevation so reflections cannot follow the scope.
uniform vec4 next_door = vec4(1.);
uniform float train=-1000.;
uniform vec4 bulbs = vec4(1.);
uniform vec2 fixtures[4];
uniform vec2 bar;
uniform float seconds;
uniform sampler2D grain : filter_linear, repeat_enable;
varying vec2 p;

void vertex() {
	p = VERTEX;
}

float pool(vec2 v) {
	float d = dot(v,v);
	return (1.-smoothstep(.25,5.,d))/(1.+d*2.);
}

void fragment() {
	vec3 ink = COLOR.rgb;
	float edge = smoothstep(.24,.68,max(ink.b,ink.r));
	vec3 tooth = texture(grain,p*vec2(.023,.016)).rgb-.5;
	float streak = texture(grain,p*vec2(.009,.003)).r-.5;
	float wet = sin(p.x*.13+p.y*.039+seconds*1.59+streak);
	float shine = .28+.72*smoothstep(.32,1.,wet);
	ink *= (1.+streak*.14+.14*tooth.r);
	ink += vec3(.038,.041,.051)*tooth.b;

	float moon = 1.-smoothstep(131.,522.,p.y);
	float alley = 1.-smoothstep(478.,596.,p.x);
	ink += vec3(.12,.29,.66)*alley*(.18+.56*edge);
	float headlight=pool((p-vec2(train+42.,456.))/vec2(123.,58.));
	ink += vec3(.49,.74,.91)*headlight*(.18+.53*edge)*(1.-smoothstep(480.,681.,p.x));
	ink += vec3(.31,.47,.76)*moon*(.033+.31*edge*shine);
	// Lightbox, wall sconces and paper screens. The shaft from each lamp
	// falls below its globe, extending the reach along the wet cladding.
	float light = 0.;
	for (int i=0;i<4;i++) {
		vec2 v = p-fixtures[i];
		light += bulbs[i]*(.88*pool(v/vec2(44.,52.))+
		    .28*pool((v-vec2(4.,50.))/vec2(39.,38.)));
	}
	light += pool((p-bar)/vec2(63.,79.))*.87;
	light += pool((p-vec2(590.,294.))/vec2(46.,52.))*.58;
	light += pool((p-vec2(848.,164.))/vec2(66.,69.))*.74;
	light += pool((p-vec2(855.,353.))/vec2(52.,42.))*.59;
	light += pool((p-vec2(730.,430.))/vec2(44.,58.))*.39;
	light += pool((p-vec2(886.,510.))/vec2(35.,65.))*.54;
	ink += vec3(1.,.47,.14)*light*(.19+edge*(.17+.34*shine));
	// The neighbouring blade signs throw coloured rims down the aisle.
	float right = smoothstep(773.,910.,p.x);
	float laundry = pool((p-vec2(918.,473.))/vec2(64.,73.));
	float blade = pool((p-vec2(855.,638.))/vec2(48.,76.));
	ink += vec3(.11,.55,.88)*next_door.z*laundry*(.19+.43*edge);
	ink += vec3(.96,.089,.046)*next_door.w*blade*(.15+.46*edge);
	ink += vec3(.86,.083,.15)*right*next_door.y*pool((p-vec2(910.,283.))/vec2(91.,98.))*(.14+.34*edge);
	ink += vec3(.84,.38,.13)*next_door.x*right*pool((p-vec2(900.,165.))/vec2(86.,68.))*(.10+.28*edge);
	COLOR.rgb=ink;
}
