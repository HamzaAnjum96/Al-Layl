shader_type canvas_item;
render_mode unshaded;
#include "res://missions/new_york/reveal.gdshaderinc"

// Static prop ink and a single quad for the entire room shell.
uniform vec4 state = vec4(1., 0., 0., 0.); // mains, lightning, sweep, match
uniform vec2 bulb;
uniform vec2 night_light;
uniform vec4 tungsten : source_color;
uniform vec2 flame;
uniform vec2 phase; // local flicker, picture roll
uniform vec4 view; // position in lens (xy), guest head in aperture space (zw)
uniform float dado;
uniform float wallpaper;
varying float layer;

void vertex() {
	pane = local_point(MODEL_MATRIX * vec4(VERTEX,0.,1.));
	layer = UV.x;
}

// Trace from a point on the glass to the first plane of the room box.
// Positive view.x is a window left of the lens, exposing its left wall.
// At z=1 the centre of the rear plaster projects to centre + view*(8,5).
vec3 room_hit(vec2 p, vec2 shift) {
	vec2 spread = vec2(.54, .36);
	vec2 ray = (p - vec2(54., 52.))*spread - (1.+spread)*shift;
	vec2 edge = mix(p, vec2(108.,88.)-p, step(vec2(0.), ray));
	vec2 t = edge / max(abs(ray), vec2(.0001));
	float z = min(1., min(t.x, t.y));
	return vec3(p + z*ray, z);
}

float pool(vec2 d) {
	float k = max(0., 1.-dot(d,d));
	return k*k;
}

float cast_shadow(vec2 p, vec2 lamp, vec2 shift) {
	vec2 cast = view.zw + shift*.5 + clamp((view.zw-lamp)*vec2(.55,.34),vec2(-23.,-18.),vec2(23.,12.));
	vec2 a = p-cast;
	float head = 1.-smoothstep(.58,1.44,length(a/vec2(11.,13.)));
	float shoulder = 1.-smoothstep(.56,1.46,length(vec2(a.x,max(21.-a.y,0.))/vec2(22.,13.)));
	return max(head,shoulder)*(1.-smoothstep(85.,96.,view.w));
}

vec3 plaster(vec3 hit, vec2 lamp, vec2 shift, float detail) {
	// Unroll the three vertical faces. Plaster, picture rail and walnut
	// wainscot continue around the corner at the same physical height.
	float run = 64.*(1.-hit.z);
	float x = hit.x + sign(hit.x-54.)*run;
	float y = hit.y;
	float side = smoothstep(0.,2.,run);
	float horizontal = 1.-smoothstep(.0,1.25,min(y,88.-y));
	float cool = step(tungsten.r,tungsten.b);
	vec3 shadow = mix(vec3(.42,.074,.057),vec3(.08,.07,.24),cool);
	vec3 hot = mix(vec3(1.24,.79,.35),vec3(.70,.87,1.18),cool);
	vec2 centre = mix(vec2(54.,48.),bulb,vec2(.36,.25));
	float lit = pool((hit.xy-centre)*vec2(.012,.014));
	float key = pool((pane-lamp)*vec2(.022,.021));
	vec3 ink = mix(shadow,tungsten.rgb,.23+.63*smoothstep(0.,.66,lit)+.13*key);
	ink = mix(ink, hot, min(1.,.81*lit+.35*key));
	// Bands of reflected light from the opposite block.
	float diagonal = mix(x,108.-x,step(54.,bulb.x))+y*.53;
	float beam = smoothstep(57.,60.,diagonal)*(1.-smoothstep(83.,87.,diagonal));
	ink += vec3(.12,.11,.073)*beam*(.45+.55*detail);
	ink *= 1.-.36*cast_shadow(pane,lamp,shift);
	ink *= mix(1.,.64+.22*smoothstep(8.,58.,y),cool*(1.-smoothstep(.25,.40,tungsten.r)));

	// A darkened return catches the lighter bevel of the panel moulding.
	ink *= (1.-.29*side)*(.48+.52*smoothstep(.0,.96,hit.z));
	ink *= .66+.34*smoothstep(.0,18.,y);
	float wall = 1.-smoothstep(dado-.75,dado+.5,y);
	ink *= mix(mix(.68,.29,detail),1.,wall);
	float cornice = abs(y-6.);
	float rail = abs(y-dado-1.);
	float lip = min(cornice,rail);
	ink *= 1.-mix(.13,.49,detail)*(1.-smoothstep(1.,2.3,lip));
	ink += tungsten.rgb*.57*(1.-smoothstep(.12,1.,min(abs(y-7.),abs(y-dado))))*(.12+.88*detail);
	// Ceiling and parquet meet the plaster at the ray's actual depth.
	ink = mix(ink,shadow*(.26+.44*hit.z),horizontal);
	if (detail > .0) {
		float width = mix(18.,36.,step(.5,wall));
		vec2 margin = vec2(abs(mod(x,width)-width*.5)-width*.5+3.,
			max(12.-y,y-dado+5.));
		if (y>dado) margin.y = max(dado+6.-y,y-84.);
		float rim = max(margin.x,margin.y);
		float joint = (1.-smoothstep(.2,.99,abs(rim)));
		float glint = (1.-smoothstep(.0,.77,abs(rim+.82)));
		float weight = mix(.42,1.,step(1.,wallpaper));
		ink += detail*weight*(1.-horizontal)*(.15*glint*tungsten.rgb-.24*joint*ink);
		// A recessed edge runs unbroken around the ceiling.
		float cove = 1.-smoothstep(.5,1.8,abs(run-8.));
		ink += tungsten.rgb*.20*cove*horizontal*detail;
		float stripe = abs(mod(x+y*.18,11.)-5.5);
		ink *= 1.-.11*detail*(1.-step(.5,wallpaper))*smoothstep(2.1,2.7,stripe)*wall*(1.-horizontal);
	}
	return ink;
}

void fragment() {
	vec2 pixel = fwidth(pane);
	float detail = 1.-smoothstep(.46,1.16,max(pixel.x,pixel.y));
	if (covered(pane)) discard;
	vec2 shift = view.xy*vec2(8.,5.);
	vec2 lamp = bulb + .5*shift;
	vec2 local = pane-.5*shift;
	float warmth = pool((pane-lamp)*vec2(.024,.023));
	bool shell = layer>1.5 && layer<2.5;
	vec3 lit = COLOR.rgb;
	if (shell) {
		vec3 hit = room_hit(pane,shift);
		lit = plaster(hit,lamp,shift,detail);
		local = hit.xy;
	} else if (layer<1.5) {
		// Let the real lit wall show through small dressing below the
		// resolving power of the lens. Clue shapes and guests stay opaque.
		COLOR.a *= mix(.20,1.,detail);
	}
	float value = dot(lit, vec3(.32,.53,.15));
	lit *= 1.+phase.x*warmth;
	float gleam = min(1.25,state.y+.86*state.z);
	float bounce = smoothstep(.0,.76,value);
	float enamel = smoothstep(.11,.34,lit.g-max(lit.r,lit.b));
	vec3 dark = vec3(.027,.035,.098)+vec3(.059,.073,.14)*value;
	vec3 sheen = mix(vec3(.38,.55,.82), vec3(.10,.18,.28), state.x);
	// The two low-lit rooms still catch a reflection on the brass or
	// enamel, and a small warm pool on nearby surfaces. A power cut
	// extinguishes both. The guest stays in silhouette in front.
	float pilot = smoothstep(.0,.04,state.x)*(1.-smoothstep(.1,.45,state.x));
	vec2 point = night_light + .5*shift;
	float spill = pilot * pool((pane-point)*vec2(.036,.031));
	float glint = pilot * step(2.5,layer) * mix(.67,1.,detail);
	float light = max(state.x,max(.56*glint,.39*spill));
	vec3 paint = mix(dark,lit,light) + gleam*bounce*sheen*(1.-enamel);
	paint += spill * (1.-enamel) * vec3(.24,.092,.02);
	paint += enamel*vec3(.0,.75,.36)*gleam*(1.-state.x)*value;
	// Grey's hand also lights the back plaster during a power cut.
	paint += state.w*vec3(1.,.39,.073)*pool((pane-flame)*vec2(.017,.018))*(.15+.72*bounce);
	if (phase.y >= 0.) {
		float bar = 1.-smoothstep(.0,4.,abs(local.y-phase.y));
		paint += vec3(.048,.083,.12)*bar*warmth*bounce*state.x;
	}
	float grain = 1.-smoothstep(.14,.38,pixel.x);
	if (grain > .0) {
		float noise = fract(52.982*fract(dot(floor(local*4.),vec2(.06711,.00584))));
		paint += (noise-.5)*(.014+.026*bounce)*grain;
	}
	float edge = smoothstep(.28,.57,abs(pane.x/108.-.5));
	float top = 1.-smoothstep(0.,33.,pane.y);
	paint *= 1.-.23*edge-.21*top;
	paint += state.x*(1.-enamel)*(1.-edge)*vec3(.11,.044,.012)*warmth;
	COLOR.rgb = paint;
}
