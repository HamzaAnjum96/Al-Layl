shader_type canvas_item;
render_mode unshaded;
uniform vec3 motion;
uniform vec2 spill = vec2(1.);
varying vec2 at;

void vertex() {at = VERTEX;}

void fragment() {
	float x = motion.x + motion.y*(at.x-223.);
	if (x > 566.) discard;
	float y = at.y;
	vec3 body = COLOR.rgb;
	float roll = max(0.,6.-y) - max(0.,y-66.)*.65;
	float u = x + .46*y + roll;
	// The canopy and shop remain still as the curved shoulder passes.
	float moon = 1.-smoothstep(9.,110.,abs(u-400.));
	float lantern = (1.-smoothstep(10.,112.,abs(u-155.)))*spill.x;
	float bar = (1.-smoothstep(9.,91.,abs(u-547.)))*spill.y;
	float fine = 1.-smoothstep(1.,8.,abs(mod(u,172.)-75.));
	float broad = 1.-smoothstep(10.,51.,abs(mod(u,205.)-153.));
	float lip = .46+.41*(1.-smoothstep(3.,18.,y));
	vec3 reflected = vec3(.22,.48,.95)*(.35*moon+.16*fine+.21*broad)
		+vec3(.88,.38,.079)*lantern*.42+vec3(.98,.083,.108)*bar*.48;
	float mask = smoothstep(.05,.23,body.g)*(1.-smoothstep(.67,.96,body.g));
	body += lip*reflected*mask;
	// Slanted ghost images of opposite buildings stack over the seats.
	// Posts and narrow glints slide at different speeds in the glazing.
	float pane = smoothstep(12.,19.,y)*(1.-smoothstep(49.,55.,y));
	float pane_x = u - motion.x*.3 - .42*roll;
	float pole = 1.-smoothstep(.56,2.4,abs(mod(pane_x,82.)-17.));
	float block = step(13.,mod(pane_x,36.));
	float stripe = 1.-smoothstep(1.,2.4,abs(mod(pane_x,71.)-42.));
	float glass = pane*smoothstep(.095,.28,body.r);
	body *= (1.-glass*(.106*pole+.065*block));
	body += glass*(vec3(.094,.144,.18)*stripe+.31*reflected);
	vec2 drops = (at+vec2(0.,-motion.z*11.))/vec2(4.6,21.);
	float n = fract(52.982*fract(dot(floor(drops),vec2(.06711056,.00583715))));
	vec2 bead = fract(drops)-vec2(n,.2+.55*fract(n*23.));
	float trail = (1.-smoothstep(.01,.14,abs(bead.x)))*smoothstep(-.26,.0,bead.y);
	trail *= (1.-smoothstep(.015,.086,bead.y))*smoothstep(.4,.56,n);
	body += vec3(.29,.44,.65)*trail*(1.-smoothstep(.34,1.02,fwidth(at.x)))*pane;
	COLOR.rgb = body*.90+vec3(.02,.046,.095);
}
