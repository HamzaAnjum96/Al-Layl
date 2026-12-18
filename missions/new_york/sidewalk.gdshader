shader_type canvas_item;
render_mode unshaded;

uniform float entry;
uniform float clock = 0.;
uniform float power = 1.;
uniform float flash = 0.;
uniform float floor_y = 770.;
uniform bool reflection = false;
varying vec2 xy;
varying float side;

void vertex() {
	xy = VERTEX;
	side = UV.x;
	if (reflection) {
		// Reflect the same pose into the flagstones and the water beyond.
		float d = floor_y - VERTEX.y;
		VERTEX.y = floor_y+d*1.12;
		VERTEX.x += .092*d;
		xy = VERTEX;
	}
}

void fragment() {
	float lamp = power * (1. - smoothstep(22.,433.,abs(xy.x-entry)));
	float luma = dot(COLOR.rgb, vec3(.30,.6,.1));
	float edge = smoothstep(.64,1.,abs(side));
	float towards = smoothstep(-18.,18.,(entry-xy.x)*side*sign(dFdx(side)));
	float shine = lamp*edge*towards;
	vec3 shade = COLOR.rgb * mix(vec3(.45,.57,.87),vec3(.95,.84,.85),power);
	shade += vec3(.26,.107,.015)*lamp*(.085+luma);
	shade += vec3(.56,.29,.075)*shine;
	shade += vec3(.082,.132,.34)*edge*(1.-towards);
	shade += vec3(.17,.35,.68)*flash*(.1+luma);
	COLOR.rgb = shade;
	if (reflection) {
		float street_y = xy.y-xy.x*.004;
		if (street_y > 782. && street_y < 792.) discard;
		float height = xy.y-floor_y;
		float row = floor(height*.99 + sin(xy.x*.092+clock*1.9)*.24);
		float breakup = fract(45.36*fract(row*.53+floor(xy.x*.038+sin(row*.89+clock*.81)*1.35)*.099));
		float gleam = .75+.23*sin(row*.9+sin(xy.x*.073)+clock*1.7);
		float wave = sin(xy.y*1.82 + sin(xy.x*.14+clock*2.) + clock*1.6);
		float chop = smoothstep(.22,.69,breakup+.22*wave);
		float bands = mix(.88, .09+.91*chop, smoothstep(2.,46.,height));
		float fade = (1.-smoothstep(38.,142.,height))*(street_y < 782. ? .81 : .74);
		vec3 tint = mix(shade*vec3(.72,.53,.59),vec3(.035,.038,.13),.22);
		COLOR.rgb = tint*(.76+.36*breakup);
		COLOR.a = gleam*bands*fade;
	}
}
