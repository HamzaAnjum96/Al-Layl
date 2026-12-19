#ifndef NIGHT_GLASS
uniform sampler2D depth_field : hint_default_black, filter_linear, repeat_disable;
uniform vec2 focus_pull;
#endif
uniform vec2 view_size;
uniform vec2 centre;
uniform float scope;
uniform float optic_scale = 1.0;
uniform float flash;
uniform float wet;
uniform float clock;
// Projected impact xy, monochrome weight and flat ink switch.
uniform vec4 strike;

vec3 read_scene(vec2 p) {
	return textureLod(scene, p, 0.0).rgb;
}

float luminance(vec3 rgb) {
	return dot(rgb, vec3(0.28, 0.58, 0.14));
}

// One compact reconstruction pass. Four bilinear reads straddle the center
// texel so that even a 45-degree staircase gets some cross-edge coverage.
vec3 smooth_edge(vec2 uv, vec2 dx) {
	vec3 center = read_scene(uv);
#ifndef NIGHT_GLASS
	// No screen mip generation on the quay or bridge. In a defocused
	// region, spend the edge filter's five reads on a soft diagonal disc.
	if (focus_pull.y > 0.) {
		float separation = abs(texture(depth_field, uv).r - focus_pull.x);
		float iris = smoothstep(.10,.46,separation) * focus_pull.y;
		if (iris > .01) {
			vec2 offset = max(dx*.8, vec2(.72+iris*1.56)/view_size);
			vec2 a = offset * vec2(.93,.42);
			vec2 b = offset * vec2(-.42,.93);
			vec3 average = (read_scene(uv+a) + read_scene(uv-a)
				+ read_scene(uv+b) + read_scene(uv-b)) * .25;
			return mix(center, average, .22 + .56*iris);
		}
	}
#endif
	vec2 r = dx * .68;
	vec3 nw = read_scene(uv - r);
	vec3 ne = read_scene(uv + vec2(r.x,-r.y));
	vec3 sw = read_scene(uv + vec2(-r.x,r.y));
	vec3 se = read_scene(uv + r);
	vec4 l = vec4(luminance(nw), luminance(ne), luminance(sw), luminance(se));
	float low = min(min(l.x,l.y),min(l.z,l.w));
	float high = max(max(l.x,l.y),max(l.z,l.w));
	float span = high-low;
	if (span < .03) {return center;}
	// Follow long boundaries or reduce to a local footprint at a corner.
	// Don't lengthen a stroke across a lapel, seal or thin gold inlay.
	vec2 edge = vec2(l.z+l.w-l.x-l.y, l.x+l.z-l.y-l.w);
	vec2 ray = edge / (max(abs(edge.x),abs(edge.y)) + .012);
	vec2 sample_at = ray * dx * 1.35;
	vec3 tangent = (read_scene(uv+sample_at) + read_scene(uv-sample_at))*.5;
	vec3 footprint = (nw+ne+sw+se)*.25;
	float slope = min(abs(ray.x),abs(ray.y));
	float coverage = smoothstep(.03,.14,span);
	vec3 filtered = mix(tangent,footprint,.30+.46*slope);
	// At 1× a cuff or scarf trim can cover a single pixel on a phone.
#ifdef NIGHT_GLASS
	// Rain and rails occupy less than one pixel on a phone. Keep the
	// diagonal coverage when taking a photograph without the scope.
	return mix(center,filtered,coverage*mix(.47,.63,scope));
#else
	return mix(center,filtered,coverage*mix(.33,.63,scope));
#endif
}

// A film of water on the outer glass. Cells belong to the scope itself,
// so panning never moves a drop over the aim point. Only the annulus
// needs a refraction sample, and only inside a bead.
vec3 dew(vec2 p, vec2 uv, vec3 base, float amount) {
	vec2 grid = p / vec2(81., 132.);
	vec2 cell = floor(grid);
	vec3 h = fract(vec3(cell.xyx)*vec3(.1031,.1030,.0973));
	h += dot(h,h.yzx + 33.33);
	h = fract((h.xxy+h.yzz)*h.zyx);
	float phase = fract(clock * (.139 + h.x*.087) + h.z);
	float moving = smoothstep(.43, 1., phase);
	float alpha = amount*smoothstep(.03,.22,phase)*(1.-smoothstep(.8,.99,phase));
	vec2 centre_uv = vec2(.21 + h.y*.58, .17+.33*h.z);
	vec2 d = (fract(grid)-centre_uv)*vec2(81.,132.);
	d.y -= moving*(39.+h.y*22.);
	d.x += moving*(h.z-.5)*13.;
	float radius = 2.4 + 6.8*h.x*h.x;
	vec2 q = d/radius;
	q.y *= .92-.36*moving;
	q.x *= 1.-.18*clamp(q.y,-1.,1.);
	float r = dot(q,q);
	float trail = (1.-smoothstep(.1,2.3,abs(d.x)))*moving*
		smoothstep(-52.*moving-1.,-10.*moving,d.y)*(1.-smoothstep(-12.,-3.,d.y));
	vec3 color = base + vec3(.19,.25,.37)*alpha*trail;
	if (r < 1.24) {
		vec3 env = read_scene(uv + (vec2(.004,-.009)-q*vec2(.013,.027)));
		float arc = smoothstep(.40,1.1,r);
		vec2 highlight = q + vec2(.29,.42);
		float spec = 1.-smoothstep(.001,.095,dot(highlight,highlight));
		env = mix(base,env,.47) * (.92-.55*arc);
		env += vec3(.42,.6,.9)*(arc*max(.0,q.y)+.83*spec);
		color = mix(color,env,alpha*(1.-smoothstep(.81,1.24,r)));
	}
	return color;
}

// The white plate replaces the lens for just two or three frames. Read
// the live, clipped artwork once. No scene copy or full-screen bloom.
vec3 woodcut(vec3 rgb, vec2 d) {
	float value = luminance(rgb);
	float paper = smoothstep(.073,.094,value) * (1.-smoothstep(.515,.575,value));
	// Drop out midtone masonry in the light. Use broken black shapes
	// on bright panes, lamp glass and sky, with solid black figures.
	float radius = length(d);
	paper *= 1.-smoothstep(.32,.46,value)*.80*smoothstep(510.,850.,radius);
	vec3 ink = vec3(.014,.008,.019);
	vec3 page = mix(ink,vec3(1.,.995,.972),paper);
	float theta = atan(d.y,d.x+.00001);
	float angle = theta*3.+.8;
	float petals = pow(abs(cos(angle)),14.);
	float barbs = pow(abs(cos(5.*theta+.23)),36.);
	float speed = pow(abs(sin(theta*15.+.42)),50.);
	float red = 1.-smoothstep(13.,16.,radius-111.*petals-74.*barbs-86.*speed);
	float slash = abs(d.y+.215*d.x);
	red += (1.-smoothstep(.85,2.95,slash))*(1.-smoothstep(96.,312.,radius));
	// An ivory puncture at the exact impact, even on black targets.
	page = mix(page,vec3(.87,.012,.022),clamp(red,0.,1.));
	return mix(vec3(1.),page,smoothstep(4.,6.,radius));
}

vec3 red_wash(vec3 col,vec2 d) {
	float y = luminance(col);
	float dye = smoothstep(.09,.29,col.r-max(col.g,col.b)*1.4)*(1.-smoothstep(.26,.55,col.g));
	float radius = length(d);
	float pinpoint = 1.-smoothstep(16.,76.,radius);
	vec3 print_ink = vec3(smoothstep(.026,.91,y));
	vec3 crimson = vec3(.93,.021,.049)*(.47+.72*col.r);
	return mix(print_ink,crimson,max(dye,pinpoint*smoothstep(.27,.81,y)));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 point = UV * view_size;
	vec3 col;
	if (strike.w > .5) {
		col = woodcut(read_scene(uv),point-strike.xy);
	} else {
		col = smooth_edge(uv,SCREEN_PIXEL_SIZE);
		// Indigo in the deep shadows and slightly separated gold highlights.
		float y = luminance(col);
		vec3 grade = col + (col-.43)*vec3(.065,.055,.03);
		grade += vec3(.013,.02,.055)*(1.-smoothstep(.04,.25,y));
		col = mix(grade,col,smoothstep(.68,.99,y));
		float margin = smoothstep(.26,.71,length((UV-.5)*vec2(.98,1.08)));
		#ifdef NIGHT_GLASS
		col = night_print(col, uv, margin, SCREEN_PIXEL_SIZE, view_size);
#else
		col *= 1. - margin * vec3(.24,.19,.098);
#endif
		if (scope > .001) {
			vec2 d = (point-centre)/optic_scale;
			float r = length(d);
			float aa = max(.64,fwidth(r)*.68);
			float rim = smoothstep(330.,534.,r);
			float field = 1.-smoothstep(531.-aa,531.+aa,r);
			vec3 outer = vec3(.008,.013,.049) + col*vec3(.15,.164,.252);
			vec3 lens = col*(1.025-.38*rim*rim);
			vec2 unit = d/max(1.,r);
			float sky = max(0.,dot(unit,vec2(-.72,-.68)));
			float ember = max(0.,dot(unit,vec2(.92,.35)));
			lens += rim*rim*(vec3(.037,.113,.212)*sky+vec3(.095,.057,.016)*ember);
			if(wet > .01 && r > 304. && r < 535.) {
				lens = dew(d,uv,lens,wet*smoothstep(304.,417.,r)*.82);
			}
			// Stepped, blackened brass housing. These glints are drawn in
			// screen space so they retain a consistent weight at both powers.
			vec3 barrel = vec3(.012,.013,.042);
			float lip = (1.-smoothstep(.9,1.+aa,abs(r-532.)));
			float thread = (1.-smoothstep(.44,.6+aa,abs(r-539.)));
			float edge = (1.-smoothstep(.85,1.+aa,abs(r-547.)));
			barrel += (lip+thread*.44+edge*.8) * (vec3(.22,.162,.098)
				+ vec3(.65,.58,.39)*pow(sky,6.) + vec3(.57,.32,.13)*pow(ember,8.));
			vec3 housing = mix(barrel,outer,smoothstep(551.-aa,551.+aa,r));
			col = mix(col,mix(housing,lens,field),scope);
		}
		col += vec3(.35,.162,.051)*flash*(.73+margin);
		if (strike.z > .001) {
			col = mix(col,red_wash(col,point-strike.xy),strike.z);
		}
	}
	COLOR = vec4(col, 1.);
}
