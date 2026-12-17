shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform vec4 fog : source_color = vec4(.57,.70,.96,.27);
varying vec2 pt;

void vertex() {
	pt = VERTEX;
}

void fragment() {
	// The distant rooftops sit in a cool bank of haze. Tilt the colour
	// bands across the sky in the direction of the high cirrus.
	float height = pt.y + (pt.x - 693.) * .041;
	vec3 sky = mix(vec3(.032,.028,.145), vec3(.139,.241,.601), smoothstep(-72., 314., height));
	sky = mix(sky, vec3(.489,.457,.781), smoothstep(140., 479., height));
	sky = mix(sky, fog.rgb, fog.a*smoothstep(118.,368.,height));
	vec2 d = pt - vec2(696., 155.);
	sky += vec3(.087,.165,.278) * exp(-dot(d,d) / 88000.);
	// Distance to a thin crescent. The same contour drives the ivory
	// edge and its halo without a bright disk inside the cutout.
	float r = length(d);
	float moon = max(r - 46., 44. - length(d - vec2(15., -11.)));
	float edge = max(.04, fwidth(moon)*.55);
	float bloom = max(0., moon) + .19 * max(0., d.x - d.y);
	sky += vec3(.09, .136, .172) * exp(-bloom / 64.);
	sky += vec3(.33, .265, .134) * exp(-bloom / 8.);
	vec3 ivory = mix(vec3(1.,.997,.85), vec3(1.,.826,.553), smoothstep(-40., 52., d.y));
	COLOR = vec4(mix(ivory, sky, smoothstep(-edge, edge, moon)), 1.);
}
