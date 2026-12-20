extends "res://missions/tokyo/spatter_layer.gd"
## A kusari-doi at the eastern end of the counter's eaves. The cups sit
## on a continuous chain. Losing one leaves the links underneath intact.
const HOOK := Vector2(1556., 580.)
const FLOOR := 777.
const COUNT := 7
const PITCH := 23.
const SHADOW := Color("0a0b24")
var _clock := 0.
var _key := Color.WHITE
var _quiet := false
var _lost := PackedFloat64Array()
var _start := PackedVector2Array()
var _bell := PackedVector2Array()


func _init() -> void:
	_lost.resize(COUNT)
	_start.resize(COUNT)
	_bell.resize(COUNT)
	reset()


func reset() -> void:
	_lost.fill(INF)
	present(0., 1., 0., false)


func present(t: float, vending: float, flash: float, reduced: bool) -> void:
	_clock = t
	_quiet = reduced
	_key = Color("526091").lerp(Color("8ad5ef"), .76 * vending).lerp(Color("cddffd"), flash * .54)
	for i in COUNT:
		_bell[i] = _hang(19. + PITCH * i)
	queue_redraw()


func _hang(below: float) -> Vector2:
	var travel := below / (FLOOR - HOOK.y)
	var sway := 0. if _quiet else 1.16 * sin(2.9 * _clock - travel) + .36 * cos(_clock * 7.)
	for i in COUNT:
		var age := _clock - _lost[i] - absf(19. + PITCH * i - below) * .00094
		if age >= 0. and age < 1.7:
			sway -= 6.7 * exp(-3. * age) * sin(19. * age)
	return HOOK + V(sin(travel * PI) * sway, below)


func cup(i: int) -> Vector2:
	var t := _clock - _lost[i]
	if t < 0.:
		return _bell[i]
	var contact := _touch(i)
	var flight := minf(t, contact)
	var bounce := clampf((t - contact) / .23, 0., 1.)
	return _start[i] + V(49. * flight + 8. * smoothstep(.0, 1., bounce),
		(460. * flight - 37.) * flight - 6. * sin(PI * bounce))


func _touch(i: int) -> float:
	return (37. + sqrt(1369. + 1840. * (FLOOR - 6. - _start[i].y))) / 920.


func strike(at: Vector2) -> String:
	if at.x < 1548. or at.y < 585. or at.x > 1613. or at.y > FLOOR:
		return ""
	for i in COUNT:
		var pos := cup(i)
		if pos.distance_squared_to(at) < 39.:
			if _lost[i] == INF:
				_lost[i] = _clock
				_start[i] = pos
				queue_redraw()
			return "metal"
	return ""


func _copper(at: Vector2, angle: float) -> void:
	# Hammered brass, the dark mouth and a cool reflection on the damp side.
	var axis := Transform2D(angle, at)
	var rim := axis * V(0., -3.)
	var u := axis.x
	var v := axis.y
	fill_shape(PackedVector2Array([rim-7.*u, rim+7.*u, at+3.*u+6.*v, at-3.*u+6.*v]), SHADOW)
	fill_shape(PackedVector2Array([rim-6.*u+v, rim+6.*u+v, at+2.*u+5.*v, at-2.*u+5.*v]), Color("583347"))
	fill_shape(PackedVector2Array([rim-5.*u+v, rim-u+v, at-u+4.*v, at-2.*u+4.*v]), Color("92564c"))
	seg(rim-6.*u, rim+6.*u, 1.35, Color("c68961"))
	seg(rim-5.*u, at-2.*u+4.*v, 1.75, Color(_key,.78))
	seg(at-2.*u+4.6*v, at+2.*u+4.6*v, 1.1, Color("ae6a52"))
	seg(rim-6.*u, rim-2.*u, 1.3, _key)


func _splash(at: Vector2, t: float, reach: float) -> void:
	var life := clampf(t, 0., 1.)
	var span := reach * sqrt(life)
	var last := at + V(span, 0)
	for i in range(1, 15):
		var a := TAU * i / 14.
		var end := at + V(cos(a), .215 * sin(a)) * span
		seg(last, end, .86, Color(_key, (.46 + .25 * sin(a)) * (1. - life)))
		last = end
	for i in 5:
		var side := -1. if i % 2 == 0 else 1.
		var kick := V(side * (.28 + .083 * i) * reach, -20. * (1. - life) * (.55 + .16 * i))
		var p := at + kick * life
		bead(p, .87, Color(_key, .82 * (1. - life)))


func _paint_plane() -> void:
	var drain := V(HOOK.x, FLOOR)
	patch(drain, V(23., 3.6), Color("090c21dd"))
	# A broken return directly under the toe. Stay behind the walkers.
	for i in 13:
		var q := float(i) / 13.
		var dx := sin(6.8 * _clock + 9. * i)
		var at := drain + V(dx * 2., i * 1.8)
		patch(at, V(5. + dx, 1.3), Color(_key, .37 * (1. - q)))
	for n in 2:
		_splash(drain, fposmod(_clock * 1.94 + n * .5, 1.), 16. + n * 6.)
	var last := HOOK
	for i in COUNT + 1:
		var end := _bell[i] if i < COUNT else drain
		var span := end - last
		seg(last, end, 2.6, SHADOW)
		for link in 3:
			var a := last + span * (link / 3.)
			var b := a + span * .28
			var w := 1.36 if link % 2 == 0 else .61
			seg(a - V(w,0), b - V(w,0), .95, Color("765058"))
			seg(a + V(w,0), b + V(w,0), 1., Color("aa6856"))
			seg(b - V(w,0), b + V(w,0), .73, Color("d69e77"))
		# The little columns accelerate together during a surge from the roof.
		var surge := .5 + .5 * sin(3.8 * _clock - .81 * i)
		var u := fposmod(_clock * (3.6 if i < COUNT else 2.1) - i * .221, 1.)
		var water := last + span * (u * u)
		seg(last - V(1.,0), end - V(2.,0), 1.8, Color(_key, .2 + .27 * surge))
		seg(water, water - V(.5, 2. + u * 3.), 1., Color(_key, .86))
		bead(water, .81, _key)
		last = end
	for i in COUNT:
		var pos := cup(i)
		var age := _clock - _lost[i]
		if age >= 0.:
			var contact := _touch(i)
			var turn := (TAU + 1.7) * minf(age / contact, 1.) + .7 * smoothstep(contact, contact + .23, age)
			_copper(pos, turn)
			if age >= contact:
				patch(V(pos.x, FLOOR), V(9., 2.), Color("08091be0"))
				if age < contact + .42:
					_splash(V(_start[i].x + 49. * contact, FLOOR), (age - contact) / .42, 21.)
			continue
		_copper(pos, (pos.x - HOOK.x) * .049)
		var drip := fposmod(_clock * 2.4 + i * .39, 1.)
		var drop := pos + V(5. + 1.76 * drip, -2. + drip * drip * 19.)
		bead(drop, 1., Color(_key, .77))
