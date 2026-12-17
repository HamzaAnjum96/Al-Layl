shader_type canvas_item;
render_mode unshaded;
uniform sampler2D grain : repeat_enable, filter_linear;
uniform float clock;
varying vec2 deck;

void vertex() {
	deck = VERTEX;
}

void fragment() {
	// The boundaries stay pinned to the quay through recoil and zoom.
	float edge = deck.y + .053*deck.x;
	float rear = mix(633.-.016*deck.x,651.,smoothstep(740.,1100.,deck.x));
	float shore = smoothstep(0.,17.,deck.y-rear)*(1.-smoothstep(783.,792.,edge));
	// Break the silhouette in long, slightly slanted strokes. Only their
	// small-scale distortion moves. Puddles never slide over the paving.
	vec2 p = vec2(deck.x,deck.y+.036*deck.x);
	vec3 stone = texture(grain,p/vec2(7300.,1030.)).rgb;
	vec3 run = texture(grain,p/vec2(2820.,183.)).rgb;
	vec3 tooth = texture(grain,p/vec2(1160.,104.)+vec2(clock*.024,clock*.004)).rgb;
	float water = stone.g*.73 + run.g*.27;
	float film = smoothstep(.30,.51,water);
	float lip = 1.-smoothstep(.007,.036,abs(water-.38));
	// Thin facets form at a grazing angle, leaving the large shapes clean.
	vec2 stroke = p * vec2(.022,.245);
	stroke.x += floor(stroke.y)*.732;
	vec2 facet = abs(fract(stroke)-.5);
	float width = .28 - facet.x*.57;
	float nick = 1.-smoothstep(width-.095,width+.095,facet.y);
	float crack = smoothstep(.57,.72,run.r*.62+tooth.r*.38);
	vec2 d = (run.rb-.5)*vec2(3.,1.) + (tooth.bg-.5)*vec2(4.,1.5);
	d += (tooth.rb-.5)*vec2(45.,8.)*crack + (run.br-.5)*vec2(23.,5.)*nick;
	// A rain strike briefly refracts just the reflected inks. Each cell
	// reserves enough room for a whole ellipse, so waves cannot tile at
	// a cell boundary. A second, dimmer crest follows the first.
	vec2 cell = p/vec2(116.,27.);
	vec3 seed = texture(grain,(floor(cell)+.5)/64.).rgb;
	vec2 delta = fract(cell)-.5-(seed.rg-.5)*.32;
	float t = fract(clock*(.59+.48*seed.r) + seed.b);
	float radius = length(delta);
	float front = radius-.35*t;
	float energy = smoothstep(.0,.11,t)*(1.-smoothstep(.42,.88,t));
	float crest = (1.-smoothstep(.01,.05,abs(front)))*energy;
	float wake = (1.-smoothstep(.008,.04,abs(front+.072)))*energy;
	d += (crest-.47*wake)*delta*vec2(38.,19.);
	vec3 paint = texture(TEXTURE,UV+d/vec2(1600.,200.)).rgb;
	paint *= vec3(1.04,1.,1.1);
	float spec = smoothstep(.68,.86,run.g*.51+tooth.b*.49);
	spec += nick*smoothstep(.52,.82,tooth.g*.44+run.b*.56);
	// A puddle picks up the colour of its own source. Reserve the
	// brightest strokes for the silver crescent and the oil lamps.
	float rim = (crest+.58*wake)*smoothstep(.02,.16,abs(delta.y));
	spec += rim*.68 + lip*tooth.g*.56;
	vec3 sheen = mix(vec3(.19,.32,.47),vec3(.54,.27,.046),smoothstep(.08,.56,paint.r-paint.b));
	paint += (paint*1.2 + sheen)*spec;
	COLOR = vec4(paint, shore*(.31+.59*film)*(.97-.54*crack));
}
