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

// Only resample contrast boundaries. Preserve faces of flat painted shapes
// and high-frequency line art, even at the highest magnification.
vec3 smooth_edge(vec2 uv, vec2 dx) {
	vec3 center = read_scene(uv);
	float nw = luminance(read_scene(uv - dx));
	float ne = luminance(read_scene(uv + vec2(dx.x,-dx.y)));
	float sw = luminance(read_scene(uv + vec2(-dx.x,dx.y)));
	float se = luminance(read_scene(uv + dx));
	float low = min(min(nw,ne),min(sw,se));
	float high = max(max(nw,ne),max(sw,se));
	float difference = high-low;
	if (difference < 0.054) {return center;}
	vec2 edge = vec2((sw+se)-(nw+ne), (nw+sw)-(ne+se));
	edge /= min(abs(edge.x),abs(edge.y)) + 0.09;
	vec2 sample_at = clamp(edge,vec2(-3.7),vec2(3.7)) * dx * 0.23;
	vec3 near = (read_scene(uv+sample_at) + read_scene(uv-sample_at))*0.5;
	float coverage = smoothstep(.054,.20,difference);
	return mix(center, near, coverage*.64);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 point = UV * vec2(1600.,900.);
	vec3 col = smooth_edge(uv,SCREEN_PIXEL_SIZE*.89);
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
