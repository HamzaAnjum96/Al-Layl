extends RefCounted
## Small, local samples on each walker's plane. RGB is incident light,
## alpha is the weighted horizontal direction shared by cloth and shadows.
const AMBER := Color("ff9a3b")
const PAPER := Color("ff5725")
const SODA := Color("56deff")
var _rgb := Color.BLACK
var _flux := 0.
var _side := 0.


func _begin(ambient: Color) -> void:
	_rgb = ambient
	_flux = .18
	_side = 0.


func _pool(dx: float, reach: float, hue: Color, power: float) -> void:
	if absf(dx) >= reach or power <= 0.:
		return
	var amount := (1. - smoothstep(6., reach, absf(dx))) * power
	_rgb += hue * amount
	_flux += amount
	_side += amount * clampf(dx / 51., -1., 1.)


func _finish() -> Color:
	# Roll off excess light without washing the red signs to white. In
	# particular, one remaining bulb must not be renormalised to full power.
	var peak := maxf(_rgb.r, maxf(_rgb.g, _rgb.b))
	var excess := maxf(0., peak - .75)
	var key := _rgb * (1. - excess * excess / ((.37 + excess) * peak))
	key.a = .5 + .5 * _side / _flux
	return key


func _train(rail, x: float, gain: float) -> void:
	if gain <= 0.:
		return
	var dir: float = rail.direction
	var lead = rail.coaches[0]
	var lamps: Vector2 = rail.headlights()
	for j in 2:
		if lamps[j] <= 0.:
			continue
		var bulb: float = rail.train_x + dir * (lead.HEADS[j].x - 223.)
		var d := bulb - x
		var power := lamps[j] * gain
		# The beam leads the cab. Only the glint remains behind the lamp.
		_pool(d, 167., Color("ffe7b7"), power * (.50 - .38 * smoothstep(0., 98., d * dir)))
	for coach in rail.coaches:
		if not coach.visible or absf(coach.position.x - x) > 298.:
			continue
		for i in 6 + int(coach.serial > 0):
			var slot: int = coach.WINDOWS[i] if i < 6 else 381
			if coach.extinguished.has(slot):
				continue
			var pane: float = coach.position.x + dir * (slot + 18. - 223.)
			if absf(pane - x) < 75.:
				_pool(pane - x, 75., Color("ffb268"), .34 * gain * rail.openness(pane))


func bridge(rail, at: Vector2, base: Color) -> Color:
	var gain := (1. - smoothstep(535., 677., at.x)) * (1. - smoothstep(37., 104., absf(at.y - 492.)))
	if gain <= 0.:
		return base
	_begin(base)
	_flux = .31
	_side = (base.a * 2. - 1.) * _flux
	var signal_light = rail._signal
	var active := 0 if signal_light._stop else 1
	if active not in signal_light.broken:
		var hue := Color("ff1e09") if active == 0 else Color("35ff93")
		_pool(411.5 - at.x, 104., hue, .18 * gain)
	_train(rail, at.x, gain)
	return _finish()


func street(scene, at: Vector2) -> Color:
	var x := at.x
	_begin(Color(.235, .31, .515))
	if x < 830.:
		var pole = scene.pole
		var shops = scene.rail._shops
		var stair = scene.gallery
		var alley := 1. - smoothstep(431., 539., x)
		# The near lantern hangs over the road. The five distant globes and
		# the train are recessed behind the corner of the boarding house.
		_pool(pole._at.x - x, 161., AMBER, pole.power * (.93 + .39 * smoothstep(520., 706., pole._at.y)))
		if alley > 0.:
			for i in shops.LAMP.size():
				if not shops._broken.has(i):
					var size: float = shops.SIZES[i]
					_pool(shops.LAMP[i].x - x, 108. * size, PAPER, .55 * size * alley)
			var wiring: Dictionary = shops._circuit
			var bar := .56 * float(0 not in wiring) + .44 * float(1 not in wiring)
			_pool(271. - x, 112., AMBER, .64 * bar * alley)
			for bulb in [292, 323, 384]:
				if not wiring.has(bulb):
					_pool(bulb + 14. - x, 63., Color("ffdeb1"), .11 * alley)
			var bath = shops.bath
			_pool(bath.DOOR.get_center().x - x, 113., Color("ffbf84"), .35 * (1. - bath.travel) * alley)
			if bath.cut == INF:
				_pool(bath.SIGN.get_center().x - x, 75., PAPER, .23 * alley)
			_train(scene.rail, x, .30 * alley)
		var sign: Vector2 = stair.bar_light()
		if sign.y > 0.:
			_pool(sign.x - x, 139., Color("ffb64e"), .89)
		_pool(stair.INK.LAMPS[2].x - x, 138., AMBER, .84 * stair._bulbs.z)
	if x > 722.:
		var shop = scene.kitchen
		var fixtures: Vector4 = shop.fixtures()
		_pool(shop.BLADE.get_center().x - x, 153., Color("ff3123"), 1.19 * shop.ramen)
		for i in 2:
			_pool(shop.FIXTURES.LAMPS[i] - x, 124., PAPER, .89 * fixtures[i])
			_pool(shop.FIXTURES.SODA[i] + 29. - x, 86., SODA, .96 * fixtures[i+2])
		for i in 3:
			_pool(shop.DOWNLIGHTS[i] - x, 139., Color("ffb54e"), .87 * shop.counter[i])
		_pool(scene.district.BLADE.get_center().x - x, 139., PAPER, .39 * scene.district.blade)
	return _finish()
