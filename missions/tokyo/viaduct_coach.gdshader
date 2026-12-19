shader_type canvas_item;
render_mode unshaded;
uniform vec3 motion;
varying vec2 at;

void vertex() {at=VERTEX;}

void fragment() {
	float x=motion.x+motion.y*(at.x-223.);
	if (x>566.) discard;
	float y=at.y;
	vec3 body=COLOR.rgb;
	float roll=max(0.,6.-y)-max(0.,y-66.)*.65;
	float u=x+.46*y+roll;
	// Moonlight breaks over the curved shoulders. The pool on the
	// platform stays in world space while the glass carries the rain.
	float cast = 1.-smoothstep(9.,110.,abs(u-400.));
	float amber = 1.-smoothstep(10.,104.,abs(u-108.));
	float fine=1.-smoothstep(1.,8.,abs(mod(u,172.)-75.));
	float broad=1.-smoothstep(10.,51.,abs(mod(u,205.)-153.));
	float lip=.55+.58*(1.-smoothstep(3.,18.,y));
	vec3 reflected = vec3(.22,.48,.95)*(.48*cast+.17*fine+.32*broad)
		+vec3(.85,.32,.066)*amber*.43;
	float mask=smoothstep(.05,.23,body.g)*(1.-smoothstep(.67,.96,body.g));
	body+=lip*reflected*mask;
	vec2 drops=(at+vec2(0.,-motion.z*11.))/vec2(4.6,21.);
	float n=fract(52.982*fract(dot(floor(drops),vec2(.06711056,.00583715))));
	vec2 bead=fract(drops)-vec2(n,.2+.55*fract(n*23.));
	float trail=(1.-smoothstep(.01,.14,abs(bead.x)))*smoothstep(-.26,.0,bead.y);
	trail*=(1.-smoothstep(.015,.086,bead.y))*smoothstep(.4,.56,n);
	body+=vec3(.29,.44,.65)*trail*(1.-smoothstep(.34,1.02,fwidth(at.x)))*
		smoothstep(12.,19.,y)*(1.-smoothstep(49.,55.,y));
	COLOR.rgb=body*.89+vec3(.026,.065,.139);
}
