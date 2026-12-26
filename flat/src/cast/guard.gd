extends "res://src/cast/figure.gd"
## The guard: near black, an indigo mantle, two orange bands, a tall spear.
const P := Parts
const E := P.EXTRA
const BELT := E
const STRIPE := E + 27
const BORDER := E + 39

static var _cuts: Array = []


static func wear() -> Array:
	if not _cuts.is_empty():
		return _cuts
	var c := Costumes._new()
	var robe := P.Ink.new("#141d57", "#0d1238", "#251c4e", "#120f2a")
	var indigo := P.Ink.new("#3340a4", "#202a78", "#54479e", "#2b2566")
	var band := P.Ink.new("#c4764f", "#8d4f5c", "#f39a50", "#c4683f")
	var ink := Costumes.skin()
	var core: P.Cut = c[P.Layer.CORE]
	Costumes._legs(core, ink)
	P.panel(core, [P.CHEST, P.WAIST, P.HIP, P.MID, P.HEM], robe)
	P.panel(core, [BORDER, P.HEM], indigo)
	for i in 3:
		P.cut(core, P.run(STRIPE + i * 4, 4), indigo, Vector2(-.4, .9), PackedInt32Array(), false)
	P.panel(core, [P.NECK, P.SHOULDER, P.CHEST], indigo)
	P.dart(core, E + 24, robe.off())
	P.panel(core, [BELT, BELT + 6], band)
	P.panel(core, [BELT + 12, BELT + 18], band)
	var top: P.Cut = c[P.Layer.TOP]
	Costumes._head(top, ink)
	P.panel(top, [P.HAT + 12, P.HAT + 6, P.HAT], indigo)
	for side in 2:
		Costumes._arm(c, side, ink, robe.off(), true)
	_cuts = c
	return c


func _init() -> void:
	super()
	size = 3.05
	cloth_hz = 1.7
	build.merge({
		"neck": Vector2(3.2, 3.2), "shoulder": Vector2(11.2, 5.0), "chest": Vector2(9.8, 6.2), "waist": Vector2(6.8, 5.0),
		"hip": Vector2(8.0, 6.2), "mid": Vector2(10.4, 8.4), "hem": Vector2(13.6, 11.2), "skirt": 34., "tail": 1.7,
		"arm": Vector3(3.2, 2.7, 1.7), "sleeve": Vector3(3.8, 3.7, 2.9), "cuff": 1.72,
		"hat": [[.3, 3.0, 5.4, 6.2, .26], [-.5, 5.9, 5.7, 7.1, .34], [-.2, 8.9, 5.0, 6.0, .30]]
	}, true)
	dress(wear())


func _dress_extra(_dt: float) -> void:
	between(BELT, P.WAIST, P.CHEST, .30)
	between(BELT + 6, P.WAIST, P.CHEST, .03)
	between(BELT + 12, P.WAIST, P.HIP, .10)
	between(BELT + 18, P.WAIST, P.HIP, .52)
	patch(E + 24, 0., [Vector2(2., .10), Vector2(0., -.62), Vector2(0., .62)])
	# Stripes down the robe, wider at the foot.
	var n := 0
	for a in [-1.0, -.12, .80]:
		patch(STRIPE + n * 4, a, [Vector2(4., a - .05), Vector2(4., a + .05), Vector2(6., a + .16), Vector2(6., a - .10)])
		n += 1
	between(BORDER, P.MID, P.HEM, .80)
