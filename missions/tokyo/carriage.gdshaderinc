uniform vec2 train;
uniform ivec3 dark_panes;

// Read the coach once in rail coordinates, for either direction. Return
// the power behind the glass, and the shadow of the actual car body.
// The pitch changes by a unit either side of the middle door.
vec2 carriage(float source, float blur) {
	float offset = (source-train.x)*train.y;
	int car = int(clamp(floor(.5-offset/452.),0.,2.));
	float local = offset + 452.*float(car) + 223.;
	float bank = clamp(floor((local-21.)/114.),0.,3.);
	float pane = local-bank*114.+float(bank==1.);
	float right = step(76.5,pane);
	int bit = min(6,int(bank*2.+right));
	float bulb = float(1-((dark_panes[car] >> bit)&1));
	float end = car == 0 ? 352. : 422.;
	float row = smoothstep(22.,38.,local)*(1.-smoothstep(end-12.,end,local));
	float window = strip(pane-57.-39.*right,15.,blur);
	// Track-side edge of the stair tower. Test the light's origin as
	// well as the receiving patch, before broadening it on wet stone.
	float clear = 1.-smoothstep(480.,540.,source);
	return vec2(row*bulb*window,strip(local-223.,216.,10.))*clear;
}
