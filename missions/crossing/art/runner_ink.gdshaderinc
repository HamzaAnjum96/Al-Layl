// The runner and his wet image sample the same tailoring. These coordinates
// are local to the six-texel wardrobe, so stitches move with the actual mesh.
uniform vec4 forearm;
// Centre and local X direction of the dispatch pouch, in stage units.
uniform vec4 satchel;

vec3 coat_ink(vec3 dye, vec2 cell, vec2 world, vec3 light) {
	vec3 gilt = mix(vec3(.88,.50,.19),vec3(1.,.89,.54),smoothstep(.07,.67,light.r));
	float w = clamp(.48*length(fwidth(cell)),.42,1.8);
	if (cell.x > 201. && cell.x < 226.) {
		// Turned boot tops and the two crossings of the leather strap.
		vec2 p = cell - vec2(213.,9.);
		float binding = p.y + .26*p.x;
		float band = 1. - smoothstep(2.6-w,2.6+w,abs(binding-9.));
		float braid = 1. - smoothstep(.8-w,.8+w,abs(binding-7.5));
		float strap = min(abs(p.y-.49*p.x-24.),abs(p.y+.49*p.x-24.));
		dye = mix(dye,vec3(.07,.38,.41),band);
		dye += vec3(.11,.13,.21)*(1.-smoothstep(1.2-w,1.2+w,strap));
		dye = mix(dye,gilt,braid*.85);
	} else if (cell.x < 56. || cell.x >= 226.) {
		// The sleeve casts a soft moving bar across the chest and hip.
		vec2 point = world - forearm.xy - vec2(-3.,6.);
		vec2 axis = forearm.zw - forearm.xy;
		vec2 d = point - axis*clamp(dot(point,axis)/max(.1,dot(axis,axis)),0.,1.);
		float shadow = 1.-smoothstep(5.,16.,length(d));
		dye *= 1. - shadow*vec3(.60,.50,.28);
		if (cell.x >= 226.) {
			// The pouch rides above the skirt. A soft occlusion extends
			// past its bottom seam, taking the same turn as the leather.
			vec2 behind = world - satchel.xy - vec2(-3.,5.);
			vec2 local = vec2(dot(behind,satchel.zw), dot(behind,vec2(-satchel.w,satchel.z)));
			vec2 outside = max(abs(local) - vec2(15.,13.),vec2(0.));
			float contact = 1. - smoothstep(0.,7.,length(outside));
			dye *= vec3(1.) - vec3(.64,.60,.44)*contact;
			// A lozenge runs down the divided front panel. The gilt border
			// narrows in the inside fold where the sleeve blocks the light.
			vec2 p = cell - vec2(299.,53.);
			p.x -= .18 * p.y;
			float lozenge = abs(p.x) + .49*abs(p.y);
			float edge = 1. - smoothstep(.68-w,.68+w,abs(lozenge-3.4));
			dye = mix(dye,gilt,edge*(1.-.48*shadow));
		}
	}
	return dye;
}
