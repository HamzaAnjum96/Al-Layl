extends Node2D
## One person. A skeleton in body units, dressed by moving paper corners.
const Parts := preload("res://src/cast/parts.gd")
const Gait := preload("res://src/cast/gait.gd")
const Pose := preload("res://src/cast/pose.gd")
const Spring := preload("res://src/cast/spring.gd")
const Hands := preload("res://src/cast/hands.gd")
const Costumes := preload("res://src/cast/costumes.gd")
const SHADER := preload("res://src/cast/figure.gdshader")
const RINGS: Array[String] = ["neck", "shoulder", "chest", "waist", "hip", "mid", "hem"]
const EVERYWHERE := Rect2(-2000., -2000., 6000., 5000.)

const UPPER := 15.6
const FORE := 14.2
const TILT := .15           # how much depth lowers a point on the screen

# Face in profile, clockwise from the crown, and from the front.
const PROFILE: Array[Vector2] = [
	Vector2(.6, 8.2), Vector2(4.0, 7.0), Vector2(5.8, 4.2), Vector2(6.0, 1.2), Vector2(6.0, -1.8), Vector2(5.4, -4.6),
	Vector2(4.4, -8.0), Vector2(1.2, -7.0), Vector2(-1.9, -5.4), Vector2(-4.8, -3.2), Vector2(-6.4, .5), Vector2(-5.9, 4.4),
	Vector2(-3.5, 7.1), Vector2(-1.3, 8.1)
]
const FRONT: Array[Vector2] = [
	Vector2(0., 8.2), Vector2(3.1, 7.2), Vector2(5.1, 4.2), Vector2(5.4, .7), Vector2(5.1, -2.3), Vector2(4.0, -5.0),
	Vector2(2.1, -7.5), Vector2(0., -8.1), Vector2(-2.1, -7.5), Vector2(-4.0, -5.0), Vector2(-5.1, -2.3), Vector2(-5.4, .7),
	Vector2(-5.1, 4.2), Vector2(-3.1, 7.2)
]

# A foot from the front, clockwise from the instep's left.
const BLUNT: Array[Vector2] = [Vector2(-1.7, 1.2), Vector2(1.7, 1.2), Vector2(2.9, -4.0), Vector2(0., -5.0), Vector2(-2.9, -4.0)]

# Build: half widths and half depths of the body's rings, in body units.
var build := {
	"neck": Vector2(3.0, 3.0), "shoulder": Vector2(9.6, 4.6), "chest": Vector2(9.0, 6.0), "waist": Vector2(6.8, 5.0),
	"hip": Vector2(7.8, 6.2), "mid": Vector2(9.2, 8.0), "hem": Vector2(11.5, 9.5), "skirt": 40., "tail": 1.,
	"thigh": 4.2, "knee": 3.0, "ankle": 1.9, "arm": Vector3(2.7, 2.1, 1.5), "sleeve": Vector3(3.8, 3.4, 3.0), "cuff": 1.72,
	"head": Vector2(.84, .92), "hat": []
}
var size := 2.55            # stage units per body unit
var floor_at := 360.        # stage height of the ground at gait height zero

var gait := Gait.new()
var pose := Pose.new()      # what the solver reads
var act := Pose.new()       # what the performance asks for, on top of the walk
var hold := Vector2.ZERO    # how far each hand leaves the arm's swing for `act`
var pin: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]   # hands held to places on the stage
var pinned := Vector2.ZERO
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
var bare_head := false      # the hat has gone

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
var _bend := Spring.new(1.6, .85)
var _hold := Spring.new(2.6, 1.)
var _fingers: Array[PackedVector2Array] = []
var _hem_x := PackedFloat32Array()
var _hem_v := PackedFloat32Array()
var _mid_x := PackedFloat32Array()
var _mid_v := PackedFloat32Array()
var _fresh := true
var _order := -1
var _last_v := 0.
var _step_dip := 0.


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
	material_.set_shader_parameter("lamp_key", Vector4(lamp.x, lamp.y, -.06, warmth))
	material_.set_shader_parameter("moon_key", Vector4(-.72, .30, 0., moon))


func stand(x: float, facing: float) -> void:
	gait.settle(x / size, facing)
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
	_solve()
	_draw_points(dt)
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
	var swing := [Vector3(1.6, -27.6 + .25 * breath, 1.8), Vector3(1.6, -27.6 + .25 * breath, -1.8)]
	var bend := Vector2(.34, .34)
	if g.walking or going > 0.:
		var p := g.phase * TAU
		var r := g.run
		var w := going
		# Down as the front foot takes the weight, up as the body passes over.
		var bob := lerpf(-.85, -2.7, r) * cos(2. * (p - lerpf(.30, 1.12, r) * 1.)) * minf(1., brisk + .25)
		if g.climbing:
			bob = 0.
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
		for i in 2:
			_hand[i].snap(act.hands[i])
	pose.hip = hip + _hip.step(act.hip, dt)
	pose.pelvis = pelvis + _pelvis.step(act.pelvis, dt)
	pose.chest = chest + _chest.step(act.chest, dt)
	pose.head = head + _head.step(act.head, dt)
	var el := _elbows.step(Vector3(act.elbows.x, act.elbows.y, 0.), dt)
	var pa := _palms.step(Vector3(act.palms.x, act.palms.y, 0.), dt)
	var h := _hold.step(Vector3(hold.x, hold.y, 0.), dt)
	for i in 2:
		var asked: Vector3 = _hand[i].step(act.hands[i], dt)
		var share := clampf(h.x if i == 0 else h.y, 0., 1.)
		pose.hands[i] = (swing[i] as Vector3).lerp(asked, share)
		pose.elbows[i] = lerpf(0., el.x if i == 0 else el.y, share)
		pose.palms[i] = lerpf(bend[i], pa.x if i == 0 else pa.y, share)
		var want: PackedVector2Array = Hands.shape(act.grips[i])
		var fingers := _fingers[i]
		var k := 1. - exp(-16. * dt) if not _fresh else 1.
		for j in Hands.SIZE:
			fingers[j] = fingers[j].lerp(want[j], k)
		_fingers[i] = fingers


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


func _solve() -> void:
	var g := gait
	var f0 := Vector3(cos(g.yaw), 0., sin(g.yaw))
	var l0 := Vector3(sin(g.yaw), 0., -cos(g.yaw))
	hips = Vector3(g.x, g.base + Gait.HIP + pose.hip.y, 0.) + f0 * pose.hip.x + l0 * pose.hip.z
	var pelvis := _frame(g.yaw + pose.pelvis.x, pose.pelvis.y, pose.pelvis.z)
	# Never higher than a planted leg can hold.
	if seat < .5:
		for foot in [g.left, g.right]:
			if foot.planted:
				var joint: Vector3 = hips + pelvis[2] * (Gait.HIP_HALF * foot.side)
				var most := g.reach_limit(joint, foot)
				var over := joint.y - most
				if over > -.9:
					hips.y -= (over + .9) * (over + .9) / 3.6 if over < .9 else over
	for i in 2:
		var foot: Gait.Foot = g.left if i == 0 else g.right
		var joint := hips + pelvis[2] * (Gait.HIP_HALF * foot.side)
		var ahead := Vector3(cos(foot.yaw), .12, sin(foot.yaw))
		var leg := _bend_at(joint, foot.ankle, Gait.THIGH, Gait.SHIN, ahead + l0 * foot.side * .12)
		knee[i] = leg[0]
	waist = hips + pelvis[1] * 9.4
	var chest := _frame(g.yaw + pose.chest.x, pose.chest.y, pose.chest.z)
	chest_f = chest[0]
	chest_u = chest[1]
	chest_l = chest[2]
	shoulders = waist + chest_u * 18.4
	neck = waist + chest_u * 22.4
	head_turn = g.yaw + pose.head.x
	var face := _frame(head_turn, pose.head.y + pose.chest.y * .35, pose.head.z)
	skull = neck + chest_u * 1.6 + face[1] * 9.0 + face[0] * 1.3
	var wide: float = build.shoulder.x
	for i in 2:
		var s := 1. if i == 0 else -1.
		var joint := shoulders + chest_l * (s * (wide - .6)) - chest_u * .4
		var goal := joint + f0 * pose.hands[i].x + Vector3.UP * pose.hands[i].y + l0 * pose.hands[i].z
		var hold_on: float = pinned.x if i == 0 else pinned.y
		if hold_on > 0.:
			goal = goal.lerp(pin[i], hold_on)
		var out: float = pose.elbows[i]
		var pole := (-f0 * .62 - Vector3.UP * .62) * cos(out) + l0 * (s * (.36 + sin(out))) + Vector3.UP * maxf(0., out - 1.) * .7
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
	pts[at] = a + na * wa * size
	pts[at + 1] = a - na * wa * size
	pts[at + 2] = b + nb * wb * size
	pts[at + 3] = b - nb * wb * size
	pts[at + 4] = c + nc * wc * size
	pts[at + 5] = c - nc * wc * size


func _draw_points(dt: float) -> void:
	var g := gait
	var pelvis := _frame(g.yaw + pose.pelvis.x, pose.pelvis.y, pose.pelvis.z)
	var pf := pelvis[0]
	var pl := pelvis[2]
	hip_f = pf
	hip_l = pl
	# Torso.
	_ring(Parts.NECK, on_stage(neck), chest_l, chest_f, build.neck.x, build.neck.y)
	_ring(Parts.SHOULDER, on_stage(shoulders), chest_l, chest_f, build.shoulder.x, build.shoulder.y)
	_ring(Parts.CHEST, on_stage(waist + chest_u * 10.8 + chest_f * .5), chest_l, chest_f, build.chest.x, build.chest.y)
	_ring(Parts.WAIST, on_stage(waist), (chest_l + pl) * .5, (chest_f + pf) * .5, build.waist.x, build.waist.y)
	_ring(Parts.HIP, on_stage(hips + pelvis[1] * 1.5), pl, pf, build.hip.x, build.hip.y)
	# Legs. Whichever is nearer goes over the other.
	var near_left := pl.z * Gait.HIP_HALF > 0. if absf(pl.z) > .12 else g.left.z >= g.right.z
	for i in 2:
		var foot: Gait.Foot = g.left if i == 0 else g.right
		var at := Parts.LEG + (1 if (i == 0) == near_left else 0) * Parts.LEG_SIZE
		var joint := hips + pl * (Gait.HIP_HALF * foot.side)
		_limb(at, on_stage(joint), on_stage(knee[i]), on_stage(foot.ankle), build.thigh, build.knee, build.ankle)
		_foot(at + 6, foot)
	_skirt(dt, pf, pl)
	# Neck and head.
	var n0 := on_stage(neck - chest_u * 1.5)
	var n1 := on_stage(skull - chest_u * 3.)
	var across := (n1 - n0).normalized().orthogonal() * size
	pts[Parts.THROAT] = n1 + across * 1.9
	pts[Parts.THROAT + 1] = n1 - across * 1.9
	pts[Parts.THROAT + 2] = n0 - across * 2.5
	pts[Parts.THROAT + 3] = n0 + across * 2.5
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
	var steps := maxi(1, ceili(dt / .009))
	var h := dt / steps
	for k in Parts.COLS:
		var u: float = (Parts.SIN[k] + 1.) * .5
		var goal := lerpf(lo, hi, u)
		var goal_m := lerpf(lo_m, hi_m, u)
		# Folds answer the wind one after another.
		var air := breeze * (1. + .35 * sin(clock * 5.1 - k * 1.1 + phase_offset))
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
	var out_l := smoothstep(5., 15., hips.x - lift_l.x) if lift_l.x < 1e5 else 0.
	var out_r := smoothstep(5., 15., lift_r.x - hips.x) if lift_r.x > -1e5 else 0.
	# A short coat rides up over the knee. A robe is too long to, so its
	# middle ring goes to the knee instead.
	var robe := smoothstep(13.5, 19., long * .5)
	var clear := lerpf(3.2, 4.0, robe)
	if out_l > 0.:
		_mid_x[0] = lerpf(_mid_x[0], minf(_mid_x[0], lift_l.x - clear), out_l)
	if out_r > 0.:
		_mid_x[Parts.COLS - 1] = lerpf(_mid_x[Parts.COLS - 1], maxf(_mid_x[Parts.COLS - 1], lift_r.x + clear), out_r)
	for k in Parts.COLS:
		var top := pts[Parts.HIP + k]
		var near: float = Parts.COS[k]
		var dx := _mid_x[k] * size - top.x
		var half := long * .5 * size
		var my := top.y + sqrt(maxf(half * half * .1, half * half - dx * dx * .8))
		var u: float = (Parts.SIN[k] + 1.) * .5
		if out_r > 0.:
			my = lerpf(my, lerpf(minf(my, lift_r.y - 4.8 * size), lift_r.y, robe), out_r * smoothstep(.45, 1., u))
		if out_l > 0.:
			my = lerpf(my, lerpf(minf(my, lift_l.y - 4.8 * size), lift_l.y, robe), out_l * smoothstep(.55, 0., u))
		if seat > 0.:
			my = lerpf(my, minf(my, top.y + 5. * size), seat * smoothstep(.75, .3, u))
		pts[Parts.MID + k] = Vector2(_mid_x[k] * size, my + near * .8 * size)
		var ex := _hem_x[k] * size - _mid_x[k] * size
		var hy := my + sqrt(maxf(half * half * .1, half * half - ex * ex * .8))
		if seat > 0.:
			hy = lerpf(hy, minf(hy, top.y + 7. * size), seat * smoothstep(.62, .2, u))
		pts[Parts.HEM + k] = Vector2(_hem_x[k] * size, hy + near * 1.6 * size)


func _face() -> void:
	var yaw := head_turn
	var c := cos(yaw)
	var side := absf(c)
	var pitch := pose.head.y + pose.chest.y * .35
	var turn := (pitch * c) + pose.head.z * -sin(yaw)
	var mid := on_stage(skull) + Vector2(0., pitch * sin(yaw) * 2.) * size
	var k: Vector2 = build.head * size
	for i in Parts.HEAD_SIZE:
		var p := PROFILE[i]
		if c < 0.:
			var q := PROFILE[(Parts.HEAD_SIZE - i) % Parts.HEAD_SIZE]
			p = Vector2(-q.x, q.y)
		p = FRONT[i].lerp(p, side)
		pts[Parts.HEAD + i] = mid + Vector2(p.x * k.x, -p.y * k.y).rotated(turn)
	var hat: Array = build.hat
	if hat.is_empty():
		return
	if bare_head:
		for i in Parts.COLS * 3:
			pts[Parts.HAT + i] = mid
		return
	var face := _frame(yaw, pitch, pose.head.z)
	for r in 3:
		var ring: Array = hat[r]        # ahead, up, half width, half depth, tip
		var c3 := skull + face[0] * float(ring[0]) + face[1] * float(ring[1])
		var tip: float = ring[4]
		var f := face[0] * cos(tip) + face[1] * sin(tip)
		_ring(Parts.HAT + r * Parts.COLS, on_stage(c3), face[2], f, ring[2], ring[3])


func _arm(i: int) -> void:
	var at := Parts.ARM + i * Parts.ARM_SIZE
	var s := 1. if i == 0 else -1.
	var wide: float = build.shoulder.x
	var joint := on_stage(shoulders + chest_l * (s * (wide - 1.8)) - chest_u * 1.6)
	var e := on_stage(elbow[i])
	var w := on_stage(wrist[i])
	var arm: Vector3 = build.arm
	_limb(at, joint, e, w, arm.x, arm.y, arm.z)
	# The sleeve, as far as it goes.
	var sleeve: Vector3 = build.sleeve
	var cuff: float = build.cuff
	if cuff <= 1.:
		var end := joint.lerp(e, cuff)
		_limb(at + Parts.SLEEVE, joint, joint.lerp(end, .55), end, sleeve.x, sleeve.y, sleeve.z)
	else:
		_limb(at + Parts.SLEEVE, joint, e, e.lerp(w, cuff - 1.), sleeve.x, sleeve.y, sleeve.z)
	var bell: float = build.get("bell", 0.)
	if bell > 0.:
		# A wide cuff hangs from the underside of the arm.
		var m := at + Parts.SLEEVE + 4
		var low := smoothstep(-1., 1., (pts[m].y - pts[m + 1].y) / (sleeve.z * size * 1.4))
		var back := (e - w).normalized() * bell * .35
		pts[m] += (Vector2(0., bell) + back) * size * low
		pts[m + 1] += (Vector2(0., bell) + back) * size * (1. - low)
	# The hand carries on from the forearm.
	var c := cos(gait.yaw)
	var flip := 1. if c >= 0. else -1.
	var dir := (w - e).normalized()
	if (w - e).length_squared() < 4.:
		dir = Vector2(flip, 0.)
	dir = dir.rotated(-pose.palms[i] * flip)
	var up := Vector2(dir.y, -dir.x) * flip
	var fingers := _fingers[i]
	for j in Hands.SIZE:
		var q := fingers[Hands.SIZE - 1 - j] if flip > 0. else fingers[j]
		pts[at + Parts.HAND + j] = w + (dir * q.x + up * q.y) * size
	palm_at[i] = w + dir * 5.2 * size + up * .2 * size
	palm_turn[i] = dir.angle()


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


## The arm further from the viewer goes behind the body.
func _depth() -> void:
	if layers.is_empty():
		return
	var l := elbow[0].z + wrist[0].z
	var r := elbow[1].z + wrist[1].z
	var order := 0
	if l - hips.z * 2. < -3.:
		order |= 1
	if r - hips.z * 2. < -3.:
		order |= 2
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


## What a round finds here: "hat", "body" or nothing.
func hit(at: Vector2) -> String:
	if not visible:
		return ""
	if not (build.hat as Array).is_empty() and not bare_head:
		var hat := PackedVector2Array()
		for k in Parts.COLS:
			hat.append(pts[Parts.HAT + 12 + k])
		hat.append(pts[Parts.HAT + 11])
		for k in range(Parts.COLS - 1, -1, -1):
			hat.append(pts[Parts.HAT + k])
		hat.append(pts[Parts.HAT + 6])
		if Geometry2D.is_point_in_polygon(at, hat):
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
	for limb in [Parts.LEG, Parts.LEG + Parts.LEG_SIZE, Parts.ARM, Parts.ARM + Parts.SLEEVE, Parts.ARM + Parts.ARM_SIZE, Parts.ARM + Parts.ARM_SIZE + Parts.SLEEVE]:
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


## Folds on a wrapped hat: they start at the brow and open towards the back.
func hat_folds(at: int) -> void:
	var c := clampf(cos(head_turn) * 1.6, -1., 1.)
	var t := .5 + .5 * c
	var h := Parts.HAT
	if bare_head:
		for i in 6:
			pts[at + i] = pts[Parts.HAT]
		return
	var row := func(ring: int, u: float) -> Vector2:
		# 0 is the back of the head, 1 the front, whichever way it faces.
		var x := (lerpf(1. - u, u, t)) * 5.
		var i := clampi(int(x), 0, 4)
		return pts[h + ring * 6 + i].lerp(pts[h + ring * 6 + i + 1], x - i)
	var apex: Vector2 = row.call(2, .93).lerp(row.call(1, .95), .35)
	pts[at] = apex
	pts[at + 1] = row.call(1, .16).lerp(row.call(0, .16), .45)
	pts[at + 2] = row.call(1, .20).lerp(row.call(0, .20), .12)
	pts[at + 3] = apex
	pts[at + 4] = row.call(0, .42)
	pts[at + 5] = row.call(0, .24)
	if c < 0.:
		# Keep the corners running clockwise.
		for i in [0, 3]:
			var q := pts[at + i + 1]
			pts[at + i + 1] = pts[at + i + 2]
			pts[at + i + 2] = q


## Costume pieces a figure adds for itself.
func _dress_extra(_dt: float) -> void:
	pass
