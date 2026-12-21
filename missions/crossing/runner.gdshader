shader_type canvas_item;
render_mode unshaded;

uniform float incidence = 0.;
uniform float alert = 0.;
uniform float arch = 0.;
uniform float jamb = 99999.;
uniform float beam_side = 0.;
uniform float sole = 690.;
uniform bool silhouette = false;
#include "res://missions/crossing/art/runner_ink.gdshaderinc"
uniform sampler2D light_field : filter_linear, repeat_disable;
uniform vec3 view = vec3(0.,0.,1.);
varying vec2 projected;
varying vec4 ink;

void vertex() {
	ink = COLOR;
	projected = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy;
}

void fragment() {
	COLOR = ink * texture(TEXTURE, UV, -.40);
	// Keep both edges in stage units, independent of the scope power.
	vec2 dx = dFdx(UV) / view.z;
	vec2 dy = dFdy(UV) / view.z;
	float rim = 1.-texture(TEXTURE,UV + dx*1.24 - dy*1.36).a;
	float beam = 1.-texture(TEXTURE,UV + dx*beam_side*2.5 - dy*2.86).a;
	vec2 stage = (projected-view.xy)*view.z;
	vec3 spill = texture(light_field,stage/vec2(1600.,900.)).rgb;
	if (TEXTURE_PIXEL_SIZE.x < .001) {
		COLOR.rgb = coat_ink(COLOR.rgb, UV/TEXTURE_PIXEL_SIZE/6., stage, spill);
	}
	float cloth = smoothstep(.05,.42,dot(COLOR.rgb,vec3(.24,.59,.17)));
	float facing = smoothstep(.02,.74,spill.r);
	float warm = .26*incidence+.74*facing;
	vec3 ground = COLOR.rgb * vec3(.79,.88,1.05);
	vec3 lantern = COLOR.rgb * vec3(1.28,1.11,.87) + vec3(.21,.116,.04)*cloth;
	vec3 lit = mix(ground,lantern,warm) + .16*cloth*spill;
	lit += mix(vec3(.34,.57,1.),vec3(1.,.43,.095),arch)*rim*(.35-.22*warm);
	lit += beam*(.84*spill+vec3(.12,.07,.02)*incidence);
	// The underside of a coat or a raised foot picks up light
	// returned by the wet slate, including the moving searchlights.
	float hem = smoothstep(sole-87.,sole-6.,stage.y);
	vec3 bounce = texture(light_field,vec2(stage.x,sole-8.)/vec2(1600.,900.)).rgb;
	lit += hem*(vec3(.033,.051,.112)+bounce*.26)*(.27+.73*cloth);
	// A cool, narrow rim on the open side keeps the airborne folds
	// clear of the evening sky after the nearest lens goes dark.
	float edge = 1.-texture(TEXTURE,UV-dx*1.65-dy*.86).a;
	lit += vec3(.14,.25,.41)*edge*(.9-.68*warm)*(.35+.65*cloth);
	// An alarm reddens only cloth still inside the beam. The remaining
	// lock time is deliberately independent of this local colour.
	float red = alert * facing;
	lit *= mix(vec3(1.),vec3(1.08,.71,.70),red);
	lit += vec3(.19,.021,.008)*red;
	// Compress hot cloth highlights so the fold of the head wrap
	// remains visible under the lamp and in the alarm flash.
	vec3 high = max(lit-.76,vec3(0.));
	lit = min(lit,vec3(.76)) + high/(1.+4.1*high);
	COLOR.rgb = lit * mix(vec3(1.),vec3(.24,.18,.29),arch);
	if (projected.x >= jamb) discard;
	if (silhouette) { COLOR.rgb = vec3(0.); }
}
