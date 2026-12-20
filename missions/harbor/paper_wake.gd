extends "res://src/ink.gd"
## The wet footprint lives on the quay. Picking up or tearing the page
## cannot pull its ripples along, nor cut an impact short.
const BEADS := [Vector2(-18,34), Vector2(-9,58), Vector2(14,43), Vector2(19,29)]
var impact := INF
var peel := INF
var contact := false
var plane := Transform2D.IDENTITY
var tint := Color.WHITE


func reset() -> void:
	impact = INF
	peel = INF
	contact = false
	hide()


func advance(dt: float, page) -> void:
	if not page.wet:
		if visible: reset()
		return
	var touching: bool = page.visible and page._splash >= 0. and page._splash < INF
	if not visible and not touching:
		return
	impact += dt
	peel += dt
	if touching and not contact:
		# The impact can land partway through a simulation step.
		impact = page._splash
		peel = INF
		plane = page.transform
		show()
	if touching:
		tint = page.paper_tint
	elif contact:
		peel = 0.
	contact = touching
	if not touching and peel > .84:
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
