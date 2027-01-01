extends "res://src/cast/figure.gd"
## The coffee house's server: a long cream robe with a plum sash.
const P := Parts
const E := P.EXTRA

static var _cuts: Array = []


static func wear() -> Array:
	if not _cuts.is_empty():
		return _cuts
	var c := Costumes._new()
	var cream := hat_ink()
	var plum := P.Ink.new("#4a2560", "#33194c", "#611f3f", "#43152f")
	var ink := Costumes.skin()
	var core: P.Cut = c[P.Layer.CORE]
	Costumes._legs(core, ink)
	P.garment(core, [P.NECK, P.SHOULDER, P.CHEST, P.WAIST, P.HIP, P.MID, P.HEM], cream)
	for i in 4:
		P.dart(core, E + 12 + i * 3, cream.off())
	Costumes._cast(core, cream)
	P.panel(core, [E, E + 6], plum)
	P.dart(core, E + 24, ink)
	var top: P.Cut = c[P.Layer.TOP]
	Costumes._head(top, ink)
	Costumes._hat(top, cream)
	for side in 2:
		Costumes._arm(c, side, ink, cream)
	_cuts = c
	return c


static func hat_ink() -> P.Ink:
	return P.Ink.new("#c3bbe0", "#7f78b8", "#fbd0a2", "#a87257")

func _init() -> void:
	super()
	size = 3.0
	build.merge({
		"open": 0.50, "neck": Vector2(3.6, 3.4), "shoulder": Vector2(10.2, 5.4), "chest": Vector2(9.4, 6.6), "waist": Vector2(7.4, 5.8),
		"hip": Vector2(8.2, 6.8), "mid": Vector2(9.8, 8.6), "hem": Vector2(12.2, 11.0), "skirt": 44., "tail": 1.15,
		"arm": Vector3(2.3, 1.9, 1.5), "sleeve": Vector3(4.2, 4.6, 4.9), "cuff": 1.52, "sash": P.WAIST, "bell": 7.5, "head": Vector2(.94, .94),
		"hat": [
			Vector2(0.6, 9.3), Vector2(3.2, 8), Vector2(5.9, 6.6), Vector2(5.7, 4.6), Vector2(4.9, 2.3), Vector2(2.4, 2.55),
			Vector2(0, 2.8), Vector2(-2.6, 3.05), Vector2(-5.2, 3.3), Vector2(-4.9, 5.2), Vector2(-4.6, 7.2), Vector2(-2, 8.25)
		],
		"hat_front": [
			Vector2(0, 9), Vector2(2.8, 8), Vector2(5.4, 6.6), Vector2(5.4, 4.4), Vector2(4.8, 2.5), Vector2(2.4, 2.5),
			Vector2(0, 2.5), Vector2(-2.4, 2.5), Vector2(-4.8, 2.5), Vector2(-5.4, 4.5), Vector2(-5.4, 6.6), Vector2(-2.8, 8)
		]
	}, true)
	dress(wear())


func _dress_extra(_dt: float) -> void:
	between(E, P.WAIST, P.CHEST, .16)
	between(E + 6, P.WAIST, P.HIP, .74)
	for side in 2:
		var s := -1. if side == 0 else 1.
		fold(E + 12 + side * 6, s, 4.25, 1.70, .20)
		fold(E + 15 + side * 6, s, 4.9, .95, .13)
	patch(E + 24, 0., [Vector2(0., -.85), Vector2(0., .85), Vector2(1.75, .05)])
