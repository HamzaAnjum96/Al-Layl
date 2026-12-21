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
	float lip = .48+.32*(1.-smoothstep(3.,18.,y));
	vec3 reflected = vec3(.24,.48,.95)*(.36*moon+.23*fine+.14*broad)
		+vec3(.88,.38,.079)*lantern*.54+vec3(.98,.083,.108)*bar*.48;
	float mask = smoothstep(.05,.23,body.g)*(1.-smoothstep(.67,.96,body.g));
	// The shoulder bead flashes at a grazing angle. A narrower amber rim
	// follows the warm lamp while the sky rolls across the roof.
	float crest = 1.-smoothstep(.01,1.6,abs(y-2.4));
	float sill = 1.-smoothstep(.03,1.26,abs(y-52.1));
	float glint = 1.-smoothstep(2.,14.,abs(mod(u,149.)-8.));
	body += (lip+.76*crest+.52*sill)*reflected*mask;
	body += (.37*crest+.24*sill)*glint*vec3(.8,.93,1.)*mask;
	// Slanted ghost images of opposite buildings stack over the seats.
	// Posts and narrow glints slide at different speeds in the glazing.
	float pane = smoothstep(12.,19.,y)*(1.-smoothstep(49.,55.,y));
	float pane_x = u - motion.x*.3 - .42*roll;
	float pole = 1.-smoothstep(.56,2.4,abs(mod(pane_x,82.)-17.));
	float block = step(13.,mod(pane_x,36.));
	float stripe = 1.-smoothstep(1.,2.4,abs(mod(pane_x,71.)-42.));
	float glass = pane*smoothstep(.08,.27,body.r);
	float shade = smoothstep(.04,.24,body.r-body.b);
	// Keep the glow from the saloon lamps distinctly warmer than wet glass.
	float shop = smoothstep(19.,25.,y)*(1.-smoothstep(32.,44.,y));
	body *= 1.-.14*shade*shop;
	body += vec3(.16,.055,.012)*shop*shade;
	// Light beyond the far windows drifts against the carriage. Mask to
	// the amber back wall so the silhouettes actually occlude the sweep.
	float far_row = smoothstep(28.,31.,y)*(1.-smoothstep(39.,42.,y));
	float wash = 1.-smoothstep(3.,36.,abs(mod(x-motion.x*.08,121.)-58.));
	body += shade * far_row * wash * vec3(.32,.28,.13);
	body *= (1.-glass*(.21*pole+.075*block));
	body += glass*(vec3(.105,.163,.23)*stripe+.16*reflected);
	vec2 drops = (at+vec2(0.,-motion.z*11.))/vec2(4.6,21.);
	float n = fract(52.982*fract(dot(floor(drops),vec2(.06711056,.00583715))));
	vec2 bead = fract(drops)-vec2(n,.2+.55*fract(n*23.));
	float trail = (1.-smoothstep(.01,.14,abs(bead.x)))*smoothstep(-.26,.0,bead.y);
	trail *= (1.-smoothstep(.015,.086,bead.y))*smoothstep(.4,.56,n);
	body += vec3(.29,.44,.65)*trail*(1.-smoothstep(.34,1.02,fwidth(at.x)))*pane;
	COLOR.rgb = body*vec3(.95,.89,.86)+vec3(.017,.029,.072);
}
