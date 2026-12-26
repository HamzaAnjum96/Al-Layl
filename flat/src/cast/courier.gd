extends "res://src/cast/figure.gd"
## The courier: a long teal coat open over black, a cream turban, and a red
## scarf that tells you which way they came.
const Ribbon := preload("res://src/cast/ribbon.gd")
const P := Parts
const E := P.EXTRA
const COLLAR := E + 14
const TAIL_A := E + 26
const TAIL_B := E + 47
const FOLDS := E + 68
const VENT := E + 74
const OPEN: Array[float] = [.42, .50, .54, .50, .55, .74, .92]

static var _cuts: Array = []
var scarf_a := Ribbon.new(21., 20., 0.)
var scarf_b := Ribbon.new(18.5, 18., 2.1)
var wind := Vector2(-150., 0.)


static func wear() -> Array:
	if not _cuts.is_empty():
		return _cuts
	var c := Costumes._new()
	var teal := P.Ink.new("#3d6b93", "#21406b", "#5a8a97", "#2b4657")
	var lining := P.Ink.new("#121a4c", "#0d1238", "#1a1424", "#120f1e")
	var red := P.Ink.new("#a5304f", "#4e1846", "#e23a41", "#7d1f30")
	var cream := P.Ink.new("#b3b0dc", "#7f7fc0", "#f9d8ae", "#c89a72")
	var crease := P.Ink.new("#55559c", "#4a4a90", "#7c5545", "#7c5545")
	var core: P.Cut = c[P.Layer.CORE]
	Costumes._legs(core, Costumes.skin())
	P.panel(core, [P.NECK, P.SHOULDER, P.CHEST, P.WAIST, P.HIP, P.MID, P.HEM], teal)
	P.dart(core, VENT, lining)
	P.dart(core, VENT + 3, lining)
	var a := PackedInt32Array()
	var b := PackedInt32Array()
	for i in 7:
		a.append(E + i * 2)
		b.append(E + i * 2 + 1)
	P.strip(core, a, b, lining, Vector2(.2, .98), false)
	var top: P.Cut = c[P.Layer.TOP]
	_tail(top, TAIL_A, red)
	P.cut(top, P.run(P.THROAT, 4), Costumes.skin())
	_tail(top, TAIL_B, red)
	P.panel(top, [COLLAR, COLLAR + 6], red)
	P.cut(top, P.run(P.HEAD, P.HEAD_SIZE), Costumes.skin())
	P.panel(top, [P.HAT + 12, P.HAT + 6, P.HAT], cream)
	P.dart(top, FOLDS, crease)
	P.dart(top, FOLDS + 3, crease)
	for side in 2:
		Costumes._arm(c, side, Costumes.skin(), lining, true)
	_cuts = c
	return c


static func _tail(into: P.Cut, at: int, red: P.Ink) -> void:
	var up := PackedInt32Array()
	var mid := PackedInt32Array()
	var low := PackedInt32Array()
	for i in Ribbon.NODES:
		up.append(at + i * 3)
		mid.append(at + i * 3 + 1)
		low.append(at + i * 3 + 2)
	P.strip(into, up, low, red.off(), Vector2(0., 1.), true)
	var lit := P.Ink.new("#000", "#000", "#000", "#000")
	lit.moon = red.moon
	lit.moon_off = red.moon
	lit.lamp = red.lamp
	lit.lamp_off = red.lamp
	P.strip(into, up, mid, lit, Vector2(0., 1.), false)


func _init() -> void:
	super()
	size = 2.46
	build.merge({
		"neck": Vector2(3.0, 3.0), "shoulder": Vector2(8.8, 4.4), "chest": Vector2(8.2, 5.4), "waist": Vector2(5.8, 4.4),
		"hip": Vector2(7.2, 5.6), "mid": Vector2(8.6, 7.6), "hem": Vector2(11., 9.), "skirt": 43., "tail": 3.0,
		"sleeve": Vector3(3.1, 2.7, 3.2), "cuff": 1.86, "bell": 3.6,
		"hat": [[.1, 2.7, 5.7, 6.7, .32], [-1.6, 6.8, 7.2, 9.0, .36], [-.9, 11.0, 4.9, 5.6, .20]]
	}, true)
	dress(wear())


func _dress_extra(dt: float) -> void:
	# The coat hangs open down the front.
	for i in 7:
		var half: float = OPEN[i]
		patch(E + i * 2, 0., [Vector2(i, half), Vector2(i, -half)])
	_ring(COLLAR, on_stage(neck + chest_u * 2.6 + chest_f * .5), chest_l, chest_f, 3.7, 3.9)
	_ring(COLLAR + 6, on_stage(neck - chest_u * 3.4 + chest_f * 1.2), chest_l, chest_f, 7.4, 5.8)
	# Both ends of the scarf leave from behind the near shoulder.
	var back := on_stage(neck - chest_f * 3.4 - chest_u * .8)
	var over := on_stage(neck - chest_f * 1.6 - chest_u * 2.6)
	var air := wind + Vector2(breeze * 60., 0.)
	scarf_a.step(back, air, dt)
	scarf_b.step(over, air * .92 + Vector2(0., 12.), dt)
	var lead := Vector2(-cos(gait.yaw), .1)
	scarf_a.lay(pts, TAIL_A, lead)
	scarf_b.lay(pts, TAIL_B, lead)
	hat_folds(FOLDS)
	# One deep fold each side where the coat's tail swings out.
	patch(VENT, -2.05, [Vector2(4.1, -2.2), Vector2(6., -1.70), Vector2(6., -2.18)])
	patch(VENT + 3, 2.05, [Vector2(4.1, 2.2), Vector2(6., 2.18), Vector2(6., 1.70)])
