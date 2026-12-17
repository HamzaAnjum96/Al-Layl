shader_type canvas_item;
render_mode unshaded;

uniform float clock = 0.;
uniform float power = 1.;
uniform float flash = 0.;
uniform float floor_y = 770.;
uniform bool reflection = false;
varying vec2 xy;

void vertex() {
	float lamp = 1. - smoothstep(0.,330.,abs(VERTEX.x-959.));
	float luma = dot(COLOR.rgb, vec3(.30,.6,.1));
	vec3 shade = COLOR.rgb;
	shade *= mix(vec3(.46,.57,.84), vec3(1.,.96,.96), power);
	shade += vec3(.22,.095,.024)*power*lamp*(.045+luma);
	shade += vec3(.17,.35,.68)*flash*(.1+luma);
	COLOR.rgb = shade;
	if(reflection) {
		float d = floor_y - VERTEX.y;
		VERTEX.y = floor_y+d*.78;
		VERTEX.x += .07*d;
	}
	xy=VERTEX;
}

void fragment() {
	if(reflection) {
		// The raised curb breaks the reflected figure between surfaces.
		float street_y = xy.y - xy.x*.004;
		if (street_y > 782. && street_y < 792.) discard;
		float height = xy.y-floor_y;
		float row = floor(height * 1.45 + sin(xy.x*.11+clock*3.)*.45);
		float breakup = fract(45.36*fract(row*.53+floor(xy.x*.038+sin(row*.89+clock*.81)*1.35)*.099));
		float gleam = .65+.29*sin(row*.9+sin(xy.x*.093)+clock*3.4);
		float fade = (1. - smoothstep(5.,95.,height)) * (street_y < 782. ? .67 : .49);
		COLOR.rgb = mix(COLOR.rgb*vec3(.61,.52,.62),vec3(.04,.06,.16),.20);
		COLOR.a = max(.16,gleam)*(.42+.57*smoothstep(.21,.72,breakup))*fade;
	}
}
