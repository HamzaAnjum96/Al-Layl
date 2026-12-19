shader_type canvas_item;
render_mode unshaded;

// World coordinates on the uncompressed chassis. A passing train, the
// hanging lantern and the opposite restaurant are reflected separately.
uniform sampler2D grain : repeat_enable, filter_linear;
uniform float seconds;
uniform float train_x;
uniform vec3 shop;
uniform float lantern;
uniform float roof;

float glare(float offset, float width) {
	float d = offset / width;
	return 1. / (1. + d*d);
}

float band(float a, float lo, float hi, float soft) {
	return smoothstep(lo-soft,lo+soft,a) * (1.-smoothstep(hi-soft,hi+soft,a));
}

void fragment() {
	vec2 p = vec2(56.,656.) + UV * vec2(302.,123.);
	float x = p.x;
	float y = p.y;
	vec3 wet = texture(grain, p*.031).rgb;
	vec3 fine = texture(grain, p*.135).rgb;
	vec3 c = COLOR.rgb;
	// Painted roof, tyre crowns and enamel in their own bands of light.
	float ridge = y-659.-.00063*(x-174.)*(x-174.);
	vec3 amber = vec3(1.,.55,.18);
	vec3 cold = vec3(.27,.53,1.);
	float hot = lantern*glare(x-130.,24.) + roof*glare(x-180.,20.);
	float wet_rail = glare(ridge,1.8) + .36*glare(ridge-5.,.72);
	c += amber*hot*(.26*wet_rail+.115*glare(y-662.,6.));
	float cargo = band(y,703.,719.,1.)*band(x,68.,214.,3.);
	float rake = x + .51*(y-704.);
	c += cargo * amber * lantern*glare(rake-126.,24.)*(.066+.49*glare(y-706.,.93));
	c += cold*band(x,80.,212.,2.)*glare(y-718.,1.)*.19;
	float rear = band(x,114.-(y-666.)*.46,199.+(y-666.)*.38,1.)*band(y,667.,703.,1.);
	float side = band(x,210.+.33*(y-663.),257.+.64*(y-662.),1.)*band(y,668.,702.,1.);
	float ripple = (wet.x-.5) * 1.8 + (fine.g-.5)*.94;
	float pane = rear + side;
	c += amber * rear * lantern * (.065*glare(x-130.,6.) + .19*glare(rake-114.+ripple,2.5));
	c += cold * rear * (.11*glare(rake-179.+ripple,3.) + .11*glare(rake-105.+ripple,9.));
	float neon = glare(x-.32*(y-668.)+ripple-221.,.9);
	c += side * (cold*neon*.49 + amber*shop.x*.35*glare(x-.29*(y-668.)-248.+ripple,2.));
	// The passing train's windows share a fixed pitch with the viaduct.
	// Bend the dots towards the edges of the heated rear screen.
	float approach = 1.-smoothstep(226.,372.,abs(train_x-185.));
	float sweep = 6.2831853 * (train_x-185.) / 452.;
	float s = x+.39*(y-684.)+.0018*(x-158.)*(x-158.)+ripple;
	float rows = mod(s-17.*15.*sweep/6.2831853,17.);
	float seats = band(rows,2.,13.,1.6);
	float glass_y = y+.0015*(x-156.)*(x-156.);
	float track = rear*band(glass_y,681.,694.,2.);
	c += approach * (vec3(1.,.74,.42)*(.095*seats+.02)*track
		+ cold*glare(glass_y-695.,.68)*rear*.24
		+ cargo*vec3(.23,.9,.78)*glare(glass_y-706.,1.2)*(.13*seats+.08));
	// The near side faces the ramen shop. The door rolls under at the sill,
	// stretching and breaking the reflections on the lower half.
	float door = band(x,252.,305.,4.) * band(y,715.,756.,4.);
	float wrap = y-744.+.208*(x-277.);
	float blade = x - 282. + max(0.,wrap)*1.36 + ripple;
	c += door * (vec3(1.,.16,.1)*shop.y*glare(blade+3.,2.)*.26
		+ vec3(.99,.31,.09)*shop.z*glare(blade-11.,2.4)*.18);
	c += door * (cold * glare(wrap+ripple,1.4)*.26 + amber * glare(wrap-8.,1.4)*.16);
	// Discontinuous highlights on beaded clearcoat, shaded on the underside.
	float grainline = wet.g*.38 + texture(grain,p*vec2(.084,.17)).b*.62;
	float pearls = smoothstep(.67,.79,grainline);
	float streaks = texture(grain,p*vec2(.14,.02)+vec2(0.,-.013)*seconds).g;
	float edge = wet_rail + glare(y-706.,4.) + glare(y-718.,1.3) + glare(y-752.,1.);
	float twinkle = (.51+.49*sin(4.*seconds+wet.r*12.))*pearls;
	c += vec3(.65,.79,1.) * (pearls*(.044+.19*edge+.066*pane) +
		.15*twinkle*(edge+.4*pane) + pane * .047*smoothstep(.6,.8,streaks));
	c += (fine.g-.46)*.033;
	COLOR.rgb = c;
}
