extends Node2D
## One person. A skeleton in body units, dressed by moving paper corners.
const Parts := preload("res://src/cast/parts.gd")
const Gait := preload("res://src/cast/gait.gd")
const Pose := preload("res://src/cast/pose.gd")
const Spring := preload("res://src/cast/spring.gd")
const Hands := preload("res://src/cast/hands.gd")
const Costumes := preload("res://src/cast/costumes.gd")
const Paper := preload("res://src/paint/paper.gd")
const Sheet := preload("res://src/paint/sheet.gd")
const SHADER := preload("res://src/cast/figure.gdshader")
const RINGS: Array[String] = ["neck", "shoulder", "chest", "waist", "hip", "mid", "hem"]
const EVERYWHERE := Rect2(-2000., -2000., 6000., 5000.)

const UPPER := 15.6
const FORE := 14.2
const TILT := .15           # how much depth lowers a point on the screen

# A head thirteen units tall in profile, clockwise from the crown, and from
# the front. The chin leads and the skull trails, like a seed.
const PROFILE: Array[Vector2] = [
	Vector2(-0.50, 6.10), Vector2(0.95, 5.93), Vector2(2.16, 5.48), Vector2(3.14, 4.75), Vector2(3.88, 3.74), Vector2(4.38, 2.46), Vector2(4.65, 0.90),
	Vector2(4.63, -0.73), Vector2(4.49, -2.33), Vector2(4.23, -3.91), Vector2(3.85, -5.47), Vector2(3.35, -7.00), Vector2(2.45, -7.00), Vector2(0.50, -5.85),
	Vector2(-1.50, -4.50), Vector2(-3.10, -2.70), Vector2(-3.82, -1.75), Vector2(-4.34, -0.70), Vector2(-4.65, 0.45), Vector2(-4.75, 1.70), Vector2(-4.67, 2.73),
	Vector2(-4.47, 3.62), Vector2(-4.13, 4.38), Vector2(-3.66, 5.00), Vector2(-3.07, 5.48), Vector2(-2.34, 5.82), Vector2(-1.49, 6.03)
]
const FRONT: Array[Vector2] = [
	Vector2(0.00, 6.10), Vector2(1.14, 5.85), Vector2(2.20, 5.13), Vector2(3.11, 3.99), Vector2(3.79, 2.53), Vector2(4.18, 0.87), Vector2(4.14, -0.98),
	Vector2(3.59, -2.87), Vector2(2.79, -4.52), Vector2(1.86, -5.80), Vector2(0.93, -6.62), Vector2(0.00, -6.90), Vector2(-0.64, -6.77), Vector2(-1.28, -6.37),
	Vector2(-1.92, -5.74), Vector2(-2.56, -4.88), Vector2(-3.16, -3.83), Vector2(-3.68, -2.64), Vector2(-4.07, -1.35), Vector2(-4.25, 0.00), Vector2(-4.13, 1.19),
	Vector2(-3.85, 2.33), Vector2(-3.44, 3.39), Vector2(-2.90, 4.31), Vector2(-2.26, 5.07), Vector2(-1.55, 5.64), Vector2(-0.79, 5.98)
]
# Where the neck meets the head: nape and throat.
const NAPE := Vector2(-2.7, -2.6)
const GULLET := Vector2(1.1, -4.4)

# A foot from the front, clockwise from the instep's left.
const BLUNT: Array[Vector2] = [Vector2(-1.7, 1.2), Vector2(1.7, 1.2), Vector2(2.9, -4.0), Vector2(0., -5.0), Vector2(-2.9, -4.0)]

# Build: half widths and half depths of the body's rings, in body units.
var build := {
	"neck": Vector2(3.0, 3.0), "shoulder": Vector2(9.6, 4.6), "chest": Vector2(9.0, 6.0), "waist": Vector2(6.8, 5.0),
	"hip": Vector2(7.8, 6.2), "mid": Vector2(9.2, 8.0), "hem": Vector2(11.5, 9.5), "skirt": 40., "tail": 1.,
	"thigh": 4.0, "knee": 2.8, "ankle": 1.8, "arm": Vector3(2.4, 2.0, 1.5), "sleeve": Vector3(3.8, 3.4, 3.0), "cuff": 1.72,
	"head": Vector2(1., 1.), "sweep": 0., "slant": 0., "open": .5, "square": 1.,
	"crane": 3.2,           # how far the head is carried in front of the shoulders
	"yoke": 4.0,            # how far the shoulders slope down from the neck
	"peak": 0.,             # 1 cuts the shoulder to a sharp corner
	"inset": .6,            # how far inside the shoulder's corner the arm is hung
	"drape": 0.,            # how far a coat's front hangs clear of the waist
	"nape": 1.6,            # how much neck shows
	"hand": 1.1,
	"bell": 0.,             # how far a wide cuff hangs below the arm
	# The hat in profile and from the front: twelve corners each, clockwise from
	# the top. Its folds lie round it: angle from the front, height from the
	# side and height from the front.
	"hat": [], "hat_front": [], "folds": []
}
var size := 2.55            # stage units per body unit
var floor_at := 360.        # stage height of the ground at gait height zero

var gait := Gait.new()
var pose := Pose.new()      # what the solver reads
var act := Pose.new()       # what the performance asks for, on top of the walk
var hold := Vector2.ZERO    # how far each hand leaves the arm's swing for `act`
var pin: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]   # hands held to places on the stage
var pinned := Vector2.ZERO
var tuck := PackedFloat32Array([0., 0.])   # 1 when a hand is out of sight in a pocket
var under: Array[bool] = [false, false]   # a hand slipped under a coat takes its arm behind it
var clock := 0.
var phase_offset := 0.      # keeps two people from breathing together
var energy := 1.            # size of idle motion
var seat := 0.              # 1 sits
var breeze := 0.
var cloth_hz := 1.9
var cloth_ease := .36

# Solved joints, in body units.
var hips := Vector3.ZERO
var waist := Vector3.ZERO
var shoulders := Vector3.ZERO
var neck := Vector3.ZERO
var skull := Vector3.ZERO
var head_turn := 0.
var elbow: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var wrist: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var knee: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var palm_at: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]   # stage places a held thing hangs from
var palm_turn := PackedFloat32Array([0., 0.])
var chest_f := Vector3.RIGHT
var chest_l := Vector3.BACK
var chest_u := Vector3.UP
var hip_f := Vector3.RIGHT
var hip_l := Vector3.BACK

var held: Array[Node2D] = [null, null]     # drawn under the fist that has it
var lit_from := -.72        # across the screen, where the light comes from
var gust := 0.              # how hard the wind has the cloth, for sweeping hems
var bare_head := false      # the hat has gone
var _lit := Vector2(0., 1.) # how much of a lamp and of the moon reaches them

var pts := PackedVector2Array()
var material_: ShaderMaterial
var layers: Array[MeshInstance2D] = []
var cuts: Array = []

var _hip := Spring.new(1.7, .9)
var _pelvis := Spring.new(2.2, .9)
var _chest := Spring.new(2.3, .74, .2)
var _head := Spring.new(2.9, .72, .3)
var _hand: Array = [Spring.new(3.1, .8, .35), Spring.new(3.1, .8, .35)]
var _elbows := Spring.new(2.4, .9)
var _palms := Spring.new(3.2, .6)
var _pole: Array = [Spring.new(2.6, 1.), Spring.new(2.6, 1.)]
var _bend := Spring.new(1.6, .85)
var _hold := Spring.new(2.6, 1.)
var _pinned := Spring.new(3.4, 1.)
var _pin: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _cloth := PackedVector2Array()
var _fingers: Array[PackedVector2Array] = []
var _hem_x := PackedFloat32Array()
var _hem_v := PackedFloat32Array()
var _mid_x := PackedFloat32Array()
var _mid_v := PackedFloat32Array()
var _fresh := true
var _order := -1
var _last_v := 0.
var _shade_from := 0.
var _open := 0.
var _drop := 0.
var _tread := 0.            # 1 on the stairs, which lift the body themselves


func _init() -> void:
	pts.resize(Parts.COUNT)
	for a in [_hem_x, _hem_v, _mid_x, _mid_v]:
		a.resize(Parts.COLS)
	_fingers = [Hands.shape(Hands.RELAX).duplicate(), Hands.shape(Hands.RELAX).duplicate()]
	material_ = ShaderMaterial.new()
	material_.shader = SHADER


## Takes the four layers a costume was cut into.
func dress(from: Array) -> void:
	cuts = from
	for cut in from:
		var sheet := MeshInstance2D.new()
		sheet.mesh = Parts.mesh(cut)
		sheet.material = material_
		RenderingServer.canvas_item_set_custom_rect(sheet.get_canvas_item(), true, EVERYWHERE)
		layers.append(sheet)
	for i in [Parts.Layer.ARM_LEFT, Parts.Layer.CORE, Parts.Layer.TOP, Parts.Layer.ARM_RIGHT]:
		add_child(layers[i])


## How the light falls on them: the lamps as a direction (across, towards the
## viewer) and a strength, and how much moon reaches them.
func light(lamp: Vector2, warmth: float, moon: float) -> void:
	_lit = Vector2(warmth, moon)
	material_.set_shader_parameter("warmth", warmth)
	material_.set_shader_parameter("moon", moon)
	lit_from = lerpf(-.72 * moon, lamp.x, warmth)


func stand(x: float, facing: float) -> void:
	gait.settle(x / size, facing)
	clock = 0.
	_last_v = 0.
	_drop = 0.
	_tread = 0.
	_fresh = true


func place() -> float:
	return gait.x * size


func on_stage(p: Vector3) -> Vector2:
	return Vector2(p.x * size, floor_at - p.y * size + p.z * size * TILT)


func to_body(at: Vector2, z := 0.) -> Vector3:
	return Vector3(at.x / size, (floor_at - at.y) / size + z * TILT, z)


func advance(dt: float) -> void:
	clock += dt
	gait.advance(dt)
	_carry(dt)
	_solve(dt)
	_draw_points(dt)
	_terminator(dt)
	_dress_extra(dt)
	material_.set_shader_parameter("pts", pts)
	_fresh = false


# --- What the body does by itself ---------------------------------------


## Walks, breathes and balances, then lays the performance on top.
func _carry(dt: float) -> void:
	var g := gait
	var t := clock + phase_offset
	var speed := absf(g.v)
	var brisk := clampf(speed / Gait.BRISK, 0., 1.4)
	var going := clampf(speed / 30., 0., 1.)
	var still := (1. - going) * energy
	# Breath lifts the ribs. Weight drifts from one foot to the other.
	var breath := sin(t * 1.62 + .35 * sin(t * .31))
	var drift := sin(t * .47) + .42 * sin(t * .83 + 1.7)
	var hip := Vector3(.35 * sin(t * .39), -.35 - .35 * absf(drift) * still, 1.25 * drift * still)
	var pelvis := Vector3(.03 * drift * still, 0., -.045 * drift * still)
	var chest := Vector3(.03 * sin(t * .43 + .8) * still, .012 - .012 * breath, .022 * drift * still)
	var head := Vector3(0., .012 * sin(t * 1.62 - .6), -.012 * drift * still)
	var swing := [Vector3(.8, -28.8 + .2 * breath, 1.2), Vector3(.8, -28.8 + .2 * breath, -1.2)]
	var bend := Vector2(.34, .34)
	if g.walking or going > 0.:
		var p := g.phase * TAU
		var r := g.run
		var w := going
		# Down as the front foot takes the weight, up as the body passes over.
		var bob := lerpf(-.85, -2.7, r) * cos(2. * (p - lerpf(.30, 1.12, r) * 1.)) * minf(1., brisk + .25)
		_tread = move_toward(_tread, float(g.climbing), dt * 4.)
		bob *= 1. - _tread
		hip.y += (lerpf(-1.15, -3.6, r) + bob) * w
		hip.x += (lerpf(.4, 1.4, r) + .55 * sin(2. * p - 1.1)) * w
		hip.z += -1.5 * cos(p - .55) * w * (1. - r * .6)
		# The hips turn with the leg, the ribs against them.
		pelvis.x += -.115 * cos(p) * w * brisk
		pelvis.z += .062 * sin(p + .25) * w
		pelvis.y += lerpf(.03, .11, r) * w
		chest.x += .125 * cos(p - .32) * w * brisk
		chest.y += (lerpf(.045, .20, r) + .022 * cos(2. * p - .9)) * w
		chest.z += -.028 * sin(p) * w
		head.x += .02 * cos(p) * w
		head.y += (lerpf(.0, -.02, r) + .024 * cos(2. * p - 2.1)) * w
		var reach := lerpf(.40, .74, r) * minf(1.1, brisk)
		for i in 2:
			# Each arm goes with the other leg. The forearm lags the shoulder.
			var s := 1. if i == 0 else -1.
			var beat := -s * cos(p - .10)
			var lag := -s * cos(p - .62)
			var a := lerpf(-.05, -.22, r) + reach * beat
			var e := lerpf(.26 + .20 * (lag + 1.) * .5 * brisk, 1.46 + .30 * lag, r)
			var fk := Vector3(
				sin(a) * UPPER + sin(a + e) * FORE, -cos(a) * UPPER - cos(a + e) * FORE, s * lerpf(1.6, .2 - 2.2 * lag, r)
			)
			swing[i] = (swing[i] as Vector3).lerp(fk, w)
			bend[i] = lerpf(.34, lerpf(.16 + .20 * lag, .1, r), w)
	# Leaning into a start and back out of a stop.
	var surge := clampf((g.v - _last_v) / maxf(dt, .001) / 170., -1., 1.) * cos(g.yaw)
	_last_v = g.v
	var push := _bend.step(Vector3(surge, 0., 0.), dt).x
	hip.x += -1.1 * push
	chest.y += .10 * push
	# The performance.
	if _fresh:
		_hip.snap(act.hip)
		_pelvis.snap(act.pelvis)
		_chest.snap(act.chest)
		_head.snap(act.head)
		_elbows.snap(Vector3(act.elbows.x, act.elbows.y, 0.))
		_palms.snap(Vector3(act.palms.x, act.palms.y, 0.))
		_hold.snap(Vector3(hold.x, hold.y, 0.))
		_pinned.snap(Vector3(pinned.x, pinned.y, 0.))
		for i in 2:
			_hand[i].snap(act.hands[i])
			_pole[i].snap(act.poles[i])
	pose.hip = hip + _hip.step(act.hip, dt)
	pose.pelvis = pelvis + _pelvis.step(act.pelvis, dt)
	pose.chest = chest + _chest.step(act.chest, dt)
	pose.head = head + _head.step(act.head, dt)
	var el := _elbows.step(Vector3(act.elbows.x, act.elbows.y, 0.), dt)
	var pa := _palms.step(Vector3(act.palms.x, act.palms.y, 0.), dt)
	var h := _hold.step(Vector3(hold.x, hold.y, 0.), dt)
	_pinned.step(Vector3(pinned.x, pinned.y, 0.), dt)
	for i in 2:
		var asked: Vector3 = _hand[i].step(act.hands[i], dt)
		var share := clampf(h.x if i == 0 else h.y, 0., 1.)
		pose.hands[i] = (swing[i] as Vector3).lerp(asked, share)
		pose.elbows[i] = lerpf(0., el.x if i == 0 else el.y, share)
		pose.palms[i] = lerpf(bend[i], pa.x if i == 0 else pa.y, share)
		pose.poles[i] = _pole[i].step(act.poles[i], dt)
		var want: PackedVector2Array = Hands.shape(act.grips[i])
		var fingers := _fingers[i]
		var k := 1. - exp(-16. * dt) if not _fresh else 1.
		for j in Hands.SIZE:
			fingers[j] = fingers[j].lerp(want[j], k)
		_fingers[i] = fingers
		tuck[i] = lerpf(tuck[i], share if act.grips[i] == Hands.HIDDEN else 0., 1. - exp(-11. * dt) if not _fresh else 1.)


# --- Bones ----------------------------------------------------------------


static func _frame(yaw: float, pitch: float, roll: float) -> Array[Vector3]:
	var f := Vector3(cos(yaw), 0., sin(yaw))
	var l := Vector3(sin(yaw), 0., -cos(yaw))
	var u := Vector3.UP * cos(pitch) + f * sin(pitch)
	f = f * cos(pitch) - Vector3.UP * sin(pitch)
	var side := l * cos(roll) + u * sin(roll)
	u = u * cos(roll) - l * sin(roll)
	return [f, u, side]


## Two bones from `a` towards `b`, bending the way `pole` points. The reach
## softens near full stretch, so a straight arm never snaps.
static func _bend_at(a: Vector3, b: Vector3, one: float, two: float, pole: Vector3) -> Array[Vector3]:
	var d := b - a
	var far := maxf(d.length(), .01)
	var dir := d / far
	var most := one + two
	var soft := most * .955
	if far > soft:
		far = soft + (most * .998 - soft) * (1. - exp(-(far - soft) / (most * .998 - soft)))
	far = maxf(far, absf(one - two) + .6)
	var along := (one * one - two * two + far * far) / (2. * far)
	var out := pole - dir * pole.dot(dir)
	out = out.normalized() if out.length_squared() > .0001 else Vector3.UP
	return [a + dir * along + out * sqrt(maxf(0., one * one - along * along)), a + dir * far]


func _solve(dt: float) -> void:
	var g := gait
	var f0 := Vector3(cos(g.yaw), 0., sin(g.yaw))
	var l0 := Vector3(sin(g.yaw), 0., -cos(g.yaw))
	hips = Vector3(g.x, g.base + Gait.HIP + pose.hip.y, 0.) + f0 * pose.hip.x + l0 * pose.hip.z
	# The chest stays a little open to the viewer, whichever way they face,
	# and the hips follow some of the way. A walk squares them up again.
	_open = float(build.open) * cos(g.yaw) * (1. - .45 * clampf(absf(g.v) / Gait.BRISK, 0., 1.))
	var pelvis := _frame(g.yaw + _open * .3 + pose.pelvis.x, pose.pelvis.y, pose.pelvis.z)
	# Never higher than a planted leg can hold. A foot about to land already
	# draws the hips down to meet it, and one that has just left lets go slowly.
	if seat < .5:
		var drop := 0.
		for foot in [g.left, g.right]:
			var bears := 1. if foot.planted else maxf(1. - smoothstep(0., .75, foot.t), smoothstep(.4, 1., foot.t))
			var joint: Vector3 = hips + pelvis[2] * (Gait.HIP_HALF * foot.side)
			var over := joint.y - g.reach_limit(joint, foot)
			if over > -.9:
				drop = maxf(drop, bears * ((over + .9) * (over + .9) / 3.6 if over < .9 else over))
		# A leg pulls the hips down at once and lets them up gently.
		_drop = drop if drop > _drop or _fresh else lerpf(_drop, drop, 1. - exp(-13. * dt))
		hips.y -= _drop
	for i in 2:
		var foot: Gait.Foot = g.left if i == 0 else g.right
		var joint := hips + pelvis[2] * (Gait.HIP_HALF * foot.side)
		var ahead := Vector3(cos(foot.yaw), .12, sin(foot.yaw))
		var leg := _bend_at(joint, foot.ankle, Gait.THIGH, Gait.SHIN, ahead + l0 * foot.side * .12)
		knee[i] = leg[0]
	waist = hips + pelvis[1] * 9.4
	var chest := _frame(g.yaw + _open + pose.chest.x, pose.chest.y, pose.chest.z)
	chest_f = chest[0]
	chest_u = chest[1]
	chest_l = chest[2]
	shoulders = waist + chest_u * (22.4 - float(build.yoke))
	neck = waist + chest_u * 22.4
	head_turn = g.yaw + pose.head.x
	var face := _frame(head_turn, pose.head.y + pose.chest.y * .35, pose.head.z)
	var small: float = build.head.y
	skull = neck + chest_u * float(build.nape) + face[1] * (2.3 + 6.6 * small) + face[0] * float(build.crane)
	var wide: float = build.shoulder.x
	for i in 2:
		var s := 1. if i == 0 else -1.
		var joint := shoulders + chest_l * (s * (wide - float(build.inset))) - chest_u * .4
		var goal := joint + f0 * pose.hands[i].x + Vector3.UP * pose.hands[i].y + l0 * pose.hands[i].z
		# A hand let go of something leaves from where it was.
		if (pinned.x if i == 0 else pinned.y) > 0.:
			_pin[i] = pin[i]
		var hold_on := clampf(_pinned.at.x if i == 0 else _pinned.at.y, 0., 1.)
		if hold_on > .002:
			goal = goal.lerp(_pin[i], hold_on)
		# Elbows sit behind a low hand and underneath a raised one.
		var out: float = pose.elbows[i]
		var back := lerpf(.62, -.12, smoothstep(-10., 6., goal.y - joint.y))
		var pole := (-f0 * back - Vector3.UP * .62) * cos(out) + l0 * (s * (.36 + sin(out))) + Vector3.UP * maxf(0., out - 1.) * .7
		var own: Vector3 = pose.poles[i]
		var sure := own.length()
		if sure > .01:
			pole = pole.normalized().lerp((f0 * own.x + Vector3.UP * own.y + l0 * own.z) / sure, minf(1., sure))
		var arm := _bend_at(joint, goal, UPPER, FORE, pole)
		elbow[i] = arm[0]
		wrist[i] = arm[1]


# --- Paper ----------------------------------------------------------------


func _ring(at: int, c: Vector2, l: Vector3, f: Vector3, a: float, b: float) -> void:
	var u := Vector2(l.x, -l.y + l.z * TILT) * a * size
	var w := Vector2(f.x, -f.y + f.z * TILT) * b * size
	var r := maxf(.001, sqrt(u.x * u.x + w.x * w.x))
	var cr := w.x / r
	var sr := u.x / r
	for k in Parts.COLS:
		var cs := cr * Parts.COS[k] - sr * Parts.SIN[k]
		var sn := sr * Parts.COS[k] + cr * Parts.SIN[k]
		pts[at + k] = c - u * cs + w * sn


func _limb(at: int, a: Vector2, b: Vector2, c: Vector2, wa: float, wb: float, wc: float) -> void:
	var ab := (b - a).normalized()
	var bc := (c - b).normalized()
	var na := Vector2(ab.y, -ab.x)
	var nc := Vector2(bc.y, -bc.x)
	var nb := na + nc
	nb /= maxf(.62, nb.length_squared() * .5)
	nb = nb.limit_length(1.2)
	pts[at] = a + na * wa * size
	pts[at + 1] = a - na * wa * size
	pts[at + 2] = b + nb * wb * size
	pts[at + 3] = b - nb * wb * size
	pts[at + 4] = c + nc * wc * size
	pts[at + 5] = c - nc * wc * size


func _draw_points(dt: float) -> void:
	var g := gait
	var pelvis := _frame(g.yaw + _open * .3 + pose.pelvis.x, pose.pelvis.y, pose.pelvis.z)
	var pf := pelvis[0]
	var pl := pelvis[2]
	hip_f = pf
	hip_l = pl
	# Torso.
	_ring(Parts.NECK, on_stage(neck), chest_l, chest_f, build.neck.x, build.neck.y)
	_ring(Parts.SHOULDER, on_stage(shoulders), chest_l, chest_f, build.shoulder.x, build.shoulder.y)
	_ring(Parts.CHEST, on_stage(waist + chest_u * 10.8 + chest_f * .5), chest_l, chest_f, build.chest.x, build.chest.y)
	var drape: float = build.drape
	_ring(Parts.WAIST, on_stage(waist + chest_f * drape), (chest_l + pl) * .5, (chest_f + pf) * .5, build.waist.x, build.waist.y)
	_ring(Parts.HIP, on_stage(hips + pelvis[1] * 1.5 + pf * drape * .5), pl, pf, build.hip.x, build.hip.y)
	# Legs. Whichever is nearer goes over the other.
	var near_left := pl.z * Gait.HIP_HALF > 0. if absf(pl.z) > .12 else g.left.z >= g.right.z
	for i in 2:
		var foot: Gait.Foot = g.left if i == 0 else g.right
		var at := Parts.LEG + (1 if (i == 0) == near_left else 0) * Parts.LEG_SIZE
		var joint := hips + pl * (Gait.HIP_HALF * foot.side)
		_limb(at, on_stage(joint), on_stage(knee[i]), on_stage(foot.ankle), build.thigh, build.knee, build.ankle)
		_foot(at + 6, foot)
	_skirt(dt, pf, pl)
	_face()
	for i in 2:
		_arm(i)
	_depth()


func _foot(at: int, foot: Gait.Foot) -> void:
	# A wedge: the toes stay down while the heel comes up.
	var c := cos(foot.pitch)
	var s := sin(foot.pitch)
	var fx := cos(foot.yaw)
	var fz := sin(foot.yaw)
	var ankle := foot.ankle
	var out: Array[Vector2] = []
	for q in [Vector2(-1.9, 1.6), Vector2(Gait.HEEL - .4, -Gait.ANKLE), Vector2(Gait.BALL, -Gait.ANKLE), Vector2(Gait.TOE, -Gait.ANKLE + .3), Vector2(3.0, .6)]:
		var d: float = q.x * c - q.y * s
		var h: float = q.x * s + q.y * c
		if q.x > Gait.BALL and foot.pitch < 0.:
			var bend := foot.pitch * (1. - foot.toes)
			d = Gait.BALL * c + Gait.ANKLE * s + (Gait.TOE - Gait.BALL) * cos(bend)
			h = Gait.BALL * s - Gait.ANKLE * c + .3 + (Gait.TOE - Gait.BALL) * sin(bend)
		out.append(on_stage(ankle + Vector3(fx * d, h, fz * d)))
	var facing := fx >= 0.
	# Head on, a foot is a short blunt shape with no direction to it.
	var blunt := smoothstep(.62, .97, absf(fz))
	var mid := on_stage(ankle)
	for i in 5:
		var q := out[4 - i] if facing else out[i]
		if blunt > 0.:
			var f: Vector2 = BLUNT[i]
			q = q.lerp(mid + Vector2(f.x, -(f.x * 0. + f.y * (c if f.y < 0. else 1.))) * size, blunt)
		pts[at + i] = q


func _skirt(dt: float, pf: Vector3, pl: Vector3) -> void:
	# The hem hangs from the hips by a cloth of fixed length. The legs push
	# it from inside, the air and its own weight do the rest.
	var g := gait
	var long: float = build.skirt
	var reach := PackedFloat32Array([1e6, -1e6, 1e6, -1e6])
	var lift_l := Vector2(1e6, 0.)
	var lift_r := Vector2(-1e6, 0.)
	for i in 2:
		var foot: Gait.Foot = g.left if i == 0 else g.right
		var joint := hips + pl * (Gait.HIP_HALF * foot.side)
		var q := joint.lerp(knee[i], long / Gait.THIGH) if long < Gait.THIGH else knee[i].lerp(foot.ankle, minf(1., (long - Gait.THIGH) / Gait.SHIN))
		var half := long * .5
		var m := joint.lerp(knee[i], minf(1., half / Gait.THIGH))
		reach[0] = minf(reach[0], q.x)
		reach[1] = maxf(reach[1], q.x)
		reach[2] = minf(reach[2], m.x)
		reach[3] = maxf(reach[3], m.x)
		if long > Gait.THIGH and long < Gait.THIGH * 1.3:
			# This hem hangs at the knee, so the knee itself has to stay in.
			reach[0] = minf(reach[0], knee[i].x - 3.0)
			reach[1] = maxf(reach[1], knee[i].x + 3.0)
		if long > Gait.THIGH * .8:
			# A lifted knee carries the cloth out and up with it.
			var kx := knee[i].x
			if kx < lift_l.x:
				lift_l = Vector2(kx, on_stage(knee[i]).y)
			if kx > lift_r.x:
				lift_r = Vector2(kx, on_stage(knee[i]).y)
	var c := cos(g.yaw)
	var s := absf(sin(g.yaw))
	var ahead := absf(c)
	var tail: float = build.tail
	var a: Vector2 = build.hem
	var b: Vector2 = build.mid
	# Rest widths either side. The back of a coat stands off further.
	var front_h: float = a.y * ahead + a.x * s
	var back_h: float = a.y * ahead * tail + a.x * s
	var front_m: float = b.y * ahead + b.x * s
	var back_m: float = b.y * ahead * lerpf(1., tail, .4) + b.x * s
	var right_h := front_h if c >= 0. else back_h
	var left_h := back_h if c >= 0. else front_h
	var right_m := front_m if c >= 0. else back_m
	var left_m := back_m if c >= 0. else front_m
	var mid := hips.x + pose.hip.x * -.2 * c
	var lo := minf(mid - left_h, reach[0] - 3.4)
	var hi := maxf(mid + right_h, reach[1] + 3.4)
	var lo_m := minf(mid - left_m, reach[2] - 4.4)
	var hi_m := maxf(mid + right_m, reach[3] + 4.4)
	var w := TAU * cloth_hz
	var sweep: float = build.sweep
	var slant: float = build.slant
	var steps := maxi(1, ceili(dt / .009))
	var h := dt / steps
	for k in Parts.COLS:
		var u: float = (Parts.SIN[k] + 1.) * .5
		var goal := lerpf(lo, hi, u)
		var goal_m := lerpf(lo_m, hi_m, u)
		# Folds answer the wind one after another.
		var air := breeze * (1. + .35 * sin(clock * 5.1 - k * 1.1 + phase_offset))
		# The wind gets under the back of a long coat and holds it out.
		var rear := (.5 - (u - .5) * signf(c)) * ahead
		var out := -signf(c) * sweep * pow(rear, 1.6) * (.74 + .20 * gust + .06 * sin(clock * 4.3 - rear * 2. + phase_offset))
		goal += out
		goal_m += out * .42
		if _fresh:
			_hem_x[k] = goal
			_hem_v[k] = 0.
			_mid_x[k] = goal_m
			_mid_v[k] = 0.
		var hz := w * (1. - .10 * absf(k - 2.5) / 2.5)
		for n in steps:
			_hem_v[k] += ((goal + air * 2.2 - _hem_x[k]) * hz * hz - _hem_v[k] * 2. * cloth_ease * hz) * h
			_hem_x[k] += _hem_v[k] * h
			_mid_v[k] += ((goal_m + air * .8 - _mid_x[k]) * hz * hz * 2.2 - _mid_v[k] * 2.4 * cloth_ease * hz * 1.5) * h
			_mid_x[k] += _mid_v[k] * h
	# Legs can't come through the cloth.
	_hem_x[0] = minf(_hem_x[0], reach[0] - 2.3)
	_hem_x[Parts.COLS - 1] = maxf(_hem_x[Parts.COLS - 1], reach[1] + 2.3)
	_mid_x[0] = minf(_mid_x[0], reach[2] - 3.4)
	_mid_x[Parts.COLS - 1] = maxf(_mid_x[Parts.COLS - 1], reach[3] + 3.4)
	# A long robe's middle ring goes out to the knee. A short one ends there, so
	# it runs straight down the thigh to the hem.
	var robe := smoothstep(13.5, 19., long * .5)
	var out_l := smoothstep(5., 15., hips.x - lift_l.x) * robe if lift_l.x < 1e5 else 0.
	var out_r := smoothstep(5., 15., lift_r.x - hips.x) * robe if lift_r.x > -1e5 else 0.
	if out_l > 0.:
		_mid_x[0] = lerpf(_mid_x[0], minf(_mid_x[0], lift_l.x - 4.), out_l)
	if out_r > 0.:
		_mid_x[Parts.COLS - 1] = lerpf(_mid_x[Parts.COLS - 1], maxf(_mid_x[Parts.COLS - 1], lift_r.x + 4.), out_r)
	var ground := on_stage(Vector3(0., g.base, 0.)).y
	for k in Parts.COLS:
		var top := pts[Parts.HIP + k]
		var near: float = Parts.COS[k]
		var dx := _mid_x[k] * size - top.x
		var behind := (.5 - ((Parts.SIN[k] + 1.) * .5 - .5) * signf(c)) * ahead + .5 * (1. - ahead)
		var half := long * .5 * size * (1. + slant * (behind * 2. - 1.))
		var my := top.y + sqrt(maxf(half * half * .1, half * half - dx * dx * .8))
		var u: float = (Parts.SIN[k] + 1.) * .5
		if out_r > 0.:
			my = lerpf(my, lift_r.y, out_r * smoothstep(.45, 1., u))
		if out_l > 0.:
			my = lerpf(my, lift_l.y, out_l * smoothstep(.55, 0., u))
		if seat > 0.:
			my = lerpf(my, minf(my, top.y + 5. * size), seat * smoothstep(.75, .3, u))
		my = minf(my, ground - 2. * size)
		pts[Parts.MID + k] = Vector2(_mid_x[k] * size, my + near * .8 * size)
		var ex := _hem_x[k] * size - _mid_x[k] * size
		var hy := my + sqrt(maxf(half * half * .1, half * half - ex * ex * .8))
		if seat > 0.:
			hy = lerpf(hy, minf(hy, top.y + 7. * size), seat * smoothstep(.62, .2, u))
		# What reaches the ground lies out on it.
		var over := hy - ground
		if over > 0.:
			hy = ground
			var way := (u - .5) * 2.
			pts[Parts.HEM + k].x = _hem_x[k] * size + way * over * .45
			pts[Parts.HEM + k].y = hy + near * 1.2 * size
			continue
		pts[Parts.HEM + k] = Vector2(_hem_x[k] * size, minf(ground, hy + near * 1.6 * size) if over > -2. * size else hy + near * 1.6 * size)
	# Paper is cut straight: one line for the hem, and sides without a bulge.
	var last := Parts.COLS - 1
	var l0 := pts[Parts.HEM]
	var l1 := pts[Parts.HEM + last]
	var low := maxf(0., pts[Parts.HEM + 2].lerp(pts[Parts.HEM + 3], .5).y - (l0.y + l1.y) * .5) * .55
	l0.y += low * build.square
	l1.y += low * build.square
	pts[Parts.HEM] = l0
	pts[Parts.HEM + last] = l1
	for k in range(1, last):
		var on := lerpf(l0.y, l1.y, clampf((pts[Parts.HEM + k].x - l0.x) / maxf(1., l1.x - l0.x), 0., 1.))
		pts[Parts.HEM + k].y = lerpf(pts[Parts.HEM + k].y, on, build.square)
	for k in [0, last]:
		var line := pts[Parts.HIP + k].lerp(pts[Parts.HEM + k], .5)
		var mid_ := pts[Parts.MID + k]
		var outward := signf(k - .5)
		if (mid_.x - line.x) * outward < 1.5 * size:
			pts[Parts.MID + k] = mid_.lerp(Vector2(line.x, mid_.y), .62 * build.square)
	# Cloth has weight: it takes up a knock over a few frames.
	var root := on_stage(hips)
	var take := 1. - exp(-24. * dt)
	if _cloth.size() != Parts.COLS * 2:
		_cloth.resize(Parts.COLS * 2)
	for k in Parts.COLS * 2:
		var at := pts[Parts.MID + k] - root
		_cloth[k] = at if _fresh else _cloth[k].lerp(at, take)
		pts[Parts.MID + k] = root + _cloth[k]


func _face() -> void:
	var yaw := head_turn
	var c := cos(yaw)
	# A flat head is either a profile or a full face, and goes from one to the
	# other quickly.
	var side := smoothstep(.06, .74, absf(c))
	var pitch := pose.head.y + pose.chest.y * .35
	var turn := (pitch * c) + pose.head.z * -sin(yaw)
	var mid := on_stage(skull) + Vector2(0., pitch * sin(yaw) * 2.) * size
	var k: Vector2 = build.head * size
	var way := 1. if c >= 0. else -1.
	var lay := func(p: Vector2) -> Vector2: return mid + Vector2(p.x * k.x, -p.y * k.y).rotated(turn)
	for i in Parts.HEAD_SIZE:
		# Facing left, the same outline runs the other way round.
		var k_ := i if way > 0. else (Parts.HEAD_SIZE - i) % Parts.HEAD_SIZE
		pts[Parts.HEAD + i] = lay.call(FRONT[k_].lerp(PROFILE[k_], side) * Vector2(way, 1.))
	# The neck runs from under the jaw into the collar.
	var n0 := on_stage(neck - chest_u * 1.5)
	var left := Vector2(-2.0, -3.6).lerp(NAPE if way > 0. else GULLET * Vector2(-1., 1.), side)
	var right := Vector2(2.0, -3.6).lerp(GULLET if way > 0. else NAPE * Vector2(-1., 1.), side)
	pts[Parts.THROAT] = lay.call(left)
	pts[Parts.THROAT + 1] = lay.call(right)
	# However far they bow, it keeps its width.
	var rise := (mid - n0).normalized()
	var broad := Vector2(-rise.y, rise.x) * 2.4 * size
	pts[Parts.THROAT + 2] = n0 + broad - rise * 1.2 * size
	pts[Parts.THROAT + 3] = n0 - broad - rise * 1.2 * size
	var hat: Array = build.hat
	if hat.is_empty():
		return
	if bare_head:
		for i in Parts.HAT_SIZE + 12:
			pts[Parts.HAT + i] = mid
		return
	var full: Array = build.hat_front
	var shape := PackedVector2Array()
	for i in Parts.HAT_SIZE:
		var p: Vector2 = hat[i] if way > 0. else hat[(Parts.HAT_SIZE - i) % Parts.HAT_SIZE] * Vector2(-1., 1.)
		shape.append((full[i] as Vector2).lerp(p, side))
		pts[Parts.HAT + i] = lay.call(shape[i])
	var folds: Array = build.folds
	for f in folds.size():
		for about in 2:
			# Three corners a fold, its point first. On their left the other two swap.
			var at := Parts.CREASE + (f * 2 + about) * 3
			var gone := false
			for i in 3:
				var q: Vector3 = folds[f][i if about == 0 or i == 0 else 3 - i]
				var angle := q.x if about == 0 else -q.x
				var h := lerpf(q.z, q.y, side)
				var span := _across_hat(shape, h)
				var u := cos(yaw - angle)
				if sin(yaw - angle) <= 0.:
					# Round the back it waits on the edge it went over.
					u = -1. if about == 0 else 1.
					gone = gone or i == 0
				pts[at + i] = pts[at] if gone and i > 0 else lay.call(Vector2(lerpf(span.x, span.y, .5 + .5 * u), h))


## How far a hat reaches left and right at one height.
static func _across_hat(shape: PackedVector2Array, h: float) -> Vector2:
	var lo := INF
	var hi := -INF
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		if (a.y - h) * (b.y - h) <= 0. and a.y != b.y:
			var x := lerpf(a.x, b.x, (h - a.y) / (b.y - a.y))
			lo = minf(lo, x)
			hi = maxf(hi, x)
	return Vector2(lo, hi) if lo <= hi else Vector2.ZERO


func _arm(i: int) -> void:
	var at := Parts.ARM + i * Parts.ARM_SIZE
	var s := 1. if i == 0 else -1.
	var wide: float = build.shoulder.x
	var sleeve: Vector3 = build.sleeve
	var joint := on_stage(shoulders + chest_l * (s * (wide - maxf(sleeve.x * .62, float(build.inset)))) - chest_u * (sleeve.x * .80))
	var e := on_stage(elbow[i])
	var w := on_stage(wrist[i])
	var arm: Vector3 = build.arm
	_limb(at, joint, e, w, arm.x, arm.y, arm.z)
	# The sleeve, as far as it goes. Its top is round, so a shoulder never
	# shows a corner however the arm hangs.
	var cuff := lerpf(build.cuff, maxf(build.cuff, 2.), tuck[i])
	var m := at + Parts.SLEEVE + 3
	var bend := e
	var end := e.lerp(w, cuff - 1.)
	if cuff <= 1.:
		end = joint.lerp(e, cuff)
		bend = joint.lerp(end, .5)
	_limb(m, joint, bend, end, sleeve.x, sleeve.y, sleeve.z)
	var dir := (bend - joint).normalized()
	var out := Vector2(dir.y, -dir.x)
	pts[m - 3] = joint - dir * sleeve.x * size
	pts[m - 2] = joint + (out - dir) * .707 * sleeve.x * size
	pts[m - 1] = joint - (out + dir) * .707 * sleeve.x * size
	# Body and sleeve share one line: along the shoulder to the body's own
	# corner, then down the arm. From the side, the near arm carries on from
	# the back and the far one from the chest.
	var way := chest_l.x * s
	if absf(way) < .3:
		way = -s * chest_l.z * cos(gait.yaw)
	var corner := pts[Parts.SHOULDER + (Parts.COLS - 1 if way > 0. else 0)]
	var trap := on_stage(neck + chest_l * (s * build.neck.x) - chest_u * 1.6).lerp(on_stage(shoulders + chest_l * (s * wide) - chest_u * 1.4), .5)
	var peak: float = build.peak
	var outer := 0 if out.x * way > 0. else 1
	if peak > 0.:
		# Padded: the shoulder's line runs on until it meets the sleeve's edge.
		var run := corner - trap
		var meet := run.cross(dir)
		var sure := smoothstep(.45, .8, absf(meet) / maxf(1., run.length()))
		if sure > 0.:
			corner = corner.lerp(trap + run * clampf((pts[m + outer] - trap).cross(dir) / meet, .8, 1.7), peak * sure)
	pts[m - 3] = corner.lerp(trap, smoothstep(.25, .8, absf(chest_l.x)))
	pts[m - 2 + outer] = corner
	var bell: float = build.bell
	var last := (end - bend).normalized()
	if bell > 0.:
		# A wide cuff hangs from the underside of the arm, and along it when the
		# arm points down.
		var low := smoothstep(-1., 1., (pts[m + 4].y - pts[m + 5].y) / (sleeve.z * size * 1.4))
		var drop := (Vector2(0., 1.) - last * .35) * bell * smoothstep(.30, .92, absf(last.x)) * size
		pts[m + 4] += drop * low
		pts[m + 5] += drop * (1. - low)
	# The side of it the light misses opens from nothing at the shoulder.
	var key := Vector2(_shade_from, .62).normalized()
	var n1 := (out + Vector2(last.y, -last.x)).normalized()
	var n2 := Vector2(last.y, -last.x)
	var f := at + Parts.FOLD_IN
	pts[f] = pts[m + 2].lerp(pts[m + 3], clampf(n1.dot(key) * 1.2, 0., 1.) * .46)
	pts[f + 1] = pts[m + 4].lerp(pts[m + 5], clampf(n2.dot(key) * 1.2, 0., 1.) * .52)
	pts[f + 2] = pts[m + 3].lerp(pts[m + 2], clampf(-n1.dot(key) * 1.2, 0., 1.) * .46)
	pts[f + 3] = pts[m + 5].lerp(pts[m + 4], clampf(-n2.dot(key) * 1.2, 0., 1.) * .52)
	# The hand carries on from the forearm.
	var c := cos(gait.yaw)
	var flip := 1. if c >= 0. else -1.
	dir = (w - e).normalized()
	if (w - e).length_squared() < 4.:
		dir = Vector2(flip, 0.)
	dir = dir.rotated(-pose.palms[i] * flip)
	var up := Vector2(dir.y, -dir.x) * flip
	var fingers := _fingers[i]
	var large: float = float(build.hand) * size
	for j in Hands.SIZE:
		pts[at + Parts.HAND + j] = w + (dir * fingers[j].x + up * fingers[j].y) * large
	palm_at[i] = w + dir * 5.0 * large + up * .2 * large
	palm_turn[i] = dir.angle()


# --- Light on the cloth -------------------------------------------------------


# How much of the width the light misses, from the neck to the hem. The tops of
# the shoulders are always lit. From there it widens to a slanted cut.
const MISSED: Array[float] = [0., 0., .20, .26, .20, .22, .25]


func _terminator(dt: float) -> void:
	var want := clampf(-lit_from * 1.5, -1., 1.)
	_shade_from = want if _fresh else lerpf(_shade_from, want, 1. - exp(-7. * dt))
	for r in 7:
		var at := r * Parts.COLS
		pts[Parts.TERM + r] = _across(at, 1. - 2. * MISSED[r] * maxf(0., _shade_from))
		pts[Parts.TERM + 7 + r] = _across(at, -1. + 2. * MISSED[r] * maxf(0., -_shade_from))
		if r == 6:
			for k in 2:
				pts[Parts.FOOT + k] = _across(at, maxf(1. - 2. * MISSED[r] * maxf(0., _shade_from), Parts.SIN[3 + k]))
				pts[Parts.FOOT + 2 + k] = _across(at, minf(-1. + 2. * MISSED[r] * maxf(0., -_shade_from), Parts.SIN[2 - k]))
	for i in 2:
		_cast_arm(i)


## A place across a ring, from its left edge, -1, to its right, 1.
func _across(at: int, u: float) -> Vector2:
	for k in range(1, Parts.COLS):
		if u <= Parts.SIN[k] or k == Parts.COLS - 1:
			return pts[at + k - 1].lerp(pts[at + k], clampf((u - Parts.SIN[k - 1]) / (Parts.SIN[k] - Parts.SIN[k - 1]), 0., 1.))
	return pts[at]


## The arm nearer the viewer throws one bold shadow over the body: the sleeve's
## own outline, moved over and kept on the cloth. It opens from nothing at the
## shoulder, so the two dark shapes share one straight edge.
func _cast_arm(i: int) -> void:
	var at := Parts.CAST + i * 6
	var m := Parts.ARM + i * Parts.ARM_SIZE + Parts.SLEEVE + 3
	if _order & (1 << i):
		for k in 6:
			pts[at + k] = pts[m]
		return
	var off := Vector2(_shade_from * 3.4, 2.6) * size
	var area := 0.
	var ends: int = build.get("sash", Parts.HEM)
	var lowest := pts[ends].lerp(pts[ends + Parts.COLS - 1], .5).y
	var lit := [pts[m], pts[m + 1]]
	for k in 3:
		var by := off * (.62 if k == 1 else float(k) * .5)
		var a := pts[m + k * 2] + by
		var b := pts[m + k * 2 + 1] + by
		if k == 2:
			# It goes behind a sash and doesn't come out below.
			a = lit[0].lerp(a, clampf((lowest - lit[0].y) / maxf(1., a.y - lit[0].y), 0., 1.))
			b = lit[1].lerp(b, clampf((lowest - lit[1].y) / maxf(1., b.y - lit[1].y), 0., 1.))
		lit = [a, b]
		pts[at + k] = _inside(a, b)
		pts[at + 5 - k] = _inside(b, a)
	for k in 6:
		area += pts[at + k].cross(pts[at + (k + 1) % 6])
	if area < 0.:
		for k in 3:
			var was := pts[at + k]
			pts[at + k] = pts[at + 5 - k]
			pts[at + 5 - k] = was
	# Pressed against the body's edge there's nothing worth showing.
	for k in [1, 2]:
		var full := smoothstep(1.4, 3.2, pts[at + k].distance_to(pts[at + 5 - k]) / size)
		var mid := (pts[at + k] + pts[at + 5 - k]) * .5
		pts[at + k] = mid.lerp(pts[at + k], full)
		pts[at + 5 - k] = mid.lerp(pts[at + 5 - k], full)


## `p`, or where the line to it from `other` leaves the body's cloth.
func _inside(p: Vector2, other: Vector2) -> Vector2:
	var out := _held(p)
	for n in 2:
		if absf(p.x - other.x) > .5:
			out = _held(other.lerp(p, clampf((out.x - other.x) / (p.x - other.x), 0., 1.)))
	return out


## The place on the body's cloth beside `p`.
func _held(p: Vector2) -> Vector2:
	var last := Parts.COLS - 1
	for r in range(1, 7):
		var a := r * Parts.COLS
		var top := (pts[a].y + pts[a + last].y) * .5
		if r == 6 or p.y < (pts[a + 6].y + pts[a + 6 + last].y) * .5:
			var low := (pts[a + 6].y + pts[a + 6 + last].y) * .5 if r < 6 else top + 1.
			var t := clampf((p.y - top) / maxf(1., low - top), 0., 1.)
			var b := a + 6 if r < 6 else a
			var left := pts[a].lerp(pts[b], t)
			var right := pts[a + last].lerp(pts[b + last], t)
			return Vector2(clampf(p.x, minf(left.x, right.x), maxf(left.x, right.x)), lerpf(left.y, right.y, .5) if p.y < top or t >= 1. else p.y)
	return p


## Lays a shape whose corners may run either way round.
func lay(at: int, places: PackedVector2Array) -> void:
	var n := places.size()
	var area := 0.
	for i in n:
		area += places[i].cross(places[(i + 1) % n])
	for i in n:
		pts[at + i] = places[i if area >= 0. else (n - i) % n]


## Puts something in a hand. It's drawn just under the fist.
func carry(i: int, thing: Node2D) -> void:
	if held[i] == thing:
		return
	if held[i]:
		remove_child(held[i])
	held[i] = thing
	if thing:
		if thing.get_parent():
			thing.get_parent().remove_child(thing)
		add_child(thing)
	_order = -1


## The arm further from the viewer goes behind the body. It's the elbow that
## tells, and one that has gone behind takes a little more to come back.
func _depth() -> void:
	if layers.is_empty():
		return
	var order := 0
	for i in 2:
		var off := (elbow[i].z - hips.z) * 1.4 + (wrist[i].z - hips.z) * .6
		if off < (-1.5 if _order >= 0 and _order & (1 << i) else -4.) or under[i]:
			order |= 1 << i
	if order == _order:
		return
	_order = order
	var row: Array[Node2D] = []
	for side in 2:
		if order & (1 << side):
			if held[side]:
				row.append(held[side])
			row.append(layers[side])
	row.append(layers[Parts.Layer.CORE])
	row.append(layers[Parts.Layer.TOP])
	for side in 2:
		if not order & (1 << side):
			if held[side]:
				row.append(held[side])
			row.append(layers[side])
	for i in row.size():
		move_child(row[i], i)


## The hat as a thing by itself, cut the way it's seen now, with its outline.
## It goes on answering to the same lamp.
func doff(lamp: Vector4) -> Array:
	var ink: Parts.Ink = call(&"hat_ink")
	var top := Paper.tone(ink.moon_off.lerp(ink.moon, _lit.y), ink.lamp, lamp * _lit.x)
	var dark := Paper.tone(ink.moon_off, ink.lamp_off, lamp * _lit.x)
	var ring := pts.slice(Parts.HAT, Parts.HAT + Parts.HAT_SIZE)
	var p := Paper.new()
	p.shape(ring, top)
	for i in (build.folds as Array).size() * 2:
		var fold := pts.slice(Parts.CREASE + i * 3, Parts.CREASE + i * 3 + 3)
		if absf((fold[1] - fold[0]).cross(fold[2] - fold[0])) > 6.:
			p.shape(fold, dark)
	bare_head = true
	return [Sheet.new(p), ring]


## What a round finds here: "hat", "body" or nothing.
func hit(at: Vector2) -> String:
	if not visible:
		return ""
	if not (build.hat as Array).is_empty() and not bare_head:
		if Geometry2D.is_point_in_polygon(at, pts.slice(Parts.HAT, Parts.HAT + Parts.HAT_SIZE)):
			return "hat"
	if Geometry2D.is_point_in_polygon(at, pts.slice(Parts.HEAD, Parts.HEAD + Parts.HEAD_SIZE)):
		return "body"
	if Geometry2D.is_point_in_polygon(at, pts.slice(Parts.THROAT, Parts.THROAT + 4)):
		return "body"
	var trunk := PackedVector2Array()
	for r in 7:
		trunk.append(pts[r * Parts.COLS + Parts.COLS - 1])
	for k in range(Parts.COLS - 2, 0, -1):
		trunk.append(pts[Parts.HEM + k])
	for r in range(6, -1, -1):
		trunk.append(pts[r * Parts.COLS])
	if Geometry2D.is_point_in_polygon(at, trunk):
		return "body"
	for limb in [Parts.LEG, Parts.LEG + Parts.LEG_SIZE, Parts.ARM, Parts.ARM + Parts.SLEEVE + 3, Parts.ARM + Parts.ARM_SIZE, Parts.ARM + Parts.ARM_SIZE + Parts.SLEEVE + 3]:
		var q: int = limb
		if Geometry2D.is_point_in_polygon(at, PackedVector2Array([pts[q], pts[q + 2], pts[q + 4], pts[q + 5], pts[q + 3], pts[q + 1]])):
			return "body"
	for i in 2:
		if at.distance_to(on_stage(wrist[i]).lerp(palm_at[i], .6)) < 4.6 * size:
			return "body"
	return ""


## Between two rings, column by column, for belts and borders.
func between(at: int, a: int, b: int, t: float) -> void:
	for k in Parts.COLS:
		pts[at + k] = pts[a + k].lerp(pts[b + k], t)


## Lays a cut piece on the cloth. Each corner is (ring, angle): rings count from
## the neck, 0, down to the hem, 6, and the angle runs from the front of the body
## to its left. Listed clockwise, seen from outside. Corners that pass round
## the body wait on the edge the piece itself went over.
func patch(at: int, about: float, places: Array) -> void:
	var seen := false
	var edge := Vector2.ZERO
	for i in places.size():
		var q: Vector2 = places[i]
		var r := clampi(int(q.x), 0, 5)
		var t := q.x - r
		var one := _on_cloth(r, q.y, about)
		var two := _on_cloth(r + 1, q.y, about) if t > .001 else one
		seen = seen or one.z > 0. or two.z > 0.
		pts[at + i] = Vector2(one.x, one.y).lerp(Vector2(two.x, two.y), t)
		edge = pts[at + i]
	if not seen:
		for i in places.size():
			pts[at + i] = edge
	elif places.size() == 3:
		# Going round the side, a fold closes up before it's a mere line.
		var foot := (pts[at + 1] + pts[at + 2]) * .5
		var full := smoothstep(.7, 1.9, pts[at + 1].distance_to(pts[at + 2]) / size)
		pts[at + 1] = foot.lerp(pts[at + 1], full)
		pts[at + 2] = foot.lerp(pts[at + 2], full)


## A long fold on one side of the body: its point up at `ring`, its foot on the
## hem. `lean` carries the foot round towards the back.
func fold(at: int, side: float, ring: float, angle: float, half: float, lean := .06) -> void:
	var a := angle * side
	var foot := (angle + lean) * side
	patch(at, a, [Vector2(ring, a), Vector2(6., foot + half * .5), Vector2(6., foot - half * .5)])


## Screen place on one ring, with z above 0 where it shows.
func _on_cloth(r: int, angle: float, about: float) -> Vector3:
	var at := r * Parts.COLS
	var l := chest_l
	var f := chest_f
	var wide: Vector2 = build[RINGS[r]]
	if r == 3:
		l = (chest_l + hip_l) * .5
		f = (chest_f + hip_f) * .5
	elif r > 3:
		l = hip_l
		f = hip_f
	var s := sin(angle)
	var c := cos(angle)
	var z := l.z * wide.x * s + f.z * wide.y * c
	var last := Parts.COLS - 1
	if z <= 0.:
		var sa := sin(about)
		var ca := cos(about)
		var right := angle > about
		if l.z * wide.x * sa + f.z * wide.y * ca <= 0.:
			right = l.x * wide.x * sa + f.x * wide.y * ca >= 0.
		var q := pts[at + last] if right else pts[at]
		return Vector3(q.x, q.y, 0.)
	var x := l.x * wide.x * s + f.x * wide.y * c
	var out := sqrt(pow(l.x * wide.x, 2.) + pow(f.x * wide.y, 2.))
	var u := clampf(x / maxf(out, .001), -1., 1.)
	for k in range(1, Parts.COLS):
		if u <= Parts.SIN[k] or k == last:
			var q := pts[at + k - 1].lerp(pts[at + k], clampf((u - Parts.SIN[k - 1]) / (Parts.SIN[k] - Parts.SIN[k - 1]), 0., 1.))
			return Vector3(q.x, q.y, 1.)
	return Vector3.ZERO


## Costume pieces a figure adds for itself.
func _dress_extra(_dt: float) -> void:
	pass
