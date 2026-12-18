shader_type canvas_item;
render_mode unshaded;
uniform float clock;
uniform vec3 power = vec3(1.);
varying vec2 at;

// Keep the animation at the vertex level. The awning and building do not move.
void vertex() {
	at = VERTEX;
	if (UV.x > 1.5) {
		float fold = smoothstep(400.,451.,at.y);
		float air = .64 * sin(clock * 2.35 + at.x * .042) + .36 * sin(clock * 3.73 + at.x * .017);
		VERTEX += vec2(-1.65 + 3.5*air, 1.22*air) * fold;
		COLOR.rgb *= 1. + .12 * fold * air;
	}
}

float grain(vec2 p) {
	vec3 h = fract(p.xyx*vec3(.1031, .1030, .0973));
	h += dot(h, h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}

float bulb(vec2 delta) {
	float r2 = dot(delta,delta);
	return (1. - smoothstep(.25,5.,r2))/(1.+r2*1.7);
}

void fragment() {
	vec3 ink = COLOR.rgb;
	float tooth = grain(floor(at * 1.4))-.5;
	float lit = dot(ink,vec3(.33, .57, .1));
	if (at.x > 527.) {
		if (at.y <= 454.) {
			float ledge = smoothstep(0.,29.,at.y-143.);
			float selvedge = smoothstep(0.,20.,min(at.x-565.,1042.-at.x));
			if (at.x>568. && at.x<1036. && at.y>142. && at.y<410.) {
				// Individual ceramic tiles have slightly different glazes.
				vec2 cell = vec2(at.x-570., at.y-154.) / vec2(41.,16.);
				cell.x -= .5*mod(floor(cell.y),2.);
				float ceramic = grain(floor(cell))-.5;
				ink = ink*(.4+.54*ledge*selvedge+ceramic*.19);
				ink += (.021*ceramic+.042*tooth)*vec3(.75,.54,.95);
			}
			vec2 d = (at-vec2(808.,274.)) / vec2(168.,112.);
			float hot = bulb(d) + .46*bulb(d+vec2(.81,.21));
			float metal = max(0., lit-.22);
			float glint = bulb((at-vec2(862.,425.)) / vec2(142.,18.));
			ink += power.y*vec3(.34,.021,.128)*(hot + metal*1.4+glint);
		} else if (at.x>585. && at.x<1021.) {
			vec3 surround = ink;
			float shop = smoothstep(585.,627.,at.x)*(1.-smoothstep(997.,1021.,at.x));
			shop *= smoothstep(454.,462.,at.y);
			vec2 under = (at - vec2(810.,471.)) / vec2(231.,69.);
			// The crimson marquee throws a long, soft pool across the glass.
			// Let the left-hand machines fall into shade behind the pale coat.
			float reflected = smoothstep(749.,891.,at.x);
			ink += bulb(under) * vec3(.32,.069,.154);
			ink *= mix(vec3(.76,.81,.9),vec3(1.), reflected);
			if (at.y < 622.) {
				float chase = max(0.,cos(3.2*clock + floor(at.x/39.) * 1.61));
				ink *= .87 + .34*lit*chase;
			}
			ink += power.y * vec3(.122,.026,.093) * max(0.,lit-.23);
			// When the sign goes out, only the aisle's safety lights and moon remain.
			float doors = smoothstep(740.,769.,at.x)*(1.-smoothstep(850.,880.,at.x));
			vec3 unlit = vec3(.035,.048,.078)+vec3(.28,.34,.45)*lit;
			unlit += vec3(.43,.24,.055)*doors*lit;
			ink = mix(surround,mix(unlit,ink,power.y),shop);
		}
		ink *= mix(vec3(.58,.69,.87), vec3(1.), power.y);
		vec2 blade = (at-vec2(1114.,304.)) / vec2(92.,208.);
		ink += bulb(blade)*vec3(.028,.248,.459)*power.z;
	} else if (at.x>87.) {
		if (at.y < 418.) {
			vec2 d = (at - vec2(317.,305.)) / vec2(183.,43.);
			ink += power.x*vec3(.43,.135,.027)*(bulb(d)+lit*.36);
			float soffit = smoothstep(380.,403.,at.y) * (1.-smoothstep(404.,418.,at.y));
			ink += vec3(.275,.086,.021)*soffit;
		} else {
			float rim = bulb((at-vec2(271.,464.))/vec2(112.,81.));
			ink += vec3(.175,.055,.018)*rim*smoothstep(418.,443.,at.y);
			ink += power.x*vec3(.08,.025,.012)*lit;
		}
	}
	COLOR.rgb = ink + .027*tooth;
}
