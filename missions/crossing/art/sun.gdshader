shader_type canvas_item;
render_mode unshaded, blend_disabled;
varying vec2 pt;

void vertex() {
	pt = VERTEX;
}

void fragment() {
	vec2 ray = (pt-vec2(696.,213.))/119.;
	float r = length(ray);
	float height = pt.y+(pt.x-640.)*.053;
	vec3 sky = mix(vec3(.356,.072,.218), vec3(.926,.183,.167),smoothstep(-132.,218.,height));
	sky = mix(sky, vec3(1.,.585,.217), smoothstep(152.,459.,height));
	sky += vec3(.27,.22,.043)*exp(-.084*r*r);
	float rim = max(0.,r-1.);
	sky += vec3(.18,.22,.063)*exp(-2.36*rim);
	sky += vec3(.075,.077,.063)*exp(-18.*rim);
	vec3 coin = mix(vec3(1.,.997,.746),vec3(1.,.792,.269),smoothstep(-.98,.98,ray.y));
	COLOR = vec4(mix(sky,coin,1.-smoothstep(.997,1.003,r)),1.);
}
