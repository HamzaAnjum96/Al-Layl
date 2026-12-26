extends "res://src/cast/figure.gd"
## The porter: an ochre tunic and turban, a black sash, bare arms and shins.
const P := Parts
const E := P.EXTRA

static var _cuts: Array = []


static func wear() -> Array:
	if not _cuts.is_empty():
		return _cuts
	var c := Costumes._new()
	var gold := P.Ink.new("#e08a3a", "#8c5036", "#f59a3a", "#9d5729")
	var ink := Costumes.skin()
	var core: P.Cut = c[P.Layer.CORE]
	Costumes._legs(core, ink)
	P.garment(core, [P.WAIST, P.HIP, P.MID, P.HEM], gold)
	for i in 2:
		P.dart(core, E + 12 + i * 3, gold.off())
	P.garment(core, [P.NECK, P.SHOULDER, P.CHEST, P.WAIST], gold)
	Costumes._cast(core, gold)
	P.panel(core, [E, E + 6], P.Ink.new("#1d1a3a", "#1d1a3a", "#241a26", "#241a26"))
	P.dart(core, E + 18, ink)
	var top: P.Cut = c[P.Layer.TOP]
	Costumes._head(top, ink)
	Costumes._hat(top, 7, gold, gold.off())
	for side in 2:
		Costumes._arm(c, side, ink, gold)
	_cuts = c
	return c


func _init() -> void:
	super()
	size = 2.95
	build.merge({
		"open": 0.55, "neck": Vector2(3.6, 3.4), "shoulder": Vector2(10.6, 5.2), "chest": Vector2(9.6, 6.6), "waist": Vector2(7.2, 5.6),
		"hip": Vector2(8.4, 6.8), "mid": Vector2(10.4, 9.2), "hem": Vector2(12.8, 11.4), "skirt": 27., "tail": 1.3, "slant": .10,
		"arm": Vector3(2.5, 2.1, 1.5), "sleeve": Vector3(4.6, 5.2, 6.0), "cuff": .86, "thigh": 4.0, "knee": 2.7, "ankle": 1.7,
		"head": Vector2(.92, .92),
		"hat": [Vector2(5.0, 2.7), Vector2(-4.7, 2.4), Vector2(-6.2, 6.6), Vector2(-3.3, 7.5), Vector2(-3.0, 9.4), Vector2(1.2, 10.4), Vector2(6.2, 7.4)],
		"hat_front": [Vector2(4.9, 2.6), Vector2(-4.9, 2.6), Vector2(-6.1, 6.4), Vector2(-3.8, 8.2), Vector2(-2.6, 9.8), Vector2(1.6, 10.2), Vector2(6.1, 6.8)],
		"crease": [Vector2(5.6, 7.7), Vector2(-5.2, 4.7), Vector2(-5.6, 5.8), Vector2(5.4, 4.6), Vector2(-1.6, 3.4), Vector2(-1.8, 4.0)],
		"crease_front": [Vector2(5.4, 7.2), Vector2(-4.6, 4.2), Vector2(-5.0, 5.2), Vector2(4.8, 4.4), Vector2(-1.2, 3.2), Vector2(-1.4, 3.8)]
	}, true)
	dress(wear())


func _dress_extra(_dt: float) -> void:
	between(E, P.WAIST, P.CHEST, .16)
	between(E + 6, P.WAIST, P.HIP, .78)
	for side in 2:
		fold(E + 12 + side * 3, -1. if side == 0 else 1., 3.8, 1.35, .30, .55)
	patch(E + 18, 0., [Vector2(0., -.8), Vector2(0., .8), Vector2(1.3, .05)])
