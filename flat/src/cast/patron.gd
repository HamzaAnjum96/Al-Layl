extends "res://src/cast/figure.gd"
## The patron: settled in a chair with a glass of tea, red shawl over plum.
const P := Parts
const E := P.EXTRA

static var _cuts: Array = []


static func wear() -> Array:
	if not _cuts.is_empty():
		return _cuts
	var c := Costumes._new()
	var plum := P.Ink.new("#4a2a6c", "#2c1b52", "#8c3560", "#54243f")
	var red := P.Ink.new("#8f2b52", "#531c48", "#e0403f", "#9a2636")
	var ink := Costumes.skin()
	var core: P.Cut = c[P.Layer.CORE]
	Costumes._legs(core, ink)
	P.panel(core, [P.NECK, P.SHOULDER, P.CHEST, P.WAIST, P.HIP, P.MID, P.HEM], plum)
	P.dart(core, E + 18, ink)
	P.cut(core, P.run(E + 12, 5), red, Vector2(-.3, .95), PackedInt32Array(), false)
	P.dart(core, E + 21, red.off())
	var top: P.Cut = c[P.Layer.TOP]
	P.cut(top, P.run(P.THROAT, 4), ink)
	P.panel(top, [E, E + 6], red)
	P.cut(top, P.run(P.HEAD, P.HEAD_SIZE), ink)
	for side in 2:
		Costumes._arm(c, side, ink, null, true)
	_cuts = c
	return c


func _init() -> void:
	super()
	size = 3.1
	seat = 1.
	gait.rooted = true
	build.merge({
		"neck": Vector2(3.4, 3.4), "shoulder": Vector2(9.4, 5.2), "chest": Vector2(9.0, 6.4), "waist": Vector2(7.4, 6.0),
		"hip": Vector2(8.0, 7.4), "mid": Vector2(9.0, 8.4), "hem": Vector2(9.6, 9.0), "skirt": 40., "tail": .8,
		"arm": Vector3(3.0, 2.5, 1.7), "sleeve": Vector3(0., 0., 0.), "cuff": 1.
	}, true)
	dress(wear())


func _dress_extra(_dt: float) -> void:
	_ring(E, on_stage(neck + chest_u * 2.4 + chest_f * .3), chest_l, chest_f, 4.0, 4.3)
	_ring(E + 6, on_stage(neck - chest_u * 3.8 + chest_f * .8), chest_l, chest_f, 9.6, 7.0)
	# One end of the shawl falls across the chest into the lap.
	patch(E + 12, -.1, [Vector2(1., -1.25), Vector2(1., .25), Vector2(3., .75), Vector2(4., .55), Vector2(3., -.35)])
	patch(E + 21, .1, [Vector2(1., -.3), Vector2(3., .5), Vector2(3., .05)])
	# The robe folds off the near knee.
	pts[E + 18] = on_stage(knee[1]) + Vector2(-2., -2.) * size
	pts[E + 19] = pts[P.HEM + 3]
	pts[E + 20] = pts[P.HEM + 1]
