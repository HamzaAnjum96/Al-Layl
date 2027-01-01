extends "res://src/cast/figure.gd"
## The courier: a long teal coat open over black, a cream turban, and a red
## scarf that tells you which way they came.
const Ribbon := preload("res://src/cast/ribbon.gd")
const P := Parts
const E := P.EXTRA
const COLLAR := E + 14
const TAIL_A := E + 26
const TAIL_B := TAIL_A + 28
const VENT := TAIL_B + 28
const OPEN: Array[float] = [.80, .84, .78, .64, .62, .64, .72]

static var _cuts: Array = []
# Both tails are narrow at the knot, broad on the way and cut to a point. The
# lower one starts in the upper one's shadow.
var scarf_a := Ribbon.new(20.5, [8.5, 13., 16.5, 17., 14., 8.5, .7], [
	Vector2(.62, 1.), Vector2(.66, 1.), Vector2(.80, 1.), Vector2(1., 1.), Vector2(1., 1.), Vector2(1., 1.), Vector2(1., 1.)
], 190., 0.)
var scarf_b := Ribbon.new(19., [8., 12., 14.5, 13., 15., 10.5, .7], [
	Vector2(0., .8), Vector2(0., .86), Vector2(0., .74), Vector2(0., .24), Vector2(0., 0.), Vector2(.9, 1.), Vector2(1., 1.)
], 520., 2.1)
var wind := Vector2(-150., 0.)


static func wear() -> Array:
	if not _cuts.is_empty():
		return _cuts
	var c := Costumes._new()
	var teal := P.Ink.new("#47739a", "#2c5078", "#4f7586", "#355465")
	var lining := P.Ink.new("#11183f", "#0b1030", "#12131f", "#0b0c16")
	var red := P.Ink.new("#b92c42", "#561340", "#d42e2c", "#741823")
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
	var rows: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for i in Ribbon.NODES:
		for k in Ribbon.EACH:
			rows[k].append(at + i * Ribbon.EACH + k)
	var lit := P.Ink.new("#000", "#000", "#000", "#000")
	lit.moon = red.moon
	lit.moon_off = red.moon
	lit.lamp = red.lamp
	lit.lamp_off = red.lamp
	P.strip(into, rows[1], rows[0], lit)
	P.strip(into, rows[3], rows[2], red.off(), true, true)


static func hat_ink() -> P.Ink:
	return P.Ink.new("#c9c2e2", "#8d88c2", "#f8cb9f", "#b98a66")

func _init() -> void:
	super()
	size = 2.46
	build.merge({
		"open": 0.42, "neck": Vector2(3.2, 3.0), "shoulder": Vector2(8.6, 4.4), "chest": Vector2(8.0, 5.2), "waist": Vector2(5.6, 4.2),
		"hip": Vector2(7.0, 5.4), "mid": Vector2(8.2, 7.2), "hem": Vector2(10.4, 9.2), "skirt": 43., "tail": 2.2, "sweep": 34., "slant": .10,
		"arm": Vector3(2.0, 1.7, 1.35), "sleeve": Vector3(2.7, 2.1, 1.8), "cuff": 1.84, "bell": 5.6, "yoke": 3.6, "crane": 3.7, "nape": 2.8,
		"hat": [
			Vector2(.9, 7.5), Vector2(4.3, 7.1), Vector2(5.3, 4.7), Vector2(6.3, 2.2), Vector2(2.8, .35), Vector2(-.7, -1.55),
			Vector2(-4.2, -3.4), Vector2(-5.7, -1.6), Vector2(-8.3, 1.0), Vector2(-6.0, 2.3), Vector2(-7.0, 4.0), Vector2(-3.3, 5.8)
		],
		"hat_front": [
			Vector2(0.2, 8.3), Vector2(3.6, 7.9), Vector2(6.3, 6.0), Vector2(6.6, 3.9), Vector2(5.2, 1.9), Vector2(2.6, 1.5),
			Vector2(0, 1.3), Vector2(-2.6, 1.5), Vector2(-5.2, 1.9), Vector2(-6.7, 3.9), Vector2(-6.2, 6.2), Vector2(-3.2, 8.0)
		],
		"folds": [
			[Vector3(-.15, 6.2, 7.2), Vector3(-2.78, -2.2, 2.4), Vector3(-3.0, -1.1, 3.2)],
			[Vector3(-.95, 5.2, 5.2), Vector3(-2.45, .7, 3.0), Vector3(-2.72, 1.9, 4.1)]
		]
	}, true)
	dress(wear())


func _dress_extra(dt: float) -> void:
	# A fist on the hip goes in under the coat.
	for i in 2:
		under[i] = tuck[i] > .5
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
	_ring(COLLAR, on_stage(neck + chest_u * 1.9 + chest_f * .5), chest_l, chest_f, 3.3, 3.6)
	_ring(COLLAR + 6, on_stage(neck - chest_u * 2.2 + chest_f * 1.1), chest_l, chest_f, 5.2, 5.0)
	# Both ends of the scarf leave from behind the near shoulder.
	var back := on_stage(neck - chest_f * 2.2 + chest_u * .3)
	var over := on_stage(neck - chest_f * 1.4 - chest_u * 1.7)
	var air := wind + Vector2(breeze * 60., 0.)
	scarf_a.step(back, air, dt)
	scarf_b.step(over, air * .92 + Vector2(0., 12.), dt)
	var lead := Vector2(-cos(gait.yaw), .1)
	scarf_a.lay(pts, TAIL_A, lead)
	scarf_b.lay(pts, TAIL_B, lead)
	# One deep fold each side where the coat's tail swings out.
	patch(VENT, -1.55, [Vector2(3.7, -1.72), Vector2(6., -1.20), Vector2(6., -1.62)])
	patch(VENT + 3, 1.55, [Vector2(3.7, 1.72), Vector2(6., 1.62), Vector2(6., 1.20)])
