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
	float film = smoothstep(.25,.52,stone.g*.73+run.g*.27);
	// Thin facets form at a grazing angle, leaving the large shapes clean.
	vec2 stroke = p * vec2(.022,.245);
	stroke.x += floor(stroke.y)*.732;
	vec2 facet = abs(fract(stroke)-.5);
	float width = .28 - facet.x*.57;
	float nick = 1.-smoothstep(width-.095,width+.095,facet.y);
	float crack = smoothstep(.57,.72,run.r*.62+tooth.r*.38);
	vec2 d = (run.rb-.5)*vec2(3.,1.) + (tooth.bg-.5)*vec2(4.,1.5);
	d += (tooth.rb-.5)*vec2(45.,8.)*crack + (run.br-.5)*vec2(23.,5.)*nick;
	vec3 paint = texture(TEXTURE,UV+d/vec2(1600.,200.)).rgb;
	paint *= vec3(.98,.99,1.05);
	float spec = smoothstep(.72,.86,run.g*.51+tooth.b*.49);
	spec += nick*smoothstep(.54,.82,tooth.g*.44+run.b*.56);
	paint += (paint*1.18+vec3(.23,.35,.44))*spec;
	COLOR = vec4(paint, shore*(.32+.49*film)*(.94-.49*crack));
}
