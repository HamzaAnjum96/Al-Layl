shader_type canvas_item;
render_mode unshaded;

// Local steel coordinates keep the stipple and runoff on the same
// gusset, even when the foreground moves faster than the avenue.
varying vec2 point;
uniform vec4 pendant; // centre, wick, scene time
uniform vec4 carriage; // head, tail, headlight switch, lightning

void vertex() {
	point = VERTEX;
}

float grain(vec2 p) {
	return fract(52.982*fract(dot(p,vec2(.06711056,.00583715))));
}

void fragment() {
	vec2 uv = point;
	vec2 coverage = fwidth(uv);
	float fine = 1.-smoothstep(.35,1.65,max(coverage.x,coverage.y));
	vec3 base = COLOR.rgb;
	// Blue-grey values describe wet enamel, red oxide marks copper
	// trim and the inward-facing edges of the rivets and rolled plate.
	float copper = smoothstep(.04,.32,base.r-base.b);
	float gloss = smoothstep(.05,.56,max(base.r,base.b*.68));
	float court = .10+.90*gloss;
	vec3 night = mix(base,vec3(.32,.39,.67)*base.r,copper);
	vec2 d = (uv-pendant.xy)*vec2(.0056,.0064);
	float reach = pendant.z/(1.+dot(d,d));
	float graze = 1.-smoothstep(2.,35.,abs(uv.x-.034*uv.y-50.));
	vec3 amber = vec3(1.,.419,.092);
	vec3 blue = vec3(.38,.53,1.);
	vec3 colour = night+reach*amber*(.365*court+.105*graze);
	colour = mix(colour,base*1.11+vec3(.13,.074,.02),copper*min(1.,reach*2.3));

	// As a train crosses behind the post, the headlamp makes one
	// broad pass. Window reflections follow close behind it.
	float dz = (uv.y-436.)*.008;
	float train = 1./(1.+dz*dz);
	float dx = (uv.x-carriage.x+39.)*.010;
	float head = carriage.z/(1.+dx*dx);
	float passing = smoothstep(carriage.x-26.,carriage.x+33.,uv.x)
		*(1.-smoothstep(carriage.y-33.,carriage.y+26.,uv.x));
	float windows = .5+.5*cos((uv.x-carriage.x)*.061);
	colour += amber*train*court*(.68*head+.18*passing*windows);
	colour += blue*court*.69*carriage.w;
	float grit = grain(floor(uv*vec2(1.7,2.2)))-.5;
	colour += (.033+.062*gloss)*grit*fine;
	// Thin trails meet the wet lips of the seams. Runoff has several
	// speeds so that the nearest post never looks like a moving print.
	if (uv.x<75.) {
		float strip = (uv.x-.027*uv.y)*.16;
		float offset = grain(vec2(floor(strip),11.));
		float bead = 1.-smoothstep(.014,.119,abs(fract(strip)-.12-.76*offset));
		float wet = fract(uv.y*.028+offset*24.-pendant.w*(.24+.84*offset));
		float tail = smoothstep(.06,.73,wet)*(1.-smoothstep(.73,.78,wet));
		float rim = 1.-smoothstep(.007,.057,abs(wet-.705));
		colour += fine*bead*(tail*.036+.26*rim)*(.56*blue+amber*(reach+head*train));
	}
	COLOR.rgb = colour;
}
