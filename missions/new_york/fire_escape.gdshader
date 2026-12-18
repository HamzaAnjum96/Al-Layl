shader_type canvas_item;
render_mode unshaded;

uniform float alley_lit;
uniform float time_s;
uniform float flash;
uniform float beam;
uniform vec2 slide;

void vertex() {
	vec2 p = VERTEX;
	p.y += step(1.5, UV.x) * dot(slide, vec2(p.x,1.));
	float rim = smoothstep(.2,.58,COLOR.b);
	float wet = .5+.5*sin(time_s*2.4+.039*p.x-.073*p.y);
	float hot = alley_lit*(1.-smoothstep(42.,256.,length(p-vec2(1455.,583.))));
	float passing = beam*(1.-smoothstep(.0,93.,abs(p.y-386.)));
	float moon = (1.-smoothstep(172.,515.,p.y))*(.8+flash);
	vec3 steel = COLOR.rgb*vec3(.78,.82,1.);
	steel += vec3(.18,.32,.66)*moon*(.037+.32*rim)*(.72+.64*wet);
	steel += vec3(.44,.52,.83)*(rim*.73+.067)*flash;
	steel += (hot*vec3(1.,.55,.14)+passing*vec3(.82,.58,.28))*(.033+rim*(.18+.42*wet));
	COLOR.rgb = steel;
}
