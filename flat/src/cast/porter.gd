extends "res://src/cast/figure.gd"
## The porter: mustard tunic and turban, a black sash, bare arms and shins.
const P := Parts
const E := P.EXTRA

static var _cuts: Array = []


static func wear() -> Array:
	if not _cuts.is_empty():
		return _cuts
	var c := Costumes._new()
	var gold := P.Ink.new("#c98a55", "#7d5663", "#ffab48", "#b3652f")
	var crease := P.Ink.new("#6a4a60", "#6a4a60", "#9a562b", "#9a562b")
	var ink := Costumes.skin()
	var core: P.Cut = c[P.Layer.CORE]
	Costumes._legs(core, ink)
	P.panel(core, [P.WAIST, P.HIP, P.MID, P.HEM], gold)
	P.dart(core, E + 15, crease)
	P.dart(core, E + 24, crease)
	P.panel(core, [P.NECK, P.SHOULDER, P.CHEST, P.WAIST], gold)
	P.dart(core, E + 12, crease)
	P.panel(core, [E, E + 6], P.Ink.new("#1b1f56", "#10143f", "#2a1a24", "#1a111d"))
	var top: P.Cut = c[P.Layer.TOP]
	Costumes._head(top, ink)
	P.panel(top, [P.HAT + 12, P.HAT + 6, P.HAT], gold)
	P.dart(top, E + 18, crease)
	P.dart(top, E + 21, crease)
	for side in 2:
		Costumes._arm(c, side, ink, gold, true)
	_cuts = c
	return c


func _init() -> void:
	super()
	size = 2.95
	build.merge({
		"neck": Vector2(3.4, 3.4), "shoulder": Vector2(10.8, 5.2), "chest": Vector2(10.0, 6.8), "waist": Vector2(7.6, 5.8),
		"hip": Vector2(8.6, 6.8), "mid": Vector2(10.2, 8.6), "hem": Vector2(12.0, 10.4), "skirt": 27., "tail": 1.15,
		"arm": Vector3(2.9, 2.3, 1.6), "sleeve": Vector3(4.6, 4.7, 5.2), "cuff": .84, "thigh": 4.0, "knee": 2.8, "ankle": 1.8,
		"hat": [[.3, 2.8, 5.5, 6.4, .10], [-.6, 6.0, 6.5, 7.9, .16], [-.2, 9.6, 4.6, 5.2, .10]]
	}, true)
	dress(wear())


func _dress_extra(_dt: float) -> void:
	between(E, P.WAIST, P.CHEST, .10)
	between(E + 6, P.WAIST, P.HIP, .62)
	patch(E + 12, -.9, [Vector2(1., -.55), Vector2(2.85, -.50), Vector2(2.85, -1.35)])
	patch(E + 15, -.8, [Vector2(4.4, -.45), Vector2(6., -.62), Vector2(6., -1.15)])
	patch(E + 24, 1.1, [Vector2(4.4, 1.), Vector2(6., 1.4), Vector2(6., .95)])
	hat_folds(E + 18)
