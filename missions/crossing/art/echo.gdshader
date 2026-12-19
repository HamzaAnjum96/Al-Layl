shader_type canvas_item;
render_mode unshaded;
uniform float seconds;
uniform float lip;
uniform vec3 view;
uniform sampler2D grit : repeat_enable, filter_linear;
varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy;
}

void fragment() {
	// A broken reflection of the actual pose, greener in the shallows.
	// Viewport zoom and camera movement do not move its water pattern.
	vec2 p = (at - view.xy) * view.z - vec2(0.,690.);
	vec3 island = texture(grit, vec2(p.x*.0007,p.y*.004)).rgb;
	vec3 edge = texture(grit, vec2(p.x*.0006,p.y*.013)+seconds*vec2(.0005,.003)).rgb;
	float depth = 1.-smoothstep(5.,34.,p.y);
	float glaze = .28+.56*smoothstep(.17,.65,island.r*.37+edge.g*.63);
	float mask = depth * (1.-smoothstep(lip-2.,lip,p.x));
	COLOR = vec4((vec3(.014,.034,.095)+COLOR.rgb*.47)*(.74+.35*edge.b), COLOR.a*mask*glaze);
}
