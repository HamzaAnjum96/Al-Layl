extends "res://src/cast/figure.gd"
## The buyer: a white suit cut with black slivers, bare headed.
const P := Parts
const E := P.EXTRA
const CUFF := E + 42

static var _cuts: Array = []


static func wear() -> Array:
	if not _cuts.is_empty():
		return _cuts
	var c := Costumes._new()
	var white := P.Ink.new("#ccc8ec", "#8f90cf", "#fad6bb", "#d9a184")
	var black := P.Ink.new("#0f1540", "#0f1540", "#120f1d", "#120f1d")
	var gold := P.Ink.new("#b07a50", "#b07a50", "#f0922e", "#f0922e")
	var shirt := P.Ink.new("#1a2150", "#1a2150", "#1b2136", "#1b2136")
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
		P.cut(c[side], P.run(CUFF + side * 4, 4), shirt)
		P.cut(c[side], P.run(E + 30 + side * 6, 6), gold)
	_cuts = c
	return c


func _init() -> void:
	super()
	size = 2.56
	cloth_hz = 3.
	cloth_ease = .5
	build.merge({
		"open": .46, "neck": Vector2(3.6, 3.2), "shoulder": Vector2(11.9, 5.6), "chest": Vector2(9.6, 6.0), "waist": Vector2(6.9, 5.4),
		"hip": Vector2(8.0, 6.2), "mid": Vector2(9.0, 7.4), "hem": Vector2(10.2, 9.0), "skirt": 18., "tail": 1.05,
		"thigh": 4.3, "knee": 3.4, "ankle": 2.7, "arm": Vector3(2.2, 1.9, 1.45), "sleeve": Vector3(2.9, 2.3, 2.5), "cuff": 1.70, "bell": 2.2,
		"head": Vector2(.96, .98), "peak": 1., "yoke": 3.7, "hand": 1.2, "nape": 2.0, "crane": 3.6, "inset": 2.5, "drape": 1.9
	}, true)
	dress(wear())


func _dress_extra(_dt: float) -> void:
	# The open collar runs down to one button.
	patch(E, 0., [Vector2(-.0, -1.0), Vector2(-.0, 1.0), Vector2(2.92, .06)])
	# The lapels' edges swell towards the notch, and the notch cuts back in.
	patch(E + 3, .3, [Vector2(1.36, .78), Vector2(1.56, .86), Vector2(2.92, .06)])
	patch(E + 6, -.3, [Vector2(1.36, -.78), Vector2(2.92, .06), Vector2(1.56, -.86)])
	patch(E + 9, .5, [Vector2(1.22, .92), Vector2(1.34, .70), Vector2(1.18, .46)])
	patch(E + 12, -.5, [Vector2(1.22, -.92), Vector2(1.18, -.46), Vector2(1.34, -.70)])
	# Pockets.
	patch(E + 15, .9, [Vector2(3.46, .30), Vector2(3.40, 1.20), Vector2(3.52, 1.16)])
	patch(E + 18, -.9, [Vector2(3.46, -.30), Vector2(3.52, -1.16), Vector2(3.40, -1.20)])
	# The coat parts below the button and at each side.
	patch(E + 21, .07, [Vector2(3.2, .06), Vector2(6., .24), Vector2(6., -.10)])
	patch(E + 24, -1.25, [Vector2(3.5, -1.75), Vector2(6., -1.55), Vector2(6., -1.92)])
	patch(E + 27, 1.25, [Vector2(3.5, 1.75), Vector2(6., 1.92), Vector2(6., 1.55)])
	for i in 2:
		# Wide shirt cuffs, with a gold button hanging low on each.
		var m := P.ARM + i * P.ARM_SIZE + P.SLEEVE + 3
		var dir := (on_stage(wrist[i]) - on_stage(elbow[i])).normalized()
		var a := pts[m + 4]
		var b := pts[m + 5]
		var out := 1. - smoothstep(.0, .8, tuck[i])
		var on := dir * 2.5 * size * out
		var top := a.lerp(b, lerpf(.5, .05, out))
		var low := b.lerp(a, lerpf(.5, .05, out))
		lay(CUFF + i * 4, PackedVector2Array([top, top + on, low + on, low]))
		var down := smoothstep(-.5, .5, (b.y - a.y) / maxf(1., a.distance_to(b)))
		var at := a.lerp(b, lerpf(.27, .73, down)) + on * .5
		for k in 6:
			pts[E + 30 + i * 6 + k] = at + Vector2(.78 * size * out, 0.).rotated(PI * k / 3.)
