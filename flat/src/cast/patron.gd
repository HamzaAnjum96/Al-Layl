extends "res://src/cast/figure.gd"
## The patron: settled in a chair with a glass of tea, red shawl over plum.
## Sitting, a robe is drawn by the knees: along the lap, up to a peak, and
## down to a slanted hem. These shapes hang from the hips and the neck.
const P := Parts
const E := P.EXTRA
const LAP := E
const FACET := E + 8        # peak, near hem, far hem, its under corner, two along the seat
const UNDER := E + 14
const SHAWL := E + 18
const CREASE := E + 26
const SASH := E + 32
const BREAST := E + 37

static var _cuts: Array = []


static func wear() -> Array:
	if not _cuts.is_empty():
		return _cuts
	var c := Costumes._new()
	var plum := P.Ink.new("#5a2f72", "#3a2058", "#862a56", "#5f2350")
	var lap := P.Ink.new("#4b2966", "#301c50", "#7a2a56", "#5c2148")
	var dusk := P.Ink.new("#33224f", "#33224f", "#552a58", "#552a58")
	var red := P.Ink.new("#a02c50", "#701f48", "#cf3441", "#a02432")
	var ink := P.Ink.new("#0e1238", "#0e1238", "#181225", "#181225")
	var core: P.Cut = c[P.Layer.CORE]
	# The robe hides everything above the shins.
	for i in 2:
		var at := P.LEG + i * P.LEG_SIZE
		P.cut(core, P.run(at + 6, 5), ink)
		P.strip(core, PackedInt32Array([at + 2, at + 4]), PackedInt32Array([at + 3, at + 5]), ink)
	P.panel(core, [P.NECK, P.SHOULDER, P.CHEST, P.WAIST], ink)
	P.cut(core, P.run(BREAST, 4), dusk)
	P.cut(core, P.run(SASH, 5), red)
	P.cut(core, P.run(UNDER, 4), ink)
	P.cut(core, P.run(LAP, 6), lap, PackedInt32Array([0, 1, 5, 1, 2, 5, 2, 3, 5, 3, 4, 5]))
	P.cut(core, PackedInt32Array([FACET, FACET + 2, FACET + 3, FACET + 4, FACET + 5]), ink)
	P.cut(core, P.run(FACET, 3), plum)
	Costumes._head(c[P.Layer.TOP], ink)
	Costumes._arm(c, 0, ink, null)
	Costumes._arm(c, 1, ink, plum)
	# The shawl goes on last, over the near shoulder.
	P.cut(c[1], P.run(SHAWL, 8), red, PackedInt32Array([0, 1, 7, 1, 2, 7, 2, 6, 7, 2, 3, 6, 3, 5, 6, 3, 4, 5]))
	P.dart(c[1], CREASE, red.off())
	P.dart(c[1], CREASE + 3, red.off())
	_cuts = c
	return c


func _init() -> void:
	super()
	size = 2.72
	seat = 1.
	gait.rooted = true
	build.merge({
		"open": .50, "neck": Vector2(3.6, 3.4), "shoulder": Vector2(10.4, 5.4), "chest": Vector2(9.4, 6.4), "waist": Vector2(7.0, 5.2),
		"hip": Vector2(6.0, 6.0), "mid": Vector2(6.0, 6.0), "hem": Vector2(6.0, 6.0), "skirt": 10.,
		"arm": Vector3(2.5, 2.2, 1.6), "sleeve": Vector3(4.9, 4.6, 3.7), "cuff": 1.66, "bell": 2.2, "nape": .9
	}, true)
	dress(wear())


func _dress_extra(_dt: float) -> void:
	var u := size
	var h := on_stage(hips)
	var n := on_stage(neck)
	var lean := (n - on_stage(waist)).angle() + PI * .5
	# The free foot rocks now and then, and the cloth goes with it.
	var stir := (sin(clock * 1.5 + phase_offset) * .35 + sin(clock * .8) * .45) * (.5 + breeze)
	var lift := sin(clock * 1.62) * .12
	var low := func(at: int, row: Array) -> void:
		for i in row.size():
			var q: Vector2 = row[i]
			pts[at + i] = h + Vector2(q.x, -q.y) * u
	low.call(LAP, [Vector2(-.5, 10.6), Vector2(34.4, 19. + lift), Vector2(33., 14.), Vector2(19.4, -3.4), Vector2(8.6, -3.4), Vector2(4.6, 3.)])
	low.call(FACET, [Vector2(34.2, 18.4 + lift), Vector2(49.4 + stir, -10. + stir * .4), Vector2(26.8 + stir * .5, -20.6), Vector2(24.6 + stir * .4, -22.2), Vector2(20.6, -4.4), Vector2(17.4, -3.4)])
	low.call(UNDER, [Vector2(-7., 6.4), Vector2(8., 6.4), Vector2(9.4, -3.4), Vector2(-7., -3.4)])
	var high := func(at: int, row: Array) -> void:
		for i in row.size():
			var q: Vector2 = row[i]
			pts[at + i] = n + Vector2(q.x, -q.y).rotated(lean) * u
	high.call(BREAST, [Vector2(1.2, -4.6), Vector2(7.2, -4.0), Vector2(12.8, -13.4), Vector2(9.0, -13.0)])
	high.call(SASH, [Vector2(-6.2, -3.6), Vector2(1.6, -5.6), Vector2(12., -12.8), Vector2(15.6, -18.6), Vector2(2.8, -17.6)])
	high.call(SHAWL, [
		Vector2(-14.0, -3.4), Vector2(-9.4, 1.0), Vector2(-2.4, 2.3), Vector2(2.6, .8), Vector2(6.9, -.7), Vector2(7.4, -4.1), Vector2(2.4, -5.4), Vector2(-7., -3.4)
	])
	high.call(CREASE, [Vector2(-6.4, .5), Vector2(4.0, -2.4), Vector2(3.2, -3.4), Vector2(-9.6, -1.4), Vector2(-1.2, -4.4), Vector2(-3.4, -4.6)])
	# The sash is held at the lap, wherever the shoulders go.
	pts[SASH + 3] = pts[SASH + 3].lerp(h + Vector2(16.4, -13.) * u, .6)
	pts[SASH + 4] = pts[SASH + 4].lerp(h + Vector2(3.6, -12.4) * u, .6)
