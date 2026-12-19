shader_type canvas_item;
render_mode unshaded;

// Use the same stage-space light across cloth, gloves and the face silhouette.
// The actor can move through a light even when the scope is stationary.
#include "res://src/actors/cover.gdshaderinc"
uniform vec4 source = vec4(0.0, 1.0, 0.5, 1.0);
uniform vec2 stance;
uniform bool silhouette = false;
uniform sampler2D light_field : filter_linear, repeat_disable;
uniform float cabin = 0.;
uniform float arch = 0.;
uniform bool mirrored = false;
varying vec2 stage;
varying vec4 ink;

void vertex() {
	ink = COLOR;
	stage = ((MODEL_MATRIX * vec4(VERTEX, 0., 1.)).xy - view.xy) * view.z;
	// Recover the original costume position for the small inverted strip.
	// Otherwise the reflected coat samples the lights below the paving.
	if (mirrored) {
		float h = (stance.y-stage.y)/.39;
		stage = vec2(stage.x-.013*h,stance.y+h);
	}
}

void fragment() {
	// Keep the fine ink at full magnification. The wider, unbiased taps
	// below give the highlights a softer transition than the silhouette.
	COLOR = ink * texture(TEXTURE, UV, -.40);
	vec2 dx = dFdx(UV) / view.z;
	vec2 dy = dFdy(UV) * (mirrored ? -.39 : 1.) / view.z;
	vec3 spill = texture(light_field,stage/vec2(1600.,900.)).rgb;
	float weight = 1.-exp(-2.14*spill.r);
	vec3 ember = spill/max(.16,spill.r);
	float side = source.y;
	float height = clamp((stance.y-stage.y)*.005, 0., 1.);
	float bounce = source.z*(1.-smoothstep(.0,.58,height));
	float facing = (stage.x-stance.x)*side;
	float key = smoothstep(-22., 35., facing + 15.*height - 6.);
	float strength = mix(.68*source.x,1.,weight);
	float warm = strength * (.13+.87*key);
	vec2 ray = dx * side - dy * (.85-.65*bounce);
	float gold = 1.-texture(TEXTURE,UV + 2.44*ray).a;
	float moon = 1.-texture(TEXTURE,UV - dx*1.13 - dy*1.54).a;
	vec3 base = COLOR.rgb;
	float value = dot(base,vec3(.24,.58,.18));
	float cloth = smoothstep(.046,.39,value);
	// Keep the shadow side in violet. Let reflected fire catch dark hems
	// without washing out the black profiles or clipping the ivory suit.
	vec3 shade = vec3(.61,.68,.97) + height*vec3(.096,.088,.035);
	vec3 lit = vec3(1.19,1.,.76);
	vec3 dye = base * mix(shade,lit,warm);
	dye += vec3(1.,.43,.104) * (.125*warm+.21*bounce) * (.14+.86*cloth);
	dye += vec3(.42,.69,1.) * moon * (.13+.39*height) * (1.-.80*warm);
	// The local pool sets the colour and strength of the narrow
	// sunward rim. Preserve the face as one continuous black profile.
	dye += spill * (.065+.12*key) * cloth;
	dye += mix(vec3(.92,.51,.19),ember,.75) * gold * (.19+.78*key) * (strength+.17*bounce);
	// A slant of light through the gate catches cloth, leaving a broken
	// wedge of violet on the lee side. The cut is fixed to the street,
	// so it travels over the folds when a character walks through it.
	float along = stage.x + (stage.y-657.)*1.29;
	float gate = smoothstep(765.,779.,along)*(1.-smoothstep(1381.,1396.,along));
	float cut = smoothstep(850.,859.,along)*(1.-smoothstep(899.,905.,along));
	float silk = smoothstep(.12,.51,value);
	float sky = (1.-gate*arch)*(.6+.4*source.x);
	dye *= mix(vec3(1.),vec3(.78,.85,1.03),sky*silk);
	dye += vec3(.17,.042,.009)*silk*source.z*gate*arch*(1.-.91*cut);
	dye += vec3(.08,.39,.53)*moon*sky*(.12+.55*height);
	// Narrow catches of colour on the wet side of the hems. A cool,
	// dry hem stays violet when the lamp or gate is out.
	float fold = smoothstep(-.12,.09,side*(stage.x-stance.x)*.053 + height-.39);
	float reflectance = cloth * (1.-smoothstep(.45,.94,value));
	dye += vec3(.17,.087,.034) * bounce * reflectance * (.38+.62*fold);
	COLOR.rgb = dye * mix(vec3(.39,.43,.68),vec3(1.),source.w);
	// A dashboard edge and a cooler strip of headcloth remain legible
	// through the two layers of tinted glass as the courtesy light dies.
	COLOR.rgb += cabin * (base * vec3(.54,.45,.17) + vec3(.54,.23,.09) * moon);
	if (covered(stage)) discard;
	if (silhouette) { COLOR.rgb = vec3(0.); }
}
