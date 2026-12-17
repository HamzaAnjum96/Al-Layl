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
varying vec2 site;

void vertex(){
	layout_data=round(COLOR*255.);
	site=VERTEX;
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
		float light = step(.676+.04*depth_wash+band*.13-family*.16,pick);
		light *= mix(1.,shade_open,step(.77,pulse));
		float fault = 0.;
		for(int i=0;i<8;i++) {
			if(outages[i] == code) { light=0.; fault=1.; }
		}
		vec2 q = fract(grid);
		vec2 footprint = max(fwidth(grid),vec2(.018));
		// A little filtering is enough to keep the dense lit grid legible
		// on a 360 px screen as the view drifts under the scope.
		vec2 aa = min(footprint*.47,vec2(.23));
		float broad = step(1.5,design);
		float profile = smoothstep(.24,.25,UV.x);
		float side = step(.65+mod(block,3.)*.08,UV.x);
		vec2 frame = vec2(.141+.052*broad,.182+.054*mod(design,2.));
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
		// Window twinkle runs on the mission clock. It freezes during pause.
		float wink = smoothstep(.92,.995,sin(clock*(.27+pick*.71)+seed));
		float flicker = .89+.23*wink;
		vec3 honey = mix(vec3(1.,.51,.35),vec3(1.,.892,.633),pulse);
		vec3 frost = mix(vec3(.216,.385,.75),vec3(.58,.83,1.),pulse);
		vec3 source = mix(honey,frost,step(.47+.31*family-depth_wash*.24,band));
		vec3 body = shade.rgb*(.89+profile*.09-side*.29);
		body += vec3(.054,.094,.21)*(1.-smoothstep(.012,.36,UV.x))*(1.-depth_wash*.45);
		float ribs = 1.-smoothstep(.021,.086,abs(q.x-.11));
		body += vec3(.042,.052,.098)*ribs*(.28+.72*broad)*(1.-side);
		body *= 1.-.12*step(.94,q.y);
		float fall = .18+.17*side+.24*smoothstep(.31,1.,UV.y);
		float distance_dim = .87-.21*depth_wash;
		float power = light*flicker*(1.-fall)*distance_dim*(.52+.66*pulse);
		vec3 glass = mix(body*.88,source,power*panes*1.27);
		vec3 building = mix(body,glass,inside);
		float glare = max(.0,1.-dot(d,d)*3.1);
		building+=source*(glare*glare*.25*power);
		// Silver on cornices, steam pooling in the lower streets.
		building+=vec3(.13,.18,.28)*(1.-smoothstep(.035,.16,grid.y));
		// Air in the gaps between the two banks of buildings.
		float depth=depth_wash*depth_wash;
		float mist=smoothstep(.32,1.,UV.y);
		float blue=.5+.5*sin(.039*site.x+UV.y*.6);
		vec3 haze=mix(vec3(.68,.50,.80),vec3(.31,.55,.98),blue);
		building=mix(building,haze,.15*depth+.26*mist);
		float glint=1.-smoothstep(.013,.099,1.-UV.x);
		building+=vec3(.16,.14,.28)*glint*(1.-UV.y);
		// Brighter, warmer ribs against the cobalt side of the tallest spire.
		if (block==20.) {
			float stripe=1.-smoothstep(.05,.125,d.x);
			float shaft=step(1.,tile.x)*step(tile.x,8.);
			building+=shaft*stripe*vec3(.77,.42,.15)*pow(1.-UV.y,6.)*(1.-inside*.77);
		}
		building+=vec3(.33,.39,.57)*flash*((.12+depth_wash*.37)+ribs*.13);
		building*=1.-fault*inside*.47;
		COLOR=vec4(building,1.);
	}
}
