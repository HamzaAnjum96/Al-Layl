extends RefCounted
## What everyone wears, cut from flat paper. Each costume is a build (widths)
## and four layers of shapes over the shared control points.
const P := preload("res://src/cast/parts.gd")


static func _new() -> Array:
	return [P.Cut.new(), P.Cut.new(), P.Cut.new(), P.Cut.new()]


static func skin() -> P.Ink:
	return P.Ink.new("#0d1236", "#0a0e2b", "#150f1e", "#0c0b1a")


## The far leg, then the near one. Trousers take a shaded edge, which is all
## that parts one leg from the other.
static func _legs(core: P.Cut, ink: P.Ink, shoe: P.Ink = null) -> void:
	for i in 2:
		var at := P.LEG + i * P.LEG_SIZE
		var a := PackedInt32Array([at, at + 2, at + 4])
		var b := PackedInt32Array([at + 1, at + 3, at + 5])
		P.cut(core, P.run(at + 6, 5), shoe if shoe else ink, Vector2(-.2, .98))
		if shoe:
			P.strip(core, a, b, ink.off())
			if i == 1:
				P.strip(core, a, b, ink, Vector2(-.3, .95), false, 2.6)
		else:
			P.strip(core, a, b, ink, Vector2(-.3, .95))


static func _arm(cuts: Array, side: int, skin_: P.Ink, sleeve: P.Ink, bare := true) -> void:
	var into: P.Cut = cuts[side]
	var at := P.ARM + side * P.ARM_SIZE
	if bare:
		P.strip(into, PackedInt32Array([at, at + 2, at + 4]), PackedInt32Array([at + 1, at + 3, at + 5]), skin_, Vector2(-.5, .86))
	P.cut(into, P.run(at + P.HAND, 9), skin_, Vector2(-.5, .86), PackedInt32Array([0, 1, 8, 1, 7, 8, 1, 2, 7, 2, 3, 7, 3, 6, 7, 3, 4, 6, 4, 5, 6]))
	if sleeve:
		var s := at + P.SLEEVE
		P.strip(into, PackedInt32Array([s, s + 2, s + 4]), PackedInt32Array([s + 1, s + 3, s + 5]), sleeve.off())
		P.strip(into, PackedInt32Array([s, s + 2, s + 4]), PackedInt32Array([s + 1, s + 3, s + 5]), sleeve, Vector2(-.5, .86), false, 2.4)


static func _head(top: P.Cut, ink: P.Ink) -> void:
	P.cut(top, P.run(P.THROAT, 4), ink)
	P.cut(top, P.run(P.HEAD, P.HEAD_SIZE), ink)


## A plain figure for testing movement.
static func plain() -> Dictionary:
	var c := _new()
	var cloth := P.Ink.new("#5b7fae", "#22356e", "#e8a05a", "#8a4a3c")
	var core: P.Cut = c[P.Layer.CORE]
	_legs(core, skin())
	P.panel(core, [P.NECK, P.SHOULDER, P.CHEST, P.WAIST, P.HIP, P.MID, P.HEM], cloth)
	_head(c[P.Layer.TOP], skin())
	_arm(c, 0, skin(), cloth)
	_arm(c, 1, skin(), cloth)
	return {"build": {"skirt": 24.}, "cuts": c}
