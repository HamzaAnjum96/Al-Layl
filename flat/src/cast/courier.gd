extends "res://src/cast/figure.gd"
## The courier: a long teal coat open over black, a cream turban, and a red
## scarf that tells you which way they came.
const Ribbon := preload("res://src/cast/ribbon.gd")
const P := Parts
const E := P.EXTRA
const COLLAR := E + 14
const TAIL_A := E + 26
const TAIL_B := E + 47
const VENT := E + 68
const OPEN: Array[float] = [.80, .84, .78, .64, .62, .64, .72]

static var _cuts: Array = []
var scarf_a := Ribbon.new(21., 20., 0.)
var scarf_b := Ribbon.new(18.5, 18., 2.1)
var wind := Vector2(-150., 0.)


static func wear() -> Array:
	if not _cuts.is_empty():
		return _cuts
	var c := Costumes._new()
	var teal := P.Ink.new("#47739a", "#2c5078", "#4f7586", "#355465")
	var lining := P.Ink.new("#11183f", "#0b1030", "#12131f", "#0b0c16")
	var red := P.Ink.new("#c22f45", "#5a1440", "#e4302f", "#74151f")
	var cream := hat_ink()
	var core: P.Cut = c[P.Layer.CORE]
	Costumes._legs(core, Costumes.skin())
	P.garment(core, [P.NECK, P.SHOULDER, P.CHEST, P.WAIST, P.HIP, P.MID, P.HEM], teal)
	P.dart(core, VENT, lining)
	P.dart(core, VENT + 3, lining)
	var a := PackedInt32Array()
	var b := PackedInt32Array()
	for i in 7:
		a.append(E + i * 2)
		b.append(E + i * 2 + 1)
	P.strip(core, a, b, lining)
	var top: P.Cut = c[P.Layer.TOP]
	_tail(top, TAIL_A, red)
	P.cut(top, P.run(P.THROAT, 4), Costumes.skin())
	_tail(top, TAIL_B, red)
	P.panel(top, [COLLAR, COLLAR + 6], red)
	P.cut(top, P.run(P.HEAD, P.HEAD_SIZE), Costumes.skin())
	Costumes._hat(top, cream, cream.off())
	for side in 2:
		Costumes._arm(c, side, Costumes.skin(), lining)
		# The scarf goes over whichever shoulder is nearer.
		_tail(c[side], TAIL_A, red)
		_tail(c[side], TAIL_B, red)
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
	P.strip(into, up, low, red.off())
	var lit := P.Ink.new("#000", "#000", "#000", "#000")
	lit.moon = red.moon
	lit.moon_off = red.moon
	lit.lamp = red.lamp
	lit.lamp_off = red.lamp
	P.strip(into, up, mid, lit)


static func hat_ink() -> P.Ink:
	return P.Ink.new("#c9c2e2", "#8d88c2", "#f8cb9f", "#b98a66")

func _init() -> void:
	super()
	size = 2.46
	build.merge({
		"open": 0.42, "neck": Vector2(3.2, 3.0), "shoulder": Vector2(8.6, 4.4), "chest": Vector2(8.0, 5.2), "waist": Vector2(5.6, 4.2),
		"hip": Vector2(7.0, 5.4), "mid": Vector2(8.6, 7.6), "hem": Vector2(11., 9.6), "skirt": 43., "tail": 2.2, "sweep": 27., "slant": .10,
		"arm": Vector3(2.0, 1.7, 1.4), "sleeve": Vector3(2.9, 2.7, 3.3), "cuff": 1.84, "bell": 5.2,
		"hat": [
			Vector2(1.2, 9.2), Vector2(4.9, 8.4), Vector2(6.1, 5), Vector2(6.6, 1.9), Vector2(3, 0.2), Vector2(-1.1, -1.7),
			Vector2(-5.2, -3.6), Vector2(-6.6, -2.4), Vector2(-10.6, 1.6), Vector2(-8.4, 3), Vector2(-9, 4.8), Vector2(-3.4, 8.3)
		],
		"hat_front": [
			Vector2(0.2, 9.9), Vector2(3.8, 9.4), Vector2(7.2, 6.8), Vector2(7.6, 4.4), Vector2(6, 2), Vector2(3, 1.5),
			Vector2(0, 1.3), Vector2(-3, 1.5), Vector2(-6, 1.9), Vector2(-7.7, 4.2), Vector2(-7, 7), Vector2(-3.6, 9.5)
		],
		"folds": [
			[Vector3(-0.5, 7.6, 8.4), Vector3(-2.36, 1.2, 3.6), Vector3(-2.6, 2.3, 4.9)],
			[Vector3(-0.45, 6.4, 5.6), Vector3(-2.36, -2.8, 1.9), Vector3(-3, -1.6, 2.6)]
		]
	}, true)
	dress(wear())


func _dress_extra(dt: float) -> void:
	# The coat hangs open down the front.
	for i in 7:
		var half: float = OPEN[i]
		patch(E + i * 2, 0., [Vector2(i, half), Vector2(i, -half)])
		# Teal that's only a line at the edge of them is left out.
		for k in 2:
			var p := pts[E + i * 2 + k]
			var a := pts[i * P.COLS]
			var b := pts[i * P.COLS + P.COLS - 1]
			var rim := a if p.distance_to(a) < p.distance_to(b) else b
			pts[E + i * 2 + k] = rim.lerp(p, smoothstep(.5, 1.9, p.distance_to(rim) / size))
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
	# One deep fold each side where the coat's tail swings out.
	patch(VENT, -1.95, [Vector2(4.0, -2.0), Vector2(6., -1.62), Vector2(6., -2.12)])
	patch(VENT + 3, 1.95, [Vector2(4.0, 2.0), Vector2(6., 2.12), Vector2(6., 1.62)])
