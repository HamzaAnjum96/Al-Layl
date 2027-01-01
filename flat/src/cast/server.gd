extends "res://src/cast/figure.gd"
## The coffee house's server: a long cream robe with a plum sash.
const P := Parts
const E := P.EXTRA
const MOUTH := E + 27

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
		# Looking into the sleeve, under the hand.
		P.cut(c[side], P.run(MOUTH + side * 4, 4), P.Ink.new("#1b1c4c", "#1b1c4c", "#2a1522", "#2a1522"))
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
		"hip": Vector2(8.2, 6.8), "mid": Vector2(9.8, 8.6), "hem": Vector2(12.2, 11.0), "skirt": 42.6, "tail": 1.15,
		"arm": Vector3(2.3, 1.9, 1.5), "sleeve": Vector3(3.9, 3.8, 3.7), "cuff": 1.62, "sash": P.WAIST, "bell": 5.6, "nape": 2.2, "head": Vector2(.94, .94),
		"hat": [
			Vector2(-1.5, 8.5), Vector2(1.5, 7.9), Vector2(4.2, 7.3), Vector2(6.3, 6.8), Vector2(5.9, 4.8), Vector2(5.5, 2.9),
			Vector2(-.6, 2.95), Vector2(-7.1, 3.0), Vector2(-7.9, 4.3), Vector2(-8.5, 5.5), Vector2(-6.4, 7.3), Vector2(-4.1, 9.1)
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
	for i in 2:
		var m := P.ARM + i * P.ARM_SIZE + P.SLEEVE + 3
		var along := (on_stage(wrist[i]) - on_stage(elbow[i])).normalized() * size
		var a := pts[m + 4]
		var b := pts[m + 5]
		lay(MOUTH + i * 4, PackedVector2Array([a, a.lerp(b, .22) + along * 2.3, a.lerp(b, .72) + along * 2.6, b]))
