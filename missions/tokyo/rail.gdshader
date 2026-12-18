shader_type canvas_item;
render_mode unshaded;

// Rolled sides pass through stationary cyan light from the shopping street.
// The rain streaks stay with the carriage, the red pulse with the crossing.
uniform vec3 motion;
uniform vec3 lighting;
varying vec2 panel;
void vertex(){
	panel = VERTEX;
}
void fragment(){
	float x = motion.x + panel.x*motion.y;
	if (x < 1195.) discard;
	float y = panel.y;
	float roll = max(0., 30.-y)*.74 - max(0.,y-169.)*.46;
	float u = x+.37*(y-96.)+roll;
	vec3 base = COLOR.rgb;
	float value = dot(base,vec3(.23,.66,.11));
	float roof = 1.-smoothstep(17.,39.,y);
	float rib = smoothstep(179.,185.,y)*(1.-smoothstep(206.,212.,y));
	float coat = smoothstep(.05,.43,value) * (1.-smoothstep(204.,229.,y));
	float strip = 1.-smoothstep(12.,45.,abs(u-1255.));
	float chill = 1.-smoothstep(1200.,1510.,u);
	float pulse = 1.-smoothstep(20.,149.,length(vec2(u-1319.,y-88.)));
	float blue = 1.-smoothstep(0.,160.,abs(u-1462.));
	float gloss = 1. - smoothstep(9.,32.,abs(mod(u,215.)-74.));
	float fine = 1.-smoothstep(1.,7.,abs(mod(u,215.)-96.));
	vec3 signs = vec3(.03,.64,.99)*lighting.y*(chill*.65+strip*.54)
		+ vec3(.78,.08,.53)*lighting.x*(strip*.2+chill*.3)
		+ vec3(.96,.13,.04)*lighting.z*pulse*.45;
	vec3 spec = vec3(.39,.65,.98)*(.16*blue + .23*gloss + .17*fine);
	float wet = .27 + .3 * roof + .09 * rib + .29 * coat;
	// Fine sliding beads read on the pane under magnification. Keep
	// the moving silhouette quiet when it spans only a few phone pixels.
	float detail = 1. - smoothstep(.52,1.45,fwidth(panel.x));
	vec2 drops = (panel + vec2(0., -motion.z*8.)) / vec2(8.,34.);
	vec2 tile = floor(drops);
	float noise = fract(52.982*fract(dot(tile,vec2(.06711056,.00583715))));
	vec2 bead = fract(drops) - vec2(noise,.2+.65*fract(noise*11.));
	float trail = (1.-smoothstep(.01,.095,abs(bead.x))) * smoothstep(-.14,.04,bead.y);
	trail *= (1.-smoothstep(.04,.086,bead.y))*smoothstep(.4,.56,noise);
	float glass = step(58.,y)*(1.-step(139.,y));
	base += .29 * detail * glass * trail * vec3(.67,.87,1.);
	COLOR.rgb = base*.87 + (signs+spec)*wet;
}
