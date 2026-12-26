extends "res://src/cast/figure.gd"
## The buyer: a white suit cut with black slivers, bare headed.
const P := Parts
const E := P.EXTRA

static var _cuts: Array = []


static func wear() -> Array:
	if not _cuts.is_empty():
		return _cuts
	var c := Costumes._new()
	var white := P.Ink.new("#ccc8ec", "#8f90cf", "#fad6bb", "#d9a184")
	var black := P.Ink.new("#0f1540", "#0f1540", "#120f1d", "#120f1d")
	var gold := P.Ink.new("#b07a50", "#b07a50", "#f0922e", "#f0922e")
	var core: P.Cut = c[P.Layer.CORE]
	Costumes._legs(core, white, Costumes.skin())
	P.garment(core, [P.NECK, P.SHOULDER, P.CHEST, P.WAIST, P.HIP, P.MID, P.HEM], white)
	Costumes._cast(core, white)
	for i in 3:
		P.dart(core, E + 21 + i * 3, black)
	P.dart(core, E, black)
	for i in [3, 6, 9, 12, 15, 18]:
		P.dart(core, E + i, black)
	var top: P.Cut = c[P.Layer.TOP]
	Costumes._head(top, Costumes.skin())
	for side in 2:
		Costumes._arm(c, side, black, white)
		P.cut(c[side], P.run(E + 30 + side * 6, 6), gold, PackedInt32Array(), false)
	_cuts = c
	return c


func _init() -> void:
	super()
	size = 2.56
	cloth_hz = 3.
	cloth_ease = .5
	build.merge({
		"open": 0.78, "neck": Vector2(3.6, 3.2), "shoulder": Vector2(11.4, 4.8), "chest": Vector2(9.4, 5.6), "waist": Vector2(6.7, 4.7),
		"hip": Vector2(8.0, 5.9), "mid": Vector2(8.9, 7.0), "hem": Vector2(10.0, 8.2), "skirt": 18., "tail": 1.05,
		"thigh": 4.3, "knee": 3.4, "ankle": 2.7, "arm": Vector3(2.4, 2.1, 2.0), "sleeve": Vector3(3.6, 3.2, 2.8), "cuff": 1.74,
		"head": Vector2(.96, .98)
	}, true)
	dress(wear())


func _dress_extra(_dt: float) -> void:
	# The open collar runs down to one button.
	patch(E, 0., [Vector2(-.0, -1.0), Vector2(-.0, 1.0), Vector2(2.92, .06)])
	# The lapels' edges swell towards the notch, and the notch cuts back in.
	patch(E + 3, .3, [Vector2(1.42, .74), Vector2(1.70, .84), Vector2(2.92, .06)])
	patch(E + 6, -.3, [Vector2(1.42, -.74), Vector2(2.92, .06), Vector2(1.70, -.84)])
	patch(E + 9, .5, [Vector2(1.36, .80), Vector2(1.66, .46), Vector2(1.42, .48)])
	patch(E + 12, -.5, [Vector2(1.36, -.80), Vector2(1.42, -.48), Vector2(1.66, -.46)])
	# Pockets.
	patch(E + 15, .9, [Vector2(3.42, .48), Vector2(3.46, 1.30), Vector2(3.66, 1.30)])
	patch(E + 18, -.9, [Vector2(3.42, -.48), Vector2(3.66, -1.30), Vector2(3.46, -1.30)])
	# The coat parts below the button and at each side.
	patch(E + 21, .07, [Vector2(3.25, .06), Vector2(6., .44), Vector2(6., -.20)])
	patch(E + 24, -1.25, [Vector2(3.9, -1.15), Vector2(6., -1.05), Vector2(6., -1.42)])
	patch(E + 27, 1.25, [Vector2(3.9, 1.15), Vector2(6., 1.42), Vector2(6., 1.05)])
	for i in 2:
		var w := on_stage(wrist[i])
		var dir := (w - on_stage(elbow[i])).normalized()
		var c := w - dir * 1.9 * size
		for k in 6:
			pts[E + 30 + i * 6 + k] = c + Vector2(.62 * size, 0.).rotated(PI * k / 3.)
