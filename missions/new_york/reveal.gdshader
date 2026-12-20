shader_type canvas_item;
render_mode unshaded;
#include "res://missions/new_york/reveal.gdshaderinc"
uniform vec3 line_light;
void vertex(){
	pane = local_point(MODEL_MATRIX * vec4(VERTEX,0.,1.));
}
void fragment(){
	if (covered(pane)) discard;
	if (line_light.z > .0) {
		// Guest, sash and stop share this material. Catch the highlights
		// along the shoulder without lifting the deepest silhouette ink.
		vec2 d = pane-line_light.xy;
		vec2 radius = d*vec2(.021,.023);
		float glow = max(.0,1.-dot(radius,radius));
		float rim = smoothstep(.10,.48,COLOR.r);
		float bead = 1.-smoothstep(.28,1.2,abs(pane.y-85.7));
		float wet = bead*(1.-smoothstep(1.,24.,abs(d.x+5.)));
		COLOR.rgb += vec3(1.,.57,.18)*line_light.z*(glow*glow*.53*rim+wet*.92);
	}
}
