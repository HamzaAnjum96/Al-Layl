shader_type canvas_item;
render_mode unshaded;

// Each indexed quad carries its own dimensions and persistent building ID.
// Damage records keep the address and the fragment offset within its cell.
uniform vec4 shade : source_color;
uniform float depth_wash;
uniform float flash = 0.;
uniform float clock = 0.;
uniform float calls[5];
uniform float listening_until = -1.;
uniform vec3 fractures[5];
uniform int fracture_count = 0;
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
		float light = step(.725+.027*depth_wash+band*.084-family*.14,pick);
		light *= mix(1.,shade_open,step(.77,pulse));
		vec2 q = fract(grid);
		vec2 footprint = max(fwidth(grid),vec2(.018));
		// A little filtering is enough to keep the dense lit grid legible
		// on a 360 px screen as the view drifts under the scope.
		vec2 aa = min(footprint*.47,vec2(.23));
		float broad = step(1.5,design);
		float profile = smoothstep(.14,.26,UV.x);
		float wing = round((.58+.056*mod(block,4.))*layout_data.z)/layout_data.z;
		float side = step(wing,UV.x);
		float corner = max(0.,UV.x-wing)/(1.-wing);
		vec2 frame = vec2(.134+.049*broad, .108+.025*mod(design,2.));
		if(block==20.) frame = vec2(.133,.208);
		vec2 d = abs(q-.5);
		vec2 window_mask = 1.-smoothstep(frame-aa,frame+aa,d);
		float inside = window_mask.x*window_mask.y;
		float tenant = permute(seed+64.);
		float blind = .21+.5*tenant;
		float floor_light = smoothstep(blind-.02,blind+.028,q.y);
		float curtain = smoothstep(.1,.33,d.x+(.3*pulse-.15));
		float slat = smoothstep(.19,.24,abs(fract(q.y*6.)-.5));
		float detail = 1.-smoothstep(.026,.19,footprint.y);
		float panes = 1.-detail*(1.-smoothstep(.012,.034,d.x))*.61*broad;
		if(pulse<.32) {
			panes *= mix(.48-detail*slat*.24,1.,floor_light);
		} else if(pulse<.58) {
			panes *= 1.-curtain*.54;
		}
		float wink = smoothstep(.92,.995,sin(clock*(.27+pick*.71)+seed));
		float flicker = .89+.23*wink;
		vec3 honey = mix(vec3(1.,.55,.39),vec3(1.,.906,.706),pulse);
		vec3 frost = mix(vec3(.40,.50,.89),vec3(.75,.90,1.),pulse);
		vec3 source = mix(honey,frost,step(.46+.29*family-depth_wash*.13,band));
		// Deco pilasters and the rhythm of shallow window recesses.
		float ribs = 1.-smoothstep(.018,.084,abs(q.x-.14));
		float panel = smoothstep(.26,.36,d.x);
		float recess = 1.-smoothstep(.14,.37,d.y);
		float cornice = 1.-smoothstep(.016,.08,abs(grid.y-.12));
		float roof = 1.-smoothstep(.0,.33,UV.y);
		float edge = 1.-smoothstep(.0,.033,abs(UV.x-wing));
		float left = 1.-smoothstep(.0,.054,UV.x);
		// Each tower has a moonlit face and a receding return. The
		// upper storeys face clear sky, the lower ones are in the
		// hard shadow of their neighbours across the avenue.
		float shadow = smoothstep(.44,.46,UV.y+.37*UV.x+side*.24);
		float spill = smoothstep(.43,1.,UV.y)*(.58+.3*sin(site.x*.19+site.y*.05));
		float elevation = .43+.3*permute(block*212.);
		vec3 body = shade.rgb*(.97+profile*.13-side*.59+corner*.11+.23*permute(27.*block));
		body *= 1.-shadow*elevation*.39;
		body += mix(vec3(.04,.04,.10),vec3(.126,.196,.31),roof)*(1.-side)*.26;
		body += vec3(.28,.119,.102)*spill;
		body += vec3(.15,.09,.14)*(1.-smoothstep(.0,.084,abs(UV.x-wing)))*roof;
		body += vec3(.033,.071,.152)*exp(-UV.x*6.)*(1.-depth_wash*.68);
		body += vec3(.031,.037,.062)*ribs*(.36+.6*broad)*(1.-side);
		body += vec3(.03,.036,.075)*(panel-.48*recess);
		body += (left+edge*.64)*vec3(.145,.128,.219)*(.11+.55*roof);
		body += vec3(.101,.113,.16)*cornice;
		body *= 1.-.082*step(.94,q.y);
		if (block==20.) {
			// Floodlights grazing a few piers down from the observation deck.
			float shaft=step(1.,tile.x)*step(tile.x,8.);
			float gold=(1.-smoothstep(.016,.19,d.x))*shaft + .12*panel;
			vec3 copper=mix(vec3(.164,.113,.311),vec3(.81,.5,.22),roof);
			body+=gold*copper*pow(1.-UV.y,5.)*(1.-inside*.81);
		}
		// Street uplights graze the flutes on the stainless tower.
		if (block==19.) {
			float trace=step(0.91,cos(6.283185*grid.x));
			body+=vec3(.255,.345,.502)*roof*(.26+.37*trace)*(1.-side*.61);
		}
		float fall = .06+.23*side+.19*smoothstep(.15,1.,UV.y);
		float power = light*flicker*(1.-fall)*(1.-.29*depth_wash)*(.68+.76*pulse);
		// Only permanently dark flats on the far side of the bridge.
		// Add source light before the existing pane, air and halo passes.
		if(clock < listening_until && block <= 37. && pick < .20 && pulse > .48) {
			float age = clock-calls[int(tenant*5.)];
			float wait = .39+.91*family+.48*band;
			float wake = smoothstep(wait,wait+.24,age)*(1.-smoothstep(2.13+pulse,3.8+band,age));
			for (int i=0; i<fracture_count; i++) {
				if(fractures[i].x == code) wake = 0.;
			}
			source = mix(vec3(1.,.51,.24),vec3(1.,.84,.52),band);
			power = wake*(1.-fall)*(1.-.24*depth_wash)*(.83+.64*pulse);
		}
		vec3 glass = mix(body*.87,source,min(1.,power*panes*1.3));
		vec3 building = mix(body,glass,inside);
		vec2 lens = (q-.5)*vec2(.93,1.23);
		float glow = max(.0,1.-dot(lens,lens)*3.1);
		building += source*glow*glow*power*.319;
		// Reflected street light drifts upwards. Far roofs pass into
		// the same air colour as the eastern horizon.
		float mist=smoothstep(443.,652.,site.y);
		float haze_layer = depth_wash*depth_wash;
		float altitude = 1.-smoothstep(.05,.9,UV.y);
		float amber = smoothstep(.06,.99,1.-abs(site.x-352.)*.006);
		float bank = (1.-smoothstep(.18,.81,depth_wash))*.5;
		float shaft = .48+.49*sin(.031*site.x+site.y*.014);
		float violet=.5+.5*sin(site.x*.022+.35+UV.y*.3);
		vec3 vapour=mix(vec3(.319,.466,.938),vec3(.492,.443,.868),violet);
		vapour += amber*vec3(.136,.016,.024)*altitude;
		vapour += shaft*vec3(.081,.042,.066)*mist;
		float feather=.024+.28*haze_layer+.28*mist*(1.-bank);
		building=mix(building,vapour,feather*(1.-inside*.46));
		building+=vec3(.33,.39,.57)*flash*((.12+depth_wash*.37)+ribs*.13);
		// Only the glass catches the bright edge of a fracture. Light
		// through the blind and the surrounding halo remain independent.
		if (fracture_count > 0 && inside > .0) {
			for (int i=0; i<fracture_count; i++) {
				if (fractures[i].x == code) {
					vec2 v = (q-fractures[i].yz)/frame;
					float r = length(v);
					float w = clamp(max(footprint.x,footprint.y)*2.5,.05,.42);
					float chip = 1.-smoothstep(.18,.22+w,r);
					float streak = min(abs(v.x+v.y*.47), abs(v.y-v.x*.58));
					streak = min(streak,abs(v.y+v.x*1.47+.09));
					float rays = (1.-smoothstep(.34,1.18,r))*inside;
					float glint = 1.-smoothstep(.0,.04+w,streak);
					// At high power the broken edge has a fine blue bevel.
					float bevel = (1.-smoothstep(.0,.08+w,abs(streak-.13)))*smoothstep(.16,.39,r);
					building = mix(building,vec3(.17,.25,.53),.59*bevel*rays);
					building = mix(building,vec3(.74,.93,1.),max(.86*chip*inside,.85*glint*rays));
				}
			}
		}
		COLOR=vec4(building,1.);
	}
}
