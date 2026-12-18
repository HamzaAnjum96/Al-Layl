shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// Local ribbon coordinates travel through the scope. The core and the smaller
// of the two diffusion lobes remain sharp even when the scene is magnified.
uniform vec3 levels;
uniform float seconds;
uniform int cut_count;
uniform vec2 cuts[12];
varying vec2 position;
varying vec3 glass;
varying float radius;
varying float intensity;

void vertex() {
	vec4 id = round(COLOR * 255.0);
	position = VERTEX;
	radius = id.a * 0.025;
	glass = vec3(1.,0.017,0.128);
	if(id.g == 1.) glass = vec3(1.,.307,.028);
	if(id.g == 2.) glass = vec3(.015,.678,.94);
	if(id.g == 3.) glass = vec3(.96,.57,.19);
	if(id.g == 4.) glass = vec3(.93,.042,.44);
	if(id.g == 5.) glass = vec3(.267,.177,.95);
	intensity = levels[int(id.r)];
	if(id.b > 0. && id.b < 10.) {
		float cycle = max(0.,cos(seconds * 2.8 - id.b * 1.24));
		intensity *= .38 + .62 * cycle * cycle;
	}
	if(id.b >= 10. && id.b < 20.) {
		float phase = mod(seconds + (id.b-10.) * 3.2, 13.7);
		if (phase < .055 || (phase > .116 && phase < .152)) intensity *= .34;
	}
	if(id.b == 20.) intensity *= .10;
}

void fragment() {
	float d = length(UV);
	float aa = clamp(.54*fwidth(d), .06, .88);
	float core = 1.-smoothstep(radius*.73-aa,radius*.73+aa,d);
	float rim = 1.-smoothstep(radius*.7-aa,radius*1.15+aa,d);
	float halo = exp2(-d * (0.91 / radius)) * (1.-smoothstep(radius*4.,radius*8.,d));
	float power = intensity;
	for (int i=0; i<cut_count; i++) {
		power *= smoothstep(6., 7.5, length(position-cuts[i]));
	}
	// Premultiplied output combines the shell and additive light spill in
	// one draw. A failed circuit leaves faint, cool highlights on the glass.
	float cover = 1.-smoothstep(radius+.4-aa,radius+.4+aa,d);
	vec3 enamel = vec3(.06,.05,.12)+glass*.08;
	vec3 off = mix(vec3(.075,.04,.11),enamel,rim) + vec3(.07,.08,.12)*core;
	vec3 emission = mix(glass,vec3(1.),.67)*core + glass*(.64*rim + 1.17*halo);
	float opacity = cover * (1. - power*.38);
	COLOR = vec4(off * opacity + emission*power, opacity);
}
