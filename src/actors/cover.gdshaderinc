// The letter and rig share these stage-space half planes with picking.
uniform vec3 view = vec3(0.,0.,1.);
uniform float exit_jamb = 9999.;
uniform bool in_cab = false;
uniform vec3 cab[6];
uniform float glass = 0.;

bool covered(vec2 p) {
	if (p.x >= exit_jamb) return true;
	if (in_cab) {
		for (int i = 0; i < 6; i++) {
			if (dot(cab[i],vec3(p,1.)) < 0.) return true;
		}
	}
	return false;
}
