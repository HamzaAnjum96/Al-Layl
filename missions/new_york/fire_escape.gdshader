shader_type canvas_item;
render_mode unshaded;

uniform vec4 windows[3];
uniform float sconce;
uniform float time_s;
uniform float flash;
uniform float beam;
uniform float drop;

void vertex() {
	vec2 p = VERTEX + vec2(0., step(1.5,UV.x)*drop);
	float height = clamp(floor((p.y+5.)/142.),0.,2.);
	vec2 delta = p-vec2(61.,111.+142.*height);
	float room = 1.-smoothstep(7.,116.,length(delta*vec2(.94,1.2)));
	vec3 power = room * windows[int(height)].rgb;
	float hot = 1.-smoothstep(8.,113.,length(p-vec2(21.,547.)));
	power += vec3(1.,.47,.14)*sconce*hot;
	float passing = beam*(1.-smoothstep(.0,93.,abs(p.y-386.)));
	float rim = smoothstep(.08,.47,COLOR.b);
	float wet = .5+.5*sin(time_s*2.4+.039*p.x-.073*p.y);
	float moon = (1.-smoothstep(-41.,41.,p.x))*(.8+flash);
	vec3 steel = COLOR.rgb*vec3(.78,.82,1.);
	steel += vec3(.18,.32,.66)*moon*(.037+.42*rim)*(.72+.64*wet);
	steel += vec3(.44,.52,.83)*(rim*.73+.067)*flash;
	steel += (power+passing*vec3(.82,.58,.28))*(.066+rim*(.38+.67*wet));
	COLOR.rgb = steel;
}
