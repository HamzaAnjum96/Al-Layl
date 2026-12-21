extends "res://src/ink.gd"
## Tear the envelope at the folds. All five pieces sample the original
## illustration and start in its exact pose, including a spill or pickup.
const Letter = preload("res://src/actors/letter.gd")
const Breeze = preload("res://src/air/breeze.gd")
const WAX := 4
const CENTRES := [Vector2(-15, 0), Vector2(15, 0), Vector2(0, -10), Vector2(0, 10), Vector2.ZERO]
const KICKS := [Vector2(-127, -114), Vector2(147, -86), Vector2(61, -227), Vector2(-58, 38), Vector2(42, -145)]
const ROLL := [-3.4, 3.1, -5.6, 4.2, 9.3]
const FLIP := [6.05, 14.6, 4.85, 12.67, 5.31]
var _faces: Array[PackedVector2Array] = []
var _uv: Array[PackedVector2Array] = []
var _ink: Array[Color] = []
var _pivot: Array[Transform2D] = []
var _speed := PackedVector2Array()
var _land := PackedFloat32Array()
var _hands: Array[Node2D] = []
var _hold := PackedVector2Array()
var _pinch: Array[Transform2D] = []
var _start := Transform2D.IDENTITY
var _paper := Color.WHITE
var _key: Callable
var _clock := 0.
var wet := false
var deck := 0.
var age := 0.


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	z_index = 1
	# Shared torn edges, counterclockwise around the seal. The rough
	# inner polygon keeps the entire wax stamp on its own scrap.
	_face([-23,-14, -16,-8, -15,-9, -8,-5, -6,-2, -7,2, -6,5,
		-11,8, -13,7, -23,15])
	_face([23,-14, 16,-8, 14,-9, 8,-4, 7,1, 8,4, 6,6, 11,8, 13,7, 23,15])
	_face([-23,-14, -16,-8, -15,-9, -8,-5, 0,-7, 8,-4, 14,-9, 16,-8, 23,-14])
	_face([-23,15, -13,7, -11,8, -6,5, -3,8, 2,9, 6,6, 11,8, 13,7, 23,15])
	_face([-8,-5, 0,-7, 8,-4, 7,1, 8,4, 6,6, 2,9, -3,8, -6,5, -7,2, -6,-2])
	reset()


func _face(raw: Array) -> void:
	var poly := pts(raw)
	var uv := PackedVector2Array()
	for v in poly:
		uv.append((v + V(23.,14.)) / V(46.,29.))
	_faces.append(poly)
	_uv.append(uv)
	_pivot.append(Transform2D.IDENTITY)
	_ink.append(Color.WHITE)


func reset() -> void:
	hide()
	_hands.clear()
	_key = Callable()
	_pinch.clear()
	_hold.clear()
	age = 0.


func split(post: Node2D, at: Vector2, floor_y: float, stamp: float) -> void:
	reset()
	_start = post.transform
	_paper = post.paper_tint
	_key = post.key_at
	_clock = stamp
	wet = post.wet
	deck = maxf(floor_y, _start.origin.y + 9.)
	for i in post._holders.size():
		var hand: Node2D = post._holders[i]
		_hands.append(hand)
		_hold.append(hand.hand_point())
		_pinch.append(_start * post._grips[i])
	post._holders.clear()
	post._grips.clear()
	_speed.clear()
	_land.clear()
	# A hit away from centre kicks the stamp across the tear. A page
	# lying on wet stone has less lift and settles back very quickly.
	var push := (_start.origin - at).limit_length(19.)
	for i in CENTRES.size():
		var v: Vector2 = KICKS[i] + push * (4. if i == WAX else 1.7)
		v *= lerpf(1., .56, smoothstep(.6,1.,post.pitch))
		var h := maxf(.1, deck - (_start * CENTRES[i]).y - 5.)
		var g := _gravity(i)
		_speed.append(v)
		_land.append((sqrt(v.y * v.y + 2. * g * h) - v.y) / g)
	show()
	advance(0.)


func held_by(actor: Node2D) -> bool:
	return visible and _hands.has(actor)


func _gravity(i: int) -> float:
	return 860. if i == WAX else 438.


func advance(dt: float) -> void:
	if not visible or age >= 1.72:
		return
	age += dt
	for i in _faces.size():
		var t := minf(age, _land[i])
		var arc := clampf(t / maxf(.001, _land[i]), 0., 1.)
		var air := sin(PI * arc)
		var centre: Vector2 = _start * CENTRES[i]
		var v := _speed[i]
		var pos := centre + V(v.x * t / (1. + .61 * t), t * (v.y + .5 * _gravity(i) * t))
		var roll: float = ROLL[i] * t
		var wax := i == WAX
		if not wax:
			# Lift opposite corners and let the loose paper travel with
			# the same gust that pulls the scarf on the quay.
			pos.x += 57. * Breeze.displacement(_clock + t,t,centre.x)
			pos.x += 11. * air * sin(i * 2. + 9.2 * t)
			roll += .52 * air * sin(11. * t + i)
		if i < 2 and t < .15:
			# For a breath the torn wings stay between the fingertips.
			for j in _hands.size():
				var left := _hold[j].x < _start.origin.x
				if left == (i == 0):
					var grip: Vector2 = _hands[j].hand_point() - _hold[j]
					var peel := smoothstep(.022, .15, t)
					pos = (centre + grip).lerp(pos, peel)
					roll *= peel
		var landing := maxf(0., age - _land[i])
		var skid := smoothstep(0., .23, landing)
		pos.x += skid * v.x * .072
		pos.y -= (8. if wax else 2.7) * sin(PI * minf(1., landing / .18))
		roll += skid * (.9 if wax else -.17)
		var flat := smoothstep(.74, 1., arc)
		var turn := cos(t * FLIP[i])
		var axis := Transform2D(_start.get_rotation() + roll, pos)
		axis.x *= lerpf(_start.x.length(), 1., smoothstep(0., .13, t))
		# Follow the original vertical basis through the flip. A wet
		# envelope has already been skewed into the ground plane.
		axis.y = (_start.y.rotated(roll) * turn).lerp(axis.y, flat)
		# Flatten both world axes onto the quay. Scaling only the
		# paper's local Y left the wax standing on edge after a spin.
		var pitch := 1. - .62 * flat
		axis.x.y *= pitch
		axis.y.y *= pitch
		axis.y += axis.x * (.12 * air)
		_pivot[i] = axis.translated_local(-CENTRES[i])
		# Store the fold shadow separately from the local illumination.
		# A lamp cut changes both the floating paper and its reflection.
		var shade := (.53 if turn < 0. else .0) * air + flat * .34
		_ink[i] = Color.WHITE.lerp(Color("99879e"), shade)
	queue_redraw()


func tint_at(at: Vector2) -> Color:
	if not _key.is_valid(): return _paper
	var light: Vector4 = _key.call(at + V(0.,112.))
	var local := Color(.80,.85,1.).lerp(Color(1.,.99,.85),light.x)
	return _paper.lerp(local, smoothstep(.0,.16,age))


func paint_pieces(canvas: Node2D, plane: Transform2D, reflected: bool) -> void:
	for i in _faces.size():
		var at: Vector2 = _pivot[i] * CENTRES[i]
		var colour := _ink[i] * tint_at(at)
		if reflected:
			colour.a = .82 * (1. - smoothstep(.77, 1., age / maxf(_land[i], .001)))
			if colour.a < .001:
				continue
		canvas.draw_set_transform_matrix(plane * _pivot[i])
		# The wax is thicker than the paper. A burgundy bevel keeps
		# the stamp visible for the instant its face turns edge-on.
		if i == WAX and age > .0:
			var depth := smoothstep(0.,.12,age) * (1.-smoothstep(.55,1.,absf(_pivot[i].determinant())))
			canvas.draw_set_transform_matrix(plane * _pivot[i].translated(V(.4, 2.4) * depth))
			canvas.draw_circle(Vector2.ZERO, 6., Color("672033") * colour, true, -1., true)
			canvas.draw_set_transform_matrix(plane * _pivot[i])
		canvas.draw_colored_polygon(_faces[i], colour, _uv[i], Letter.SEAL)
		if i == WAX and age > .03:
			var catch := pow(maxf(0.,sin(14. * age - .26)),4.) * colour.a
			catch *= 1. - smoothstep(.76,.94,age)
			var size := Vector2(13.,2.1)
			canvas.draw_texture_rect(GLINT, Rect2(V(0.,-4.)-size,2.*size),false,
					Color(colour.lightened(.32),catch))
	canvas.draw_set_transform(Vector2.ZERO)


func _draw() -> void:
	for i in _faces.size():
		var at: Vector2 = _pivot[i] * CENTRES[i]
		var shade := 1. - smoothstep(5., 38., deck - at.y)
		if shade > 0.:
			glow(V(at.x, deck), 17., Color(.06,.03,.16,shade * .68), .26)
	if wet:
		var ring := (age - _land[WAX]) / .36
		if ring > 0. and ring < 1.:
			var hit := _start.origin.x + _speed[WAX].x * _land[WAX] / (1. + .61 * _land[WAX])
			draw_set_transform(V(hit,deck),0.,V(1.,.23))
			var tint := tint_at(V(hit,deck))
			draw_arc(Vector2.ZERO,34.*sqrt(ring),.12,3.58,17,Color(tint,.7*(1.-ring)),2.8,true)
			draw_arc(Vector2.ZERO,28.*sqrt(ring),3.51,6.19,13,Color(tint,.45*(1.-ring)),2.,true)
			draw_set_transform(V(hit,deck))
			# A narrow fan of displaced rain. Each droplet lands before
			# the ring goes dark. The higher lobes trail the low spray.
			for j in 9:
				var flight := minf(1., ring * (1.24 + .37 * sin(5.4*j)))
				if flight >= 1.: continue
				var side := -1. if j % 2 else 1.
				var x := side * flight * (31. + 13.*cos(3.94*j))
				var y := -4.*flight*(1.-flight)*(13.+6.*sin(2.19*j))
				var tip := V(x,y)
				var tail := tip - V(side, 2.9 * (flight-.5)) * (4.4 - 3.*flight)
				draw_line(tip,tail,Color(tint,.85*(1.-flight)),1.3,true)
				dot(Color(tint.lightened(.45),1.-flight),x,y,1.6-.81*flight)
	paint_pieces(self, Transform2D.IDENTITY, false)
	if age < .11:
		for i in _hands.size():
			var thumb := _pinch[i]
			thumb.origin += _hands[i].hand_point() - _hold[i]
			thumb.x *= 1. - smoothstep(.032, .11, age)
			draw_set_transform_matrix(thumb)
			draw_texture_rect(Letter.GRIP, Rect2(-9.,-7.,16.,10.), false)
