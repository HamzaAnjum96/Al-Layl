extends "res://src/cast/figure.gd"
## The coffee house's server: a long cream robe with a plum sash.
const P := Parts
const E := P.EXTRA

static var _cuts: Array = []


static func wear() -> Array:
	if not _cuts.is_empty():
		return _cuts
	var c := Costumes._new()
	var cream := P.Ink.new("#a9a4d8", "#6a68ae", "#ffd9ac", "#b98263")
	var plum := P.Ink.new("#43235a", "#2d1a48", "#5c2140", "#3f1730")
	var fold := P.Ink.new("#5d5aa3", "#5d5aa3", "#a8755a", "#a8755a")
	var ink := Costumes.skin()
	var core: P.Cut = c[P.Layer.CORE]
	Costumes._legs(core, ink)
	P.panel(core, [P.NECK, P.SHOULDER, P.CHEST, P.WAIST, P.HIP, P.MID, P.HEM], cream)
	for i in [12, 15, 18]:
		P.dart(core, E + i, fold)
	P.panel(core, [E, E + 6], plum)
	var top: P.Cut = c[P.Layer.TOP]
	Costumes._head(top, ink)
	P.panel(top, [P.HAT + 12, P.HAT + 6, P.HAT], cream)
	for side in 2:
		Costumes._arm(c, side, ink, cream, true)
	_cuts = c
	return c


func _init() -> void:
	super()
	size = 3.0
	build.merge({
		"neck": Vector2(3.2, 3.2), "shoulder": Vector2(10.2, 5.2), "chest": Vector2(9.6, 6.6), "waist": Vector2(7.8, 6.0),
		"hip": Vector2(8.4, 6.8), "mid": Vector2(9.6, 8.0), "hem": Vector2(11.4, 9.6), "skirt": 44., "tail": 1.1,
		"arm": Vector3(2.7, 2.2, 1.6), "sleeve": Vector3(4.2, 4.4, 4.6), "cuff": 1.34, "bell": 1.6,
		"hat": [[.2, 2.9, 5.5, 6.3, .22], [-1.0, 5.8, 6.1, 7.6, .30], [-.6, 8.6, 5.4, 6.4, .22]]
	}, true)
	dress(wear())


func _dress_extra(_dt: float) -> void:
	between(E, P.WAIST, P.CHEST, .22)
	between(E + 6, P.WAIST, P.HIP, .66)
	patch(E + 12, -.75, [Vector2(4., -.7), Vector2(6., -.55), Vector2(6., -.98)])
	patch(E + 15, .65, [Vector2(5., .55), Vector2(6., .82), Vector2(6., .52)])
	patch(E + 18, -.9, [Vector2(1., -.4), Vector2(2.7, -.75), Vector2(2.7, -1.35)])
