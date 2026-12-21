extends "res://src/ink.gd"
## The wet footprint lives on the quay. Picking up or tearing the page
## cannot pull its ripples along, nor cut an impact short.
const BEADS := [Vector2(-18,34), Vector2(-9,58), Vector2(14,43), Vector2(19,29)]
var impact := INF
var peel := INF
var contact := false
var plane := Transform2D.IDENTITY
var tint := Color.WHITE

# Two short displacements share the quay's wet layer and light. Freeze
# the actual contact points so a camera move, hit or snatch cannot tow
# the spray after the owner. The first wave follows the escaping heel,
# the second spreads from a planted hand.
var heel_age := INF
var palm_age := INF
var _heel := Vector2.ZERO
var _palm := Vector2.ZERO
var _scale := Vector2.ONE


func skid(actor, u: float, duration: float, dt: float) -> void:
	if heel_age == INF and u >= .14:
		_heel = actor.position + actor.rig.sole(1)*actor.scale
		_scale = actor.scale * V(actor.heading,1.)
		heel_age = (u-.14)*duration - dt
		show()
	if palm_age == INF and u >= .50:
		_palm = actor.position + (actor.rig._stance.hands[0] + V(0.,5.))*_scale
		palm_age = (u-.50)*duration - dt
		show()


func _spray(origin: Vector2, age: float, kick: float) -> void:
	if age >= .65: return
	var swash := origin + V(10.*kick,1.)*_scale
	_ring(swash,age/.65,49.*absf(_scale.x)*kick,.84)
	_ring(origin,(age-.05)/.38,25.*absf(_scale.x)*kick,.53)
	if age > .49: return
	for i in 12:
		# Droplets leave the advancing edge in staggered arcs.
		var spread := fposmod(1.61*i,1.)
		var span := (.22+.15*spread)*sqrt(kick)
		var u := (age-.009*i)/span
		if u <= 0. or u >= 1.: continue
		var x := (23.+34.*fposmod(.42*i,1.)) * kick
		var h := 228.*span*span
		var tip := origin+V(1.65*i*kick+x*u,-4.*h*u*(1.-u))*_scale
		var dir := V(x,4.*h*(2.*u-1.)).normalized()*_scale
		var bright := Color(tint,.92*(1.-smoothstep(.78,1.,u)))
		var streak := tip-dir*(1.1+2.4*spread)
		draw_line(streak,tip,Color(.44,.66,1.,bright.a*.44),1.75,true)
		draw_line(streak,tip,bright,.92,true)
		if i%3 == 0: draw_circle(tip,1.14,bright,true,-1,true)


func reset() -> void:
	heel_age = INF
	palm_age = INF
	impact = INF
	peel = INF
	contact = false
	hide()


func advance(dt: float, page) -> void:
	if not page.wet:
		if visible or heel_age < INF: reset()
		return
	var touching: bool = page.visible and page._splash >= 0. and page._splash < INF
	if not visible and not touching:
		return
	heel_age += dt
	palm_age += dt
	impact += dt
	peel += dt
	if touching and not contact:
		# The impact can land partway through a simulation step.
		impact = page._splash
		peel = INF
		plane = page.transform
		show()
	if touching or heel_age < .65:
		tint = page.paper_tint
	if not touching and contact:
		peel = 0.
	contact = touching
	if not touching and peel > .84 and minf(heel_age, palm_age) >= .65:
		hide()
	queue_redraw()


func _ring(at: Vector2, t: float, radius: float, strength: float) -> void:
	if t < 0. or t >= 1.: return
	var r := radius * sqrt(t)
	draw_set_transform(at, -.025, V(1., .26))
	var bright := Color(tint, strength * (1. - t))
	var dark := Color(.06,.06,.21,bright.a * .75)
	draw_arc(Vector2.ZERO,r+2.,.17,2.8,21,dark,2.6,true)
	draw_arc(Vector2.ZERO,r,.26,1.24,10,bright,2.5,true)
	draw_arc(Vector2.ZERO,r,1.51,2.98,12,bright,1.65,true)
	draw_arc(Vector2.ZERO,r,-2.97,-1.65,13,bright,1.4,true)
	draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	_spray(_heel, heel_age, 1.)
	_spray(_palm, palm_age, .58)
	var low := plane * V(2., 12.)
	if impact < .52:
		_ring(low, impact / .51, 52., .78)
		_ring(plane * V(-12.,9.), (impact - .062) / .4, 29., .47)
		for bead: Vector2 in BEADS:
			var age := impact * 198. / bead.y
			if age >= 1.: continue
			var at := plane * V(bead.x,11.) + V(bead.x * age, -bead.y * age * (1. - age))
			var trail := V(bead.x, bead.y * (2. * age - 1.)).normalized()
			draw_line(at, at - trail * 2.7, Color(tint,.91), 1.35, true)
	if peel < .84:
		# A dark damp patch dissolves back into the moving reflection.
		var wet := 1. - smoothstep(.04,.84,peel)
		draw_set_transform_matrix(plane)
		g(Color(.18,.08,.23,wet * .22),Color(.035,.03,.15,wet * .78),
				[-21,-12, 20,-13, 22,11, 12,12, 8,10, -20,13])
		p(Color(tint,wet * .49), [-22,13,-16,11,-3,12,-9,13])
		p(Color(tint,wet * .57), [8,12,21,9,22,11,12,13])
		draw_set_transform(Vector2.ZERO)
		_ring(low,peel / .48,36.,.55)
		# Water trails the rising corner. The drop returns to the same
		# strip of paving a little later than the paper.
		var hit := low + V(24.,-3.)
		if peel < .29:
			var u := peel / .29
			var bead := hit + V(-7.*(1.-u),-77.*u*(1.-u))
			draw_line(bead,bead + V(-.5,-3.8),Color(tint,.76),1.35,true)
			draw_circle(bead,1.26,Color(tint,.93),true,-1,true)
		_ring(hit,(peel-.29)/.39,18.,.78)
