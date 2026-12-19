shader_type canvas_item;
render_mode unshaded;

// Time, lightning, hotel marquee, trestle lamp. No TIME built-in here:
// every reflection holds on the very same frame as the paused street.
uniform vec4 weather;
uniform vec2 beams;
// Train distance from the cab, passing weight and camera drift.
uniform vec3 track;
uniform vec3 glint; // train headlamp, rear marker, roof sign
uniform float lean;

float soft(float d, float r) {
	float t = d / r;
	float u = max(0., 1. - t*t);
	return u*u;
}

float spot(vec2 p, vec2 size) {
	vec2 u = p / size;
	float c = max(0., 1. - dot(u,u));
	return c*c;
}

float random(vec2 p) {
	vec3 v = fract(p.xyx * vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

void fragment() {
	vec2 p = UV * vec2(268.,88.) - vec2(10.,87.);
	float x = p.x, y = p.y;
	float t = weather.x;
	float flash = weather.y;
	float hotel = weather.z;
	float lamp = weather.w;
	float shimmer = sin(.82*t) + .45*sin(1.56*t);
	float amber = hotel*(.91+.06*sin(2.7*t)+.03*sin(4.31*t));
	float lantern = lamp*(.91+.07*sin(3.8*t)+.02*sin(7.6*t));
	vec3 sugar = vec3(1.,.65,.28);
	vec3 sky = vec3(.42,.63,1.);
	vec3 white = vec3(1.,.89,.67);
	vec3 enamel = COLOR.rgb;
	float glass = smoothstep(.04,.19,enamel.b - enamel.r) * smoothstep(52.,55., -y);
	float up = smoothstep(12.,79.,-y);

	// The chassis is in blue street shadow. Fill from the hotel falls off
	// towards the back and the river lantern picks out the opposite side.
	float courtyard = amber * smoothstep(-10.,217.,x);
	float wharf = lantern * (1.-smoothstep(12.,166.,x));
	float floor_fill = (1. - smoothstep(10.,42.,-y)) * (.7+.3*sin(.13*x+shimmer));
	vec3 light = vec3(.31,.39,.68) + vec3(.08,.11,.16)*up;
	light += vec3(.53,.38,.2)*courtyard + vec3(.48,.3,.18)*wharf;
	light += vec3(.21,.1,.04)*floor_fill*(amber + wharf);
	vec3 coat = enamel * light;

	// Reflected light from the lobby and bridge on convex panels. The
	// image bows out across each door and breaks at the window mullions.
	float dx = (x-108.)*.025;
	float bow = dx*dx*3.1;
	float roll = x + lean*85. + shimmer*.65 + track.z*4.;
	float wall = roll + (y+39.)*.31 - bow*.54;
	float pane = soft(wall-75.,2.) + .54*soft(wall-82.,1.)
		+ .42*soft(wall-136.,2.2) + soft(wall-140.,.88);
	float reflection = sin(x*.21 + t*.92)*.51 + .67*sin(x*.081-t);
	float belt = soft(y+29.-bow+reflection, 1.45)*soft(x-107.,55.);
	float amber_door = soft(wall-128.,12.)+.67*soft(wall-141.,4.6);
	float river_door = soft(wall-85.,9.)+.52*soft(wall-80.,2.5);
	float doors = soft(y+31.,17.) * soft(x-107.,49.);
	coat += sky * (.17*river_door*doors + .085*belt);
	coat += sugar * (amber*.27*amber_door*doors + .08*wharf*river_door);
	coat += glass * (.41*sugar*pane*(.38+amber*.62) + .13*sky*river_door);

	// The glass mirrors narrow lit buildings between two dark channels.
	// Roof lights and the high hotel windows catch different facets of
	// the lacquer as the viewer moves sideways in the scope.
	float tilt = roll - .31*(y+66.) - bow*.28;
	float tower = soft(tilt-86.,11.) + .7*soft(tilt-133.,6.);
	float jamb = abs(fract((tilt + 1.)*.25)-.5);
	float row = abs(fract((y-tilt*.11)/4.4)-.5);
	float gold_grid = (1.-smoothstep(.14,.33,jamb))*(1.-smoothstep(.17,.35,row));
	float avenue = soft(y+67.,16.)*tower*glass;
	coat += avenue*mix(sky*.19, (white*.36+sugar*.3)*amber, gold_grid);
	coat += .26*sky*soft(tilt-102.,8.)*glass;
	coat += .12*sky*soft(tilt-92.,.97)*doors;

	// The elevated train moves left. Its warm rectangular reflections
	// traverse the curved window and roll off the near enamel wing.
	if (track.y > 0.) {
		float train = track.x + (tilt-110.)*4.1;
		float carriage = mod(train,440.);
		float amber_row = smoothstep(12.,78.,carriage)*(1.-smoothstep(390.,425.,carriage));
		// Soft light from each carriage sweeps once over the enamel.
		// Keep the faster passing window pattern confined to dim highlights
		// in the glass, avoiding rapid flashes over the entire cab.
		float pulse = track.y*(.35+.65*amber_row);
		float tile = soft(abs(fract(train/35.)-.5),.45);
		float lamps = glass * soft(y+70.-.063*(x-110.),6.);
		coat += sugar*pulse*(.31*lamps+.14*doors+.17*up);
		coat += white*pulse*(.072*glass+.109*lamps*tile);
	}

	// Long, narrow bands of reflected sky trace each wing. Their hot
	// points shift as the springs fall away or the lamp moves in the rain.
	float rear = y+43.-.012*(x-40.)*(x-40.);
	float front = y+48.-.011*(x-188.)*(x-188.);
	float roof = y+82.-.0042*(x-100.)*(x-100.);
	float hood = y+56.-.0018*(x-186.)*(x-186.);
	float rear_band = soft(rear,3.6)*soft(x-35.,38.);
	float front_band = soft(front,4.3)*soft(x-180.,32.);
	float dome = soft(roof,3.4)*soft(x-92.,70.);
	float blade = soft(hood,2.2)*soft(x-186.,41.);
	coat += sky*(.29*rear_band + .22*front_band + .14*dome);
	coat += white*lantern*(.83*soft(roll-23.,15.)*rear_band + .72*soft(roll-65.,27.)*dome);
	coat += white*amber*(.79*soft(roll-170.,12.)*front_band + .61*blade + .19*dome);
	// The marker crosses the lacquer in the opposite direction to the
	// train. Its narrow image catches a rain bead on the rolled roof.
	float stripe = .46*glass + .84*dome + .30*blade + .22*front_band + .36*rear_band;
	float high = soft(roll - 108. + .37*(track.x+41.), 24.);
	float red = soft(roll - 108. + .37*(track.x-2640.), 23.);
	coat += white * stripe * glint.x * (.28 + .72*high);
	coat += vec3(1.,.088,.04) * stripe * glint.y * (.23+.79*red);
	coat += sugar * glint.z * soft(x-114.,34.) * (.31*dome + .11*glass*up);
	float trim = soft(y+12.2+.019*(x-106.),.96)*soft(x-110.,41.);
	coat += white * trim * (.12+.77*amber*soft(roll-120.,19.));
	coat += sky * .12 * floor_fill;

	// Real edge from the SVG alpha, independent of camera magnification.
	vec2 px = vec2(1./268.,1./88.);
	float rim_l = 1.-texture(TEXTURE, UV - px*vec2(.68,.92)).a;
	float rim_r = 1.-texture(TEXTURE, UV + px*vec2(.62,-.79)).a;
	float edge = max(rim_l,rim_r);
	float crown = smoothstep(23., 51., -y);
	coat += .26*sky*edge*up + .32*white*(rim_l*wharf+rim_r*courtyard)*crown;
	coat += sugar * (.34*beams.x*spot(p-vec2(208.,-41.),vec2(29.,16.))
		+ .35*beams.y*spot(p-vec2(233.,-37.),vec2(14.,24.)));
	coat += flash * (sky*(.36*up+.5*edge+.36*glass) + enamel*.37);

	// A bead has a shadow underneath and a pinpoint reflection on top.
	// Smaller drops cling to the paint. A few run down the side glass.
	vec2 u = (p+vec2(.17*y,0.)) / vec2(6.,7.);
	vec2 cell = floor(u);
	float id = random(cell);
	float id2 = random(cell+12.64);
	float stage = fract(t*.18+id2);
	float slide = smoothstep(.39,.92,stage)*glass;
	vec2 d = fract(u)-vec2(.19+.62*id,.24+.38*id2+.27*slide);
	float bead = smoothstep(.38,.84,id)*(.51+.49*sin(id2*42.+t*2.4));
	bead *= 1.-glass*smoothstep(.9,1.,stage);
	vec2 bead_size = vec2(.091,.067) + vec2(.015,.048)*slide;
	float spec = spot(d,bead_size) + .46*spot(d*vec2(1.8,.64),bead_size);
	float shade = spot(d-vec2(.02,.06),bead_size*1.3);
	coat *= 1.-.68*shade*bead;
	coat += (.53*sky + white*(.28+.55*max(wharf,courtyard))) * spec * bead;
	// A narrow runnel forms behind a slipping bead. A reflected strip
	// gets brighter on the lip and is interrupted by its shadow.
	float track_len = .38*slide;
	float streak = smoothstep(-track_len-.03,-track_len+.01,d.y)*(1.-smoothstep(-.04,.01,d.y));
	float thread = d.x+.019*sin(8.*d.y+id2*31.);
	coat += streak*bead*slide*(.24*sky*soft(thread,.049)-.25*coat*soft(thread-.045,.056));
	coat += (random(floor(p*3.))-.5)*.032;
	COLOR.rgb = coat;
}
