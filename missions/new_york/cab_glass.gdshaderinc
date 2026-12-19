// A compressed, convex image of the elevated line, shared by the side
// glass and its wet street double. The nearest window and the end lamps
// have distinct positions. A dark train lens leaves the saloon lit.
vec3 carriage_image(vec2 p, vec2 route, vec2 markers) {
	float dx = p.x-113.;
	float crown = p.y+68.-.046*dx+.0015*dx*dx;
	float phase = route.x + dx*4.1 - 1.63*crown;
	float car = mod(phase,440.)*(456./440.);
	float frame = smoothstep(11.,29.,car)*(1.-smoothstep(420.,444.,car));
	float row = mod(car-90.,165.);
	float seat = (1.-smoothstep(9.,14.,abs(mod(row,29.)-14.5)))*
		(1.-smoothstep(111.,119.,row))*smoothstep(84.,91.,car);
	float door = 1.-smoothstep(5.,10.,abs(abs(row-138.)-10.));
	float pane = 1.-smoothstep(1.3,4.3,abs(crown));
	float edge = 1.-smoothstep(.27,1.04,abs(crown+5.));
	float light = (.18+.89*seat+.64*door)*pane;
	vec3 local = vec3(1.,.59,.21)*light+vec3(.54,.74,1.)*edge*.58;
	float head = 1.-smoothstep(2.,39.,abs(phase-11.));
	float tail = 1.-smoothstep(2.,37.,abs(phase-2631.));
	vec3 beam = vec3(1.,.84,.51)*markers.x*head+vec3(1.,.083,.028)*markers.y*tail;
	return route.y*frame*local + beam*(.32+1.14*pane);
}
