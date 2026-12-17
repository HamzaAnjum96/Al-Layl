shader_type canvas_item;
render_mode unshaded;

// Each indexed quad carries its own dimensions and persistent building ID.
// Only these time, storm and cut circuits change during the mission.
uniform vec4 shade : source_color;
uniform float depth_wash;
uniform float flash = 0.;
uniform float clock = 0.;
uniform float outages[8];
uniform bool ids = false;
varying vec4 layout_data;
varying float altitude;

void vertex(){
	layout_data=round(COLOR*255.);
	altitude=VERTEX.y;
}

float permute(float k) {
	// Exact small integers even on mobile highp floats.
	float n = mod(k, 997.);
	return mod(n*n*7.+61.*n, 1031.)/1031.;
}

void fragment() {
	vec2 grid = UV * layout_data.zy;
	vec2 tile = floor(grid);
	float block = layout_data.x;
	float floor_no = layout_data.y - tile.y;
	float col = 1.+tile.x;
	vec3 address = vec3(block,floor_no,col);
	float code = dot(address, vec3(65536.,256.,1.));
	if (ids) {
		COLOR = vec4(address/255.,1.);
	} else {
		float design = 255.-layout_data.w;
		float seed = dot(address,vec3(197.,337.,181.));
		float pick = permute(seed+29.);
		float pulse = permute(seed+547.);
		float band = permute(block*39.+floor_no*13.);
		float family = permute(block*94.+col*155.);
		float pace = fract(.053*clock + pulse*7.13);
		float shade_open = smoothstep(.03,.13,pace)*(1.-smoothstep(.77,.97,pace));
		float light = step(.453+.15*depth_wash+band*.13-family*.16,pick);
		light *= mix(1.,shade_open,step(.77,pulse));
		for(int i=0;i<8;i++) {
			if(outages[i] == code) { light=0.; }
		}
		vec2 q = fract(grid);
		vec2 footprint = max(fwidth(grid),vec2(.018));
		// A little filtering is enough to keep the dense lit grid legible
		// on a 360 px screen as the view drifts under the scope.
		vec2 aa = min(footprint*.47,vec2(.23));
		float broad = step(1.5,design);
		float profile = smoothstep(.24,.25,UV.x);
		float side = step(.65+mod(block,3.)*.08,UV.x);
		vec2 frame = vec2(.225+.068*broad,.26+.056*mod(design,2.));
		vec2 d = abs(q-.5);
		vec2 window_mask = 1.-smoothstep(frame-aa,frame+aa,d);
		float inside = window_mask.x*window_mask.y;
		float blind = .18+.59*permute(seed+64.);
		float floor_light = smoothstep(blind-.02,blind+.028,q.y);
		float curtain = smoothstep(.1,.33,d.x+(.3*pulse-.15));
		float slat = smoothstep(.19,.24,abs(fract(q.y*6.)-.5));
		float detail = 1.-smoothstep(.026,.19,footprint.y);
		float panes = 1.-detail*(1.-smoothstep(.012,.034,d.x))*.61*broad;
		if(pulse<.32){
			panes *= mix(.48-detail*slat*.24,1.,floor_light);
		} else if(pulse<.58) {
			panes *= 1.-curtain*.53;
		}
		float flicker = .94+.06*sin(clock*2.+seed);
		vec3 honey = mix(vec3(.85,.33,.126),vec3(1.,.843,.57),pulse);
		vec3 frost = mix(vec3(.12,.28,.56),vec3(.45,.84,.96),pulse);
		vec3 source = mix(honey,frost,step(.40+.4*family,band));
		vec3 body = shade.rgb*(.89+profile*.09-side*.29);
		body += vec3(.074,.079,.173)*(1.-smoothstep(.012,.36,UV.x))*(1.-depth_wash*.45);
		float ribs = 1.-smoothstep(.021,.086,abs(q.x-.11));
		body += vec3(.066,.07,.142)*ribs*(.31+.69*broad)*(1.-side);
		body *= 1.-.23*step(.94,q.y);
		float fall = .14+.07*side+.47*smoothstep(.31,1.,UV.y);
		float power = light*flicker*(1.-fall)*(.97-.57*depth_wash);
		vec3 glass = mix(body*.64,source,power*panes*1.06);
		vec3 building = mix(body,glass,inside);
		float glare = max(.0,1.-dot(d,d)*4.);
		building+=source*(glare*glare*.14*power);
		// Silver on cornices, steam pooling in the lower streets.
		building+=vec3(.21,.29,.52)*(1.-smoothstep(.035,.16,grid.y));
		float mist = smoothstep(272.,744.,altitude)*(.17+.36*depth_wash);
		building=mix(building,vec3(.231,.278,.515),mist);
		building+=vec3(.33,.39,.57)*flash*((.12+depth_wash*.37)+ribs*.13);
		COLOR=vec4(building,1.);
	}
}
