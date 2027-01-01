extends "res://src/cast/figure.gd"
## The porter: an ochre tunic and turban, a black sash, bare arms and shins.
const P := Parts
const E := P.EXTRA

static var _cuts: Array = []


static func wear() -> Array:
	if not _cuts.is_empty():
		return _cuts
	var c := Costumes._new()
	var gold := hat_ink()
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
	Costumes._hat(top, gold, gold.off())
	for side in 2:
		Costumes._arm(c, side, ink, gold)
	_cuts = c
	return c


static func hat_ink() -> P.Ink:
	return P.Ink.new("#e08a3a", "#8c5036", "#f59a3a", "#9d5729")

func _init() -> void:
	super()
	size = 2.95
	build.merge({
		"open": 0.55, "neck": Vector2(3.6, 3.4), "shoulder": Vector2(10.6, 5.2), "chest": Vector2(9.6, 6.6), "waist": Vector2(7.2, 5.6),
		"hip": Vector2(8.4, 6.8), "mid": Vector2(10.8, 10.0), "hem": Vector2(13.6, 12.8), "skirt": 27., "tail": 1.35, "slant": .10,
		"arm": Vector3(2.5, 2.1, 1.5), "sleeve": Vector3(4.6, 5.2, 6.0), "cuff": .86, "thigh": 4.0, "knee": 2.7, "ankle": 1.7,
		"head": Vector2(.92, .92), "nape": .5, "crane": 2.8,
		"hat": [
			Vector2(1.2, 10.4), Vector2(3.7, 8.9), Vector2(6.2, 7.4), Vector2(5.6, 5), Vector2(5, 2.7), Vector2(2.2, 2.6),
			Vector2(0, 2.55), Vector2(-2.4, 2.5), Vector2(-4.7, 2.4), Vector2(-6.2, 6.6), Vector2(-3.3, 7.5), Vector2(-3, 9.4)
		],
		"hat_front": [
			Vector2(0.4, 10.3), Vector2(2.7, 9.7), Vector2(4.8, 8.1), Vector2(6.1, 6.2), Vector2(4.9, 2.6), Vector2(2.4, 2.5),
			Vector2(0, 2.5), Vector2(-2.4, 2.5), Vector2(-4.9, 2.6), Vector2(-6.1, 6.3), Vector2(-4.4, 8), Vector2(-2.5, 9.7)
		],
		"folds": [
			[Vector3(-0.4, 7.6, 7.6), Vector3(-2.62, 4.7, 4.4), Vector3(-2.86, 5.8, 5.6)],
			[Vector3(-0.24, 4.6, 4.8), Vector3(-1.95, 3.4, 3.2), Vector3(-2, 4, 3.9)]
		]
	}, true)
	dress(wear())


func _dress_extra(_dt: float) -> void:
	between(E, P.WAIST, P.CHEST, .16)
	between(E + 6, P.WAIST, P.HIP, .78)
	for side in 2:
		fold(E + 12 + side * 3, -1. if side == 0 else 1., 3.8, 1.35, .30, .55)
	patch(E + 18, 0., [Vector2(0., -.8), Vector2(0., .8), Vector2(1.3, .05)])
