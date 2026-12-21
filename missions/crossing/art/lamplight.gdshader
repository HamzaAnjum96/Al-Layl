shader_type canvas_item;
render_mode unshaded;

// The lamp sits behind the controls, on its own tower. Share one low-cost
// radial field between the watchman's cloth, copper rim and stone coping.
// Keep the windows below the brackets on their own warm circuit.
uniform vec2 origin;
uniform vec3 view;
uniform vec3 emission;
uniform float pan;
uniform float coil;
uniform vec4 fold;
uniform vec4 brass;
uniform float drawtube;
varying vec2 lamp;

void vertex() {
	lamp = ((MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy - view.xy)*view.z - origin;
}

void fragment() {
	vec3 ink = COLOR.rgb;
	float mask = 1.-smoothstep(52.,111.,lamp.y);
	vec2 p = lamp * vec2(.007,.011);
	float direct = 1.-smoothstep(.15,1.12,length(p));
	float top = 1.-smoothstep(38.,47.,lamp.y);
	// Grazing reflections move across the capstone as the yoke turns.
	// The warm pinstripes follow the spill, the moonlit return stays put.
	float coping = 1.-smoothstep(1.,5.,abs(lamp.y-41.));
	float sweep = lamp.x-40.*pan;
	float flare = 1./(1.+.0015*sweep*sweep);
	float spec = 1.-smoothstep(.26,1.,abs(lamp.y-42.3+.022*abs(lamp.x)));
	float key = direct * (.37+.63*top);
	// A falloff across the head cloth and sleeve gives the guard a clear
	// dark side without lifting any facial detail from the silhouette.
	float value = dot(ink,vec3(.27,.56,.17));
	float lit = smoothstep(.09,.54,value);
	float metal = smoothstep(.18,.69,ink.r-ink.b*.35);
	vec3 shade = ink * vec3(.63,.78,1.04);
	shade += lit * vec3(.018,.047,.12);
	shade *= 1.-metal*.27;
	vec3 warm = emission * (key*(.10+.58*lit+.61*metal)+coping*(.22*direct+.49*flare));
	warm += emission*spec*flare*.58;
	shade *= 1.-.19*coping*flare*emission.r;
	// Only the operator's plane lies outside the barrel and above the
	// parapet here. Project the sleeve away from the working lens,
	// and keep a cold highlight on the raised shoulder in darkness.
	if (abs(lamp.x)>37. && lamp.y<38.) {
		vec2 span = fold.zw - fold.xy;
		vec2 to_pixel = lamp - fold.xy;
		float t = clamp(dot(to_pixel,span)/max(1.,dot(span,span)),0.,1.);
		vec2 edge = to_pixel - t*span;
		vec2 shadow_offset = vec2(11.*sign(fold.x),4.);
		float occlusion = 1.-smoothstep(4.,12.,length(edge-shadow_offset));
		warm *= 1.-.85*occlusion;
		float silk = smoothstep(.04,.25,ink.b)*smoothstep(.12,.43,value);
		float edge_light = 1.-smoothstep(0.,3.,abs(edge.y+6.));
		float shoulder = 1.-smoothstep(6.,25.,length(edge));
		shade += vec3(.11,.19,.31)*silk*edge_light*shoulder;
		float band = abs(dot(to_pixel, vec2(.42*sign(fold.x),.87))+13.+pan*14.);
		shade += vec3(.16,.23,.32)*silk*(1.-smoothstep(0.,4.8,band));
	}
	// The brass throws a short band of shade away from the lamp.
	// Its blue glass reflects the sky even if this circuit is cut.
	if (drawtube > .001 && lamp.y < 39.) {
		vec2 tube = brass.zw-brass.xy;
		vec2 hand = lamp-brass.xy;
		float u = clamp(dot(hand,tube)/max(1.,dot(tube,tube)),-.42,1.);
		vec2 delta = hand-u*tube;
		float side = sign(fold.x);
		float stripe = 1.-smoothstep(4.,10.,length(delta-vec2(7.*side,-8.)));
		float lens = 1.-smoothstep(1.,10.,length(lamp-brass.zw));
		float core = 1.-smoothstep(2.,6.,length(delta));
		warm *= 1.-drawtube*(.56*stripe+.36*core);
		shade += drawtube*lens*vec3(.07,.32,.47)*(.23+lit);
		shade += emission*drawtube*metal*core*.3*smoothstep(.0,4.,delta.y);
	}
	shade += warm*(.24+.76*smoothstep(.05,.22,value));
	// Heat stays inside the reflector and across the wet sill. No beam
	// or projected light remains on the courier's plane.
	float residual = coil * (1.-smoothstep(12.,65.,length(lamp)));
	shade += residual * vec3(1.,.32,.07) * (.075+.29*metal+.24*lit+.42*coping);
	COLOR.rgb = mix(ink,shade,mask);
}
