shader_type canvas_item;
render_mode unshaded;

uniform vec4 light : source_color;
uniform vec4 scene; // tungsten, lightning, searchlight, flare
uniform float seed;
uniform float breadth;
uniform vec3 line_light;
uniform vec4 tears[5]; // normalised point, shot time, active
uniform vec2 motion;
varying vec2 st;

void vertex() {
	st = VERTEX / vec2(108.,88.);
}

void fragment() {
	float detail = 1.-smoothstep(.46,1.14,fwidth(st.x)*108.);
	float side = step(.5,st.x);
	float u = min(st.x,1.-st.x)*108.;
	float v = st.y-.62;
	float drawn = step(40.,breadth);
	float gather = mix(.69+.94*v*v,1.,drawn);
	float lean = (2.*side-1.)*motion.x*smoothstep(.58,1.,st.y);
	float width = max(6.,breadth*gather+(1.-drawn)*lean*5.);
	float dist = u-width;
	float channel = u/width;
	float room = seed*.3+side*.44;

	// A curtain loop bunches at the tie. The long creases on a drawn
	// curtain drift out of phase a little as the loose fabric settles.
	float p = channel*mix(18.,29.,drawn)+.63*sin(5.*channel+room);
	p += .61*sin(room+st.y*1.7)-lean*(1.61-channel);
	float ridge = .5+.5*cos(p+.38*sin(p*1.78+room));
	float satin = ridge*ridge*ridge;
	float fold = .13+.52*ridge+.35*satin;
	float hem = 1.-smoothstep(.18,1.27,abs(dist));
	float piping = 1.-smoothstep(.12,.72,abs(dist+2.));
	float cut = 1.-smoothstep(-.21,.29,dist);

	// The deepest part of a fold goes to indigo, so that the edges
	// read in silhouette against the amber room. The face catches blue.
	float centre = smoothstep(.12,.85,channel);
	// Omit hidden fabric before evaluating silk, embroidery or tears.
	if (cut <= 0.) discard;
	float sheen = .45+.55*(1.-smoothstep(.03,.62,abs(st.y-.53)));
	vec3 silk = vec3(.15,.029,.102)+vec3(.41,.074,.013)*fold;
	float style = mod(seed,3.);
	vec3 dye = style<.5 ? vec3(.83,.69,.97) : (style<1.5 ? vec3(.52,.47,1.25) : vec3(1.,.81,.54));
	silk *= mix(vec3(1.),dye,detail);
	silk += light.rgb*sheen*fold*(.49*centre+.18);
	silk += vec3(.93,.47,.15)*(hem*.76+piping*.26);
	float band = (1.-smoothstep(.013,.026,abs(v)))*(1.-drawn);
	silk = mix(silk,vec3(1.,.57,.167)*(.62+.38*fold),band*.83);

	vec3 night = vec3(.027,.026,.092)+vec3(.055,.074,.179)*fold*sheen;
	night += vec3(.07,.12,.26)*hem*sheen;
	// Narrow grosgrain edging and a gilt diamond braid follow the pleats.
	// All ornament stays inside the same edge the shot test uses.
	if (detail > 0.) {
		float h = st.y*88.+.43*ridge;
		float trim = abs(dist+3.);
		float tassel = 1.-smoothstep(.8,1.33,trim+abs(mod(h,5.)-2.5)*.65);
		float cord = 1.-smoothstep(.11,.39,abs(trim-1.28));
		float selvedge = (.43*cord+.92*tassel)*(.36+.64*ridge);
		// The gold tieback passes in front and loops into a short fringe.
		float knot = abs(dist+3.35+motion.x*.11);
		float tie = 1.-smoothstep(.83,.95,knot*.58+abs(h-54.6)*.33);
		float end = 62.4+.38*sin(seed+motion.x);
		float braid = 1.-smoothstep(.15,.48,knot);
		float fringe = smoothstep(end-4.,end-3.2,h)*(1.-smoothstep(end+1.4,end+1.66,h));
		fringe *= 1.-smoothstep(.78,1.1,knot-.19*(h-end+2.));
		float tie_cord = braid * smoothstep(54.,55.,h)*(1.-smoothstep(end-1.8,end,h));
		float gold = mix(.28,.98,ridge);
		float threads = mix(.43,1.,.5+.5*cos(knot*7.+h*.29));
		float border = 1.-smoothstep(.11,.53,abs(abs(h-54.6)-1.77));
		float trim_light = gold*(.53*border + (.57+.43*threads)*max(tie_cord,fringe));
		vec3 tie_color = vec3(1.,.69,.25)*max(trim_light,tie);
		silk += detail*(1.-drawn)*tie_color*.84;
		silk += vec3(1.,.78,.33)*detail*selvedge*.82;
		night += vec3(.11,.13,.29)*detail*(selvedge+(1.-drawn)*trim_light);
		if (drawn > .5) {
			// Stars and linked lozenges run down the velvet panels.
			float x = channel*54.+.82*ridge;
			vec2 cell = abs(mod(vec2(x,h),vec2(12.,19.))-vec2(6.,9.5));
			float diagonal = cell.x + cell.y*.64;
			float shape = abs(diagonal-6.);
			float star = abs(min(cell.x*2.+cell.y*.33,cell.y*2.+cell.x*.55)-1.35);
			float weave = 1.-smoothstep(.1,.55,min(shape,star));
			vec3 silver = vec3(.18,.25,.53);
			night += silver * (.10*weave+.18*selvedge)*(.34+.66*ridge)*detail;
			float flash = smoothstep(0.,1.,scene.y+scene.z);
			night += detail*flash*weave*.27*silver;
		}
	}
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
	if (line_light.z > .0) {
		vec2 d = (st*vec2(108.,88.) - line_light.xy)*vec2(.022,.023);
		float glow = max(.0,1.-dot(d,d));
		col += line_light.z*glow*vec3(.86,.47,.14)*(.14+.52*fold+.47*hem);
	}
	col *= .51+.49*smoothstep(-.04,.29,st.y);

	// Keep each opening transparent and shootable for the rest of the run.
	if (motion.y>=0.) {
		for (int i=0; i<5; i++) {
			vec4 tear = tears[i];
			if (tear.w<=0.) break;
			vec2 d=st-tear.xy;
			if (abs(d.y)>.24) continue;
			float age=max(0.,motion.y-tear.z);
			float flutter=sin(age*19.)*(1.-smoothstep(0.,1.56,age));
			flutter+=motion.x*smoothstep(0.,.19,age)*.45;
			float rip=abs(d.x+.031*d.y+sin(d.y*37.)*.008+flutter*.009);
			float gap=(1.-smoothstep(.0,.24,abs(d.y)))*(.014+.041*smoothstep(0.,.35,age));
			float edge=rip-gap;
			if (edge<0.) discard;
			// A small glint on individual torn threads, no decal over the gap.
			if (gap>.0 && edge<.022) {
				float thread=.5+.5*cos(382.*d.y+float(i));
				col *= .55+smoothstep(.005,.022,edge)*.45;
				col += vec3(.58,.44,.31)*(.31+.69*thread)*(1.-smoothstep(.0,.012,edge));
			}
		}
	}
	COLOR=vec4(col,cut);
}
