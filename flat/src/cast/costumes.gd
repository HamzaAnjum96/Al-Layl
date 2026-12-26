extends RefCounted
## What everyone wears, cut from flat paper. Each costume is a build (widths)
## and four layers of shapes over the shared control points. Every garment is
## one flat paint with one straight-cut shaded side, and a few dark slivers.
const P := preload("res://src/cast/parts.gd")


static func _new() -> Array:
	return [P.Cut.new(), P.Cut.new(), P.Cut.new(), P.Cut.new()]


static func skin() -> P.Ink:
	return P.Ink.new("#0e1238", "#0a0e2c", "#15111f", "#0f0c19")


## The far leg, then the near one. Trousers take a shaded edge, which is all
## that parts one leg from the other.
static func _legs(core: P.Cut, ink: P.Ink, shoe: P.Ink = null) -> void:
	for i in 2:
		var at := P.LEG + i * P.LEG_SIZE
		var a := PackedInt32Array([at, at + 2, at + 4])
		var b := PackedInt32Array([at + 1, at + 3, at + 5])
		P.cut(core, P.run(at + 6, 5), shoe if shoe else ink)
		P.strip(core, a, b, ink.off() if shoe and i == 0 else ink)


## An arm, its hand, and a sleeve that shares the body's paint, so the two
## read as one shape until the light finds an edge.
static func _arm(cuts: Array, side: int, skin_: P.Ink, sleeve: P.Ink) -> void:
	var into: P.Cut = cuts[side]
	var at := P.ARM + side * P.ARM_SIZE
	P.strip(into, PackedInt32Array([at, at + 2, at + 4]), PackedInt32Array([at + 1, at + 3, at + 5]), skin_)
	P.cut(into, P.run(at + P.HAND, 9), skin_, PackedInt32Array([0, 1, 8, 1, 7, 8, 1, 2, 7, 2, 3, 7, 3, 6, 7, 3, 4, 6, 4, 5, 6]))
	if not sleeve:
		return
	var c := at + P.SLEEVE
	var s := c + 3
	var f := at + P.FOLD_IN
	P.cut(
		into, PackedInt32Array([c, c + 1, s, s + 2, s + 4, s + 5, s + 3, s + 1, c + 2]), sleeve,
		PackedInt32Array([0, 1, 2, 0, 2, 7, 0, 7, 8, 2, 3, 7, 3, 6, 7, 3, 4, 6, 4, 5, 6])
	)
	var dark := sleeve.off()
	for k in [[s, s + 2, s + 4, f + 1, f], [s + 1, f + 2, f + 3, s + 5, s + 3]]:
		P.cut(
			into, PackedInt32Array(k), dark, PackedInt32Array([0, 1, 4, 1, 2, 3, 1, 3, 4]), PackedInt32Array(),
			PackedInt32Array([k[1], k[4], k[1], k[4], k[2], k[3], k[2], k[3], k[1], k[4]])
		)


## The shadow each arm throws over the body.
static func _cast(core: P.Cut, ink: P.Ink) -> void:
	for side in 2:
		var at := P.CAST + side * 4
		P.cut(core, P.run(at, 4), ink.off(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array([at + 1, at + 3, at + 1, at + 3, at + 1, at + 3, at + 1, at + 3]))


static func _head(top: P.Cut, ink: P.Ink) -> void:
	P.cut(top, P.run(P.THROAT, 4), ink)
	P.cut(top, P.run(P.HEAD, P.HEAD_SIZE), ink)


## A hat is joined across from its left corners to its right ones.
static func _hat(top: P.Cut, ink: P.Ink, fold: P.Ink = null) -> void:
	var tris := PackedInt32Array([0, 1, 11, 5, 6, 7])
	for i in range(1, 5):
		tris.append_array([i, i + 1, 11 - i, i, 11 - i, 12 - i])
	P.cut(top, P.run(P.HAT, P.HAT_SIZE), ink, tris)
	if fold:
		for i in 4:
			P.dart(top, P.CREASE + i * 3, fold)


## A plain figure for testing movement.
static func plain() -> Dictionary:
	var c := _new()
	var cloth := P.Ink.new("#6f8fd8", "#33479a", "#f0a860", "#a5563f")
	var core: P.Cut = c[P.Layer.CORE]
	_legs(core, skin())
	P.garment(core, [P.NECK, P.SHOULDER, P.CHEST, P.WAIST, P.HIP, P.MID, P.HEM], cloth)
	_cast(core, cloth)
	_head(c[P.Layer.TOP], skin())
	_arm(c, 0, skin(), cloth)
	_arm(c, 1, skin(), cloth)
	return {"build": {"skirt": 24.}, "cuts": c}
