extends RefCounted
## Incident light on the narrow footpath between the hotel and the cab.
## Each calculation is per person or loose prop, independent of magnification.
const P = preload("res://missions/new_york/projection.gd")
const GOLD := Color("ffaf62")
const PAPER := Color("ffd698")
const RED := Color("ff3547")
const SHOP_X := [1534., 1654., 1767., 1875.]
var _rail := Vector4.ZERO
var _west := Vector3.ZERO
var _power := Vector4.ZERO
var _shops := 0
var _kitchen := 0.
var _wall := 0.
var _east := 0.
var _cab := Vector4.ZERO
var _driver := Vector2.ZERO
var _rgb := Color.BLACK
var _bias := 0.
var _weight := 0.
var _lamps := Vector4.ZERO
var _panes := Vector3.ZERO
var _lobby := 0.
var _wings := Vector2.ONE
var _library := false


func bind(avenue, cab, rail: Vector4, river: Vector3, drift: Vector2) -> void:
	var walk := drift * P.LENS * P.WALK_DEPTH
	_wall = drift.x * P.LENS.x * P.PIVOT - walk.x
	_east = drift.x * P.LENS.x * P.SHOP_DEPTH - walk.x
	_power = avenue._district
	_shops = avenue._shops
	_kitchen = avenue._kitchen.x + drift.x * P.LENS.x * avenue._kitchen.y - walk.x
	_lobby = avenue.marquee
	_wings = avenue.wings
	_library = avenue.library
	_panes = avenue._panes + Vector3.ONE * _wall
	for i in 4:
		_lamps[i] = 0. if avenue.dark_lamps & (1 << i) else avenue._lamp_x[i] + _wall
	_rail = rail - Vector4(walk.x, walk.x, 0., 0.)
	_west = Vector3(river.x - walk.x, river.y - walk.y, river.z)
	var near: Vector2 = cab.transform * cab.LENSES[0] - walk
	var far: Vector2 = cab.transform * cab.LENSES[1] - walk
	_cab = Vector4(near.x, near.y, far.x, far.y)
	_driver = cab.lenses()


func _add(hue: Color, amount: float, delta: float) -> void:
	if amount <= .0001:
		return
	_rgb += hue * amount
	_weight += amount
	_bias += clampf(delta / 63., -1., 1.) * amount


func _pool(dx: float, radius: float) -> float:
	return 1. - smoothstep(4., radius, absf(dx))


# A low headlight can catch boots and a wet hem. Only the scattered
# return reaches a shoulder or the underside of a passing umbrella.
func _beam(at: Vector2, lamp: Vector2, on: float) -> void:
	var dx := at.x - lamp.x
	if on == 0. or dx < 0. or dx > 241.:
		return
	var reach := smoothstep(0., 33., dx) * _pool(dx - 44., 197.)
	var below := smoothstep(-72., -4., at.y - lamp.y)
	_add(PAPER, reach * (.11 + .45 * below), -dx)


func sample(at: Vector2) -> Color:
	_rgb = Color.BLACK
	_weight = 0.
	_bias = 0.
	var x := at.x
	var door := P.DOOR_X + _wall - x
	var wing := _wings.x if door > 0. else _wings.y
	var strength := lerpf(1., wing, smoothstep(21., 99., absf(door)))
	_add(GOLD, 1.15 * _lobby * strength * _pool(door, 258.), door)
	for i in 4:
		if _lamps[i] > .0:
			var dx := _lamps[i] - x
			_add(GOLD, .87 * _pool(dx, 162.), dx)
	if _power.z > .0:
		var gallery := _panes.x - x
		var flowers := _panes.y - x
		var shade := _panes.z - x
		_add(PAPER, .31 * _pool(gallery, 80.), gallery)
		_add(GOLD, .33 * _pool(flowers, 79.), flowers)
		if _library:
			_add(PAPER, .54 * _pool(shade, 103.), shade)
	if x < 660.:
		_beam(at, Vector2(_cab.x, _cab.y), _driver.x)
		_beam(at, Vector2(_cab.z, _cab.w), _driver.y)
		_add(GOLD, _west.z * .64 * _pool(x - _west.x, 226.), _west.x - x)
	if x > 1190.:
		var alley := 1455. + _east - x
		var neon := 1532. + _east - x
		var gate := _kitchen - x
		_add(GOLD, .94 * _power.x * _pool(alley, 128.), alley)
		_add(RED, .88 * _power.y * _pool(neon, 152.), neon)
		_add(PAPER, .34 * _power.w * _pool(gate, 86.), gate)
		for i in 4:
			if _shops & (1 << i):
				var dx: float = SHOP_X[i] + _east - x
				_add(RED if i == 2 else GOLD, .64 * _pool(dx, 106.), dx)
	if _rail.y > _rail.x:
		var lead := x - _rail.x
		var tail := _rail.y - x
		var windows := smoothstep(.0, 70., lead) * smoothstep(.0, 70., tail)
		var stripe := fposmod(lead, 440.) - 220.
		_add(PAPER, windows * (.11 + .26 * _pool(stripe, 218.)), -stripe)
		_add(PAPER, .76 * _rail.z * _pool(lead + 37., 163.), -lead)
		_add(RED, .39 * _rail.w * _pool(tail, 94.), tail)
	var exposure := 1. - exp(-1.43 * _weight)
	_rgb *= exposure / maxf(.0001, _weight)
	_rgb.a = _bias / (.15 + _weight)
	return _rgb
