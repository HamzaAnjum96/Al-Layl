extends "res://src/cast/figure.gd"
## The guard: near black, an indigo mantle, two orange bands, a stepped hem.
const P := Parts
const E := P.EXTRA
const BELT := E
const MANTLE := E + 24
const BORDER := E + 44
const TEETH := E + 50
const STRIPE := E + 82
const CAPE := E + 90

static var _cuts: Array = []


static func wear() -> Array:
	if not _cuts.is_empty():
		return _cuts
	var c := Costumes._new()
	var robe := P.Ink.new("#111a4c", "#0c1238", "#1f1a3f", "#120f28")
	var indigo := P.Ink.new("#3340ac", "#222b80", "#4a43a0", "#2c2768")
	var cloak := hat_ink()
	var band := P.Ink.new("#d2743f", "#9a5038", "#f08a45", "#b45a32")
	var ink := Costumes.skin()
	var core: P.Cut = c[P.Layer.CORE]
	Costumes._legs(core, ink)
	P.garment(core, [P.NECK, P.SHOULDER, P.CHEST, P.WAIST, P.HIP, P.MID, P.HEM], robe)
	P.panel(core, [BORDER, P.HEM], indigo)
	for i in 6:
		P.cut(core, P.run(TEETH + i * 4, 4), indigo)
	for i in 2:
		P.cut(core, P.run(STRIPE + i * 4, 4), indigo)
	P.cut(core, P.run(MANTLE + 5, 5), cloak.off())
	P.cut(core, P.run(MANTLE, 5), cloak)
	P.dart(core, MANTLE + 10, robe)
	P.panel(core, [BELT, BELT + 6], band)
	P.panel(core, [BELT + 12, BELT + 18], band)
	var top: P.Cut = c[P.Layer.TOP]
	Costumes._head(top, ink)
	Costumes._hat(top, cloak)
	for side in 2:
		Costumes._arm(c, side, ink, ink)
		P.cut(c[side], P.run(CAPE + side * 6, 6), cloak if side else cloak.off())
	_cuts = c
	return c


static func hat_ink() -> P.Ink:
	return P.Ink.new("#242c86", "#181f62", "#3a3286", "#231d54")

func _init() -> void:
	super()
	size = 3.05
	cloth_hz = 1.7
	build.merge({
		"open": 0.72, "neck": Vector2(3.4, 3.2), "shoulder": Vector2(11.6, 5.0), "chest": Vector2(9.6, 5.8), "waist": Vector2(6.8, 4.8),
		"hip": Vector2(8.0, 6.4), "mid": Vector2(10.6, 9.4), "hem": Vector2(14.0, 13.0), "skirt": 35., "tail": 1.9, "slant": .26,
		"sweep": 5., "arm": Vector3(2.5, 2.1, 1.5), "sleeve": Vector3(3.0, 2.7, 2.6), "cuff": 1.66, "bell": 2.0, "head": Vector2(.82, .82),
		"nape": 1.4, "peak": .8, "hand": .98,
		"hat": [
			Vector2(0.15, 8.4), Vector2(2.6, 9.1), Vector2(5, 9.8), Vector2(5.3, 6.7), Vector2(5.6, 3.7), Vector2(2.85, 2.95),
			Vector2(0.1, 2.2), Vector2(-2.65, 1.45), Vector2(-5.4, 0.7), Vector2(-7.5, 3.1), Vector2(-9.6, 5.5), Vector2(-4.7, 6.95)
		],
		"hat_front": [
			Vector2(0, 8), Vector2(3.2, 8), Vector2(6.3, 8), Vector2(5.85, 5.4), Vector2(5.4, 2.8), Vector2(2.7, 2.8),
			Vector2(0, 2.8), Vector2(-2.7, 2.8), Vector2(-5.4, 2.8), Vector2(-5.85, 5.4), Vector2(-6.3, 8), Vector2(-3.2, 8)
		]
	}, true)
	dress(wear())


func _dress_extra(_dt: float) -> void:
	between(BELT, P.WAIST, P.CHEST, .30)
	between(BELT + 6, P.WAIST, P.CHEST, .02)
	between(BELT + 12, P.WAIST, P.HIP, .12)
	between(BELT + 18, P.WAIST, P.HIP, .58)
	# One end of the mantle crosses the chest over the other.
	patch(MANTLE, -.1, [Vector2(.0, -1.2), Vector2(.2, -.1), Vector2(2.95, .95), Vector2(2.75, -.15), Vector2(1.45, -1.75)])
	patch(MANTLE + 5, .1, [Vector2(.2, .1), Vector2(.0, 1.2), Vector2(1.5, 1.75), Vector2(2.4, .75), Vector2(1.5, .1)])
	patch(MANTLE + 10, .1, [Vector2(.8, -.62), Vector2(1.55, .18), Vector2(1.62, -.02)])
	between(BORDER, P.MID, P.HEM, .74)
	# Steps along the border, four a side.
	# The mantle comes down over both shoulders.
	for side in 2:
		var s := 1. if side == 0 else -1.
		var m := P.ARM + side * P.ARM_SIZE + P.SLEEVE + 3
		var out := 0 if (pts[m] - pts[m + 1]).x * s * chest_l.x > 0. else 1
		var collar := _on_cloth(0, .1 * s, 0.)
		var breast := _on_cloth(1, .5 * s, 0.)
		var point := pts[m - 2 + out] + (pts[m + out] - pts[m + 1 - out]).normalized() * 1.5 * size
		lay(CAPE + side * 6, PackedVector2Array([
			Vector2(collar.x, collar.y), pts[m - 2 + out], point.lerp(pts[m + 2 + out], .06),
			pts[m].lerp(pts[m + 1], .5).lerp(pts[m + 2].lerp(pts[m + 3], .5), .26), pts[m + 1 - out].lerp(pts[m + 3 - out], .1),
			Vector2(breast.x, breast.y)
		]))
	var n := 0
	for side in 2:
		var s := -1. if side == 0 else 1.
		for a in [.95, 1.62, 2.30]:
			var at: float = a * s
			var w := .17
			patch(TEETH + n * 4, at, [Vector2(5.34, at - w), Vector2(5.34, at + w), Vector2(5.78, at + w * 1.05), Vector2(5.78, at - w * 1.05)])
			n += 1
		# A straight band down the front opening.
		patch(STRIPE + side * 4, .3 * s, [Vector2(3.7, minf(.12 * s, .30 * s)), Vector2(3.7, maxf(.12 * s, .30 * s)), Vector2(6., maxf(.20 * s, .50 * s)), Vector2(6., minf(.20 * s, .50 * s))])
