shader_type canvas_item;
render_mode unshaded;

// Inverse of the moving view. Each sleeve, ankle and kerchief has its
// own local transform but all of them share the same slab of moonlight.
uniform vec3 view = vec3(0.0, 0.0, 1.0);
uniform vec4 source = vec4(0.0, 1.0, 0.5, 1.0);
uniform vec2 stance;
uniform float exit_jamb = 9999.0;
varying vec2 stage;
void vertex() {
	stage = ((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy - view.xy) * view.z;
}

void fragment() {
	// Project a screen-space light ray into the rotated atlas cell.
	// Derivatives keep the rim on the lit side while the figure turns.
	vec2 dx = dFdx(UV) / view.z;
	vec2 dy = dFdy(UV) / view.z;
	float warmth = source.x;
	float side = source.y;
	float h = clamp((stance.y-stage.y)*0.005, 0., 1.0);
	float flank = clamp((stage.x-stance.x)*side*.012 + .5, 0., 1.);
	float bounce = source.z*(1.0-smoothstep(.0,.78,h));
	float light = warmth * (.2+.8*flank);
	vec2 ray = dx*side - dy*(.85-bounce);
	float hot = 1.0-texture(TEXTURE, UV + ray*1.8).a;
	float cool = 1.0-texture(TEXTURE, UV - dx*.75 - dy*1.24).a;
	vec3 base = COLOR.rgb;
	// Keep dark skin in silhouette and let paper-white linen take a tint.
	float value = dot(base,vec3(.24,.58,.18));
	float fabric = smoothstep(.055,.37,value);
	vec3 amber = vec3(1.,.47,.10);
	vec3 sky = vec3(.36,.48,1.);
	vec3 direct = base * mix(vec3(.86,.90,1.02), vec3(1.09,.97,.84), light);
	direct += amber * (light*.19 + .18*bounce) * (.18+.82*fabric);
	direct += sky * cool*(.055 + .127*h)*(1.0 - .64*light);
	direct += vec3(1.,.59,.24)*hot*(light*.51 + .11*bounce);
	COLOR.rgb = direct*mix(vec3(.44,.45,.71),vec3(1.0),source.w);
	if(stage.x>=exit_jamb) discard;
}
