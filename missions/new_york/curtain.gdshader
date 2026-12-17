shader_type canvas_item;
render_mode unshaded;

uniform vec4 light : source_color;
uniform vec4 scene; // tungsten, lightning, searchlight, flare
uniform float seed;
uniform float breadth;
uniform vec2 puncture;
uniform vec2 motion;
varying vec2 st;

void vertex() {
	st = VERTEX / vec2(108.,88.);
}

void fragment() {
	float side = step(.5,st.x);
	float u = min(st.x,1.-st.x)*108.;
	float v = st.y-.62;
	float age = max(0.,motion.y);
	float flutter = sin(age*19.)*(1.-smoothstep(0.,1.56,age));
	float drawn = step(40.,breadth);
	float gather = mix(.69+.94*v*v,1.,drawn);
	float width = max(6.,breadth*gather+motion.x*st.y*st.y*3.);
	float dist = u-width;
	float channel = u/width;
	float room = seed*.3+side*.44;

	// A curtain loop bunches at the tie. The long creases on a drawn
	// curtain drift out of phase a little as the loose fabric settles.
	float p = channel*mix(18.,29.,drawn)+.63*sin(5.*channel+room);
	p += .61*sin(room+st.y*1.7)+flutter*.54;
	float ridge = .5+.5*cos(p+.38*sin(p*1.78+room));
	float satin = ridge*ridge*ridge;
	float fold = .13+.52*ridge+.35*satin;
	float hem = 1.-smoothstep(.18,1.27,abs(dist));
	float piping = 1.-smoothstep(.12,.72,abs(dist+2.));
	float cut = 1.-smoothstep(-.21,.29,dist);

	// The deepest part of a fold goes to indigo, so that the edges
	// read in silhouette against the amber room. The face catches blue.
	float centre = smoothstep(.12,.85,channel);
	float sheen = .45+.55*(1.-smoothstep(.03,.62,abs(st.y-.53)));
	vec3 silk = vec3(.15,.029,.102)+vec3(.41,.074,.013)*fold;
	silk += light.rgb*sheen*fold*(.49*centre+.18);
	silk += vec3(.93,.47,.15)*(hem*.76+piping*.26);
	float band = (1.-smoothstep(.013,.026,abs(v)))*(1.-drawn);
	silk = mix(silk,vec3(1.,.57,.167)*(.62+.38*fold),band*.83);

	vec3 night = vec3(.027,.026,.092)+vec3(.055,.074,.179)*fold*sheen;
	night += vec3(.07,.12,.26)*hem*sheen;
	vec3 col = mix(night,silk,scene.x);
	// Filtered light through a vertical seam in one closed curtain.
	float seam = smoothstep(.87,1.,channel)*drawn*sheen;
	// Light cuts across the folded fabric through a narrow gap on the
	// right. The left curtain remains deep indigo.
	float slit = smoothstep(.89,.96,channel);
	float lining = smoothstep(.31,.44,scene.x)*drawn;
	vec3 leak = vec3(1.,.45,.128)*sheen*(.22+.53*fold);
	float strip = (.43*side+.57*slit)*smoothstep(.13,.37,channel);
	col = mix(col,mix(night,leak,strip),lining);
	col += scene.x*seam*vec3(.84,.32,.037)*(.27+.73*hem);
	col += vec3(.25,.39,.73)*fold*(scene.y+.49*scene.z);
	col += vec3(.57,.12,.026)*scene.w*fold*st.x;
	col *= .51+.49*smoothstep(-.04,.29,st.y);

	if (motion.y>=0.) {
		vec2 d=st-puncture;
		float rip=abs(d.x+.031*d.y+sin(d.y*37.)*.008+flutter*.009);
		float gap=(1.-smoothstep(.0,.24,abs(d.y)))*(.014+.041*smoothstep(0.,.35,age));
		if (abs(gap-rip)<.007 && gap>.0) col+=vec3(.33,.13,.05);
		if (rip<gap) cut*=.14;
	}
	COLOR=vec4(col,cut);
}
