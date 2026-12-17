// The letter and rig share the gatepost edge with picking.
uniform vec3 view = vec3(0.,0.,1.);
uniform float exit_jamb = 9999.;

bool covered(vec2 p) {
	return p.x >= exit_jamb;
}
