shader_type canvas_item;
render_mode unshaded;

// Tiny parallel draws share these uniforms. Surface coordinates use the
// enamel frame of the machine or the hanging shade as their origin.
uniform bool paper = false;
uniform bool lit = true;
uniform float clock;
uniform vec2 pan;
uniform float column;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

float hash(vec2 p) {
	vec3 a = fract(p.xyx*vec3(.1031,.1030,.0973));
	a += dot(a.xyz,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}

float stroke(float x, float width) {
	return 1.-smoothstep(.0,width,abs(x));
}

vec3 fibre(vec3 ink) {
	vec2 delta = at - vec2(column,633.);
	vec2 uv = delta / vec2(16.,26.);
	float hot = max(0.,1.-dot(uv,uv)*.87);
	float centre = dot(uv,uv);
	float pulse = 1.+.032*sin(clock*5.6+column)+.028*sin(clock*7.27-column);
	if(lit){
		float hoop = fract((delta.y-.055*delta.y*(1.-uv.x*uv.x))/3.23);
		float edge = smoothstep(.11,.32,hoop)*(1.-smoothstep(.6,1.,hoop));
		float woven = hot*(.61+.24*edge+.15*hash(floor(delta*1.45)));
		// Deep cochineal around an amber core. The ribs grow more
		// pronounced as the paper wraps away from the viewer.
		float edgewise = smoothstep(.31,.97,abs(uv.x));
		float body = (1.-smoothstep(.89,1.02,abs(uv.x))) * (1.-smoothstep(.83,1.,abs(uv.y)));
		ink *= 1.-body*(1.-edge)*vec3(.085,.18,.23);
		ink *= 1.-body*edgewise*vec3(.24,.65,.67);
		ink += vec3(.21,.305,.034)*pulse*woven;
		ink += vec3(.13,.028,.004)*max(.0,1.-.39*centre);
		ink += vec3(.149,.094,.012)*stroke(delta.x+8.+.002*delta.y*delta.y,1.2)*hot;
	}
	return ink;
}

vec3 display(vec3 ink) {
	// Reflections are brightest against the unlit backing. They slide
	// across the wet cover a few pixels when the shooter pans.
	vec2 p = at+pan*vec2(3.,1.);
	float cool = smoothstep(2.,9.,at.x)*(1.-smoothstep(71.,78.,at.x));
	float belt = smoothstep(4.,12.,at.y)*(1.-smoothstep(100.,106.,at.y))*cool;
	float shine = mod(p.x+.17*p.y+column,36.);
	float sky = stroke(shine-8.,7.)+.72*stroke(shine-17.,.94);
	float lamp = stroke(p.x+.24*p.y-38.,7.)+stroke(p.x+.24*p.y-48.,1.4);
	vec3 reflection = vec3(.141,.178,.28)*sky+vec3(.199,.081,.082)*lamp;
	float shade = 1.-dot(ink,vec3(.19,.43,.16));
	ink += reflection*belt*shade;
	if(lit) {
		float led = stroke(mod(at.y-7.,30.)-3.,4.5);
		ink += vec3(.029,.195,.23)*belt*led;
		ink += vec3(.18,.27,.316)*cool*stroke(at.y-6.,3.);
		ink += vec3(.011,.028,.054)*cos(.42*at.x+.1*at.y);
	}
	float metal = stroke(at.x-2.,2.)+stroke(at.x-76.5,1.);
	ink += vec3(.16,.23,.36)*metal*sky;
	if(belt>.0) {
		// Beads catch the cyan strip at their lower edge. A few drift
		// and leave a thin darker streak down the clear pane.
		vec2 grid = at/vec2(6.5,16.5);
		vec2 k = floor(grid);
		float seed = hash(k+column);
		vec2 d = fract(grid)-vec2(.18+.61*seed,.21+hash(k+.52)*.43);
		float t = fract(.13*clock+seed*12.);
		d.y -= smoothstep(.46,.94,t)*.21;
		d *= vec2(6.5,16.5);
		float speed = smoothstep(.04,.28,t)*(1.-smoothstep(.86,.99,t));
		float drop = stroke(length(d),.73+seed*.41);
		float bead = stroke(length(d-vec2(.07,.28)),.34+seed*.36);
		ink += (vec3(.59,.84,.97)*bead-ink*.75*drop)*speed*belt;
	}
	return ink;
}

void fragment() {
	vec3 ink = COLOR.rgb;
	ink = paper ? fibre(ink) : display(ink);
	COLOR.rgb = ink + .037*(hash(floor(at*2.1))-.5);
}
