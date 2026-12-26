extends "res://src/cast/figure.gd"
## The buyer: a white suit cut with black slivers, bare headed.
const P := Parts
const E := P.EXTRA

static var _cuts: Array = []


static func wear() -> Array:
	if not _cuts.is_empty():
		return _cuts
	var c := Costumes._new()
	var white := P.Ink.new("#bdbde6", "#8286c9", "#fbdfcf", "#d3a597")
	var black := P.Ink.new("#0f1540", "#0f1540", "#17111f", "#17111f")
	var gold := P.Ink.new("#8a7a90", "#8a7a90", "#f6a63c", "#f6a63c")
	var core: P.Cut = c[P.Layer.CORE]
	Costumes._legs(core, white, Costumes.skin())
	P.panel(core, [P.NECK, P.SHOULDER, P.CHEST, P.WAIST, P.HIP, P.MID, P.HEM], white)
	P.dart(core, E + 21, black)
	P.dart(core, E + 24, black)
	P.dart(core, E + 27, black)
	P.dart(core, E, black)
	for i in [3, 6, 9, 12, 15, 18]:
		P.dart(core, E + i, black)
	var top: P.Cut = c[P.Layer.TOP]
	Costumes._head(top, Costumes.skin())
	for side in 2:
		Costumes._arm(c, side, black, white, true)
		P.cut(c[side], P.run(E + 30 + side * 4, 4), gold, Vector2(0., 1.), PackedInt32Array(), false)
	_cuts = c
	return c


func _init() -> void:
	super()
	size = 2.56
	cloth_hz = 3.
	cloth_ease = .5
	build.merge({
		"neck": Vector2(3.0, 3.0), "shoulder": Vector2(10.8, 4.8), "chest": Vector2(9.6, 6.0), "waist": Vector2(7.2, 5.0),
		"hip": Vector2(8.2, 6.2), "mid": Vector2(8.9, 7.0), "hem": Vector2(9.9, 7.9), "skirt": 17., "tail": 1.05,
		"thigh": 4.5, "knee": 3.6, "ankle": 2.9, "arm": Vector3(2.7, 2.2, 2.2), "sleeve": Vector3(3.9, 3.4, 3.0), "cuff": 1.76
	}, true)
	dress(wear())


func _dress_extra(_dt: float) -> void:
	# The open collar runs down to one button.
	patch(E, 0., [Vector2(0., -.72), Vector2(0., .72), Vector2(2.86, .06)])
	# The lapels' edges swell towards the notch, and the notch cuts back in.
	patch(E + 3, .3, [Vector2(1.38, .60), Vector2(1.55, .66), Vector2(2.86, .06)])
	patch(E + 6, -.3, [Vector2(1.38, -.60), Vector2(2.86, .06), Vector2(1.55, -.66)])
	patch(E + 9, .5, [Vector2(1.38, .60), Vector2(1.60, .38), Vector2(1.46, .40)])
	patch(E + 12, -.5, [Vector2(1.38, -.60), Vector2(1.46, -.40), Vector2(1.60, -.38)])
	# Pockets.
	patch(E + 15, .9, [Vector2(3.42, .52), Vector2(3.48, 1.25), Vector2(3.62, 1.25)])
	patch(E + 18, -.9, [Vector2(3.42, -.52), Vector2(3.62, -1.25), Vector2(3.48, -1.25)])
	# The coat parts below the button and at each side.
	patch(E + 21, .07, [Vector2(3.3, .06), Vector2(6., .32), Vector2(6., -.18)])
	patch(E + 24, -1.25, [Vector2(4., -1.2), Vector2(6., -1.12), Vector2(6., -1.38)])
	patch(E + 27, 1.25, [Vector2(4., 1.2), Vector2(6., 1.38), Vector2(6., 1.12)])
	for i in 2:
		var w := on_stage(wrist[i])
		var dir := (w - on_stage(elbow[i])).normalized()
		var c := w - dir * 1.7 * size
		var r := .72 * size
		for k in 4:
			pts[E + 30 + i * 4 + k] = c + Vector2(r, 0.).rotated(PI * .5 * k)
