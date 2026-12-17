shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene: hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 centre;
uniform float scope;
uniform float flash;

vec3 read_scene(vec2 p) {
	return textureLod(scene, p, 0.0).rgb;
}

float luminance(vec3 rgb) {
	return dot(rgb, vec3(0.28, 0.58, 0.14));
}

// One compact reconstruction pass. Four bilinear reads straddle the center
// texel so that even a 45-degree staircase gets some cross-edge coverage.
vec3 smooth_edge(vec2 uv, vec2 dx) {
	vec3 center = read_scene(uv);
	vec2 r = dx * .68;
	vec3 nw = read_scene(uv - r);
	vec3 ne = read_scene(uv + vec2(r.x,-r.y));
	vec3 sw = read_scene(uv + vec2(-r.x,r.y));
	vec3 se = read_scene(uv + r);
	vec4 l = vec4(luminance(nw), luminance(ne), luminance(sw), luminance(se));
	float low = min(min(l.x,l.y),min(l.z,l.w));
	float high = max(max(l.x,l.y),max(l.z,l.w));
	float span = high-low;
	if (span < .03) {return center;}
	// Follow long boundaries or reduce to a local footprint at a corner.
	// Don't lengthen a stroke across a lapel, seal or thin gold inlay.
	vec2 edge = vec2(l.z+l.w-l.x-l.y, l.x+l.z-l.y-l.w);
	vec2 ray = edge / (max(abs(edge.x),abs(edge.y)) + .012);
	vec2 sample_at = ray * dx * 1.35;
	vec3 tangent = (read_scene(uv+sample_at) + read_scene(uv-sample_at))*.5;
	vec3 footprint = (nw+ne+sw+se)*.25;
	float slope = min(abs(ray.x),abs(ray.y));
	float coverage = smoothstep(.03,.14,span);
	vec3 filtered = mix(tangent,footprint,.30+.46*slope);
	// At 1× a cuff or scarf trim can cover a single pixel on a phone.
	return mix(center,filtered,coverage*mix(.33,.63,scope));
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 point = UV * vec2(1600.,900.);
	vec3 col = smooth_edge(uv,SCREEN_PIXEL_SIZE);
	float margin = smoothstep(.27,.69,length((UV-.5)*vec2(.98,1.08)));
	col *= 1.0 - margin * vec3(.16,.15,.096);
	// Close the iris off-axis as well. The rim and the cross stay concentric.
	float r = length(point-centre);
	float field = 1.-smoothstep(538.,542.,r);
	float edge = smoothstep(411.,542.,r);
	vec3 outer = vec3(.013,.016,.055) + col*vec3(.18,.192,.281);
	vec3 lens = mix(outer,col*(1.-.22*edge),field);
	lens = mix(lens,vec3(.014,.011,.039),1.-smoothstep(4.,6.,abs(r-541.)));
	lens += vec3(.19,.18,.123)*(1.-smoothstep(.22,1.4,abs(r-532.)));
	col = mix(col,lens,scope);
	col += vec3(.38,.19,.064)*flash*(.7+margin);
	COLOR = vec4(col, 1.);
}
