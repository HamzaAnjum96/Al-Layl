extends "res://src/ink.gd"
## A stray on the warm lid of the left vending machine. It watches the
## street until the first report, then runs along both lids, drops to the
## pavement and sprints along the foot of the wall until it is past the
## widest view. It stays on the plane of the machines and has no hit area.
const SEAT := Vector2(1432., 631.)
## Everything the seated cat can reach, round its seat: a raised head,
## its tail and the rain it shakes off.
const SEATED := Rect2(-80., -90., 160., 112.)
const Sight := preload("res://missions/tokyo/sight.gd")
const RUN := .1
const DROP := .36
const LAND := .72
const GONE := 1.56
# Gallop to the end of the right lid, step off down to the pavement, then
# run flat out. The machines stand from x 1378 to 1509 on stage.
const EDGE := 60.
const HOP := Vector2(90., 132.)
const SPRINT := 445.
const GLASS := 1509.
# The running cat reaches no further than this ahead of its feet on the
# lids, nor behind them along the pavement.
const NOSE := 17.
const TAIL := 24.
const LANTERN := Vector2(1330., 632.)
const INK := Color("0a0b16")
const FAR := Color("1b1f39")
const WARM := Color(1., .7, .46)
const SKY := Color(.55, .66, 1.)
const SODA := Color(.42, .93, 1.)
const EYES := Color(.72, 1., .6)
const RAIL := preload("res://missions/tokyo/viaduct.gd")
const AIRSHIP := preload("res://missions/tokyo/airship.gd")
## While the airship is out from behind the inn it looks up to watch it
## now and then: the first look after the ship sets out, then how often
## and how long, in seconds. Every look ends before the ship goes back.
const SKYWARD := Vector3(19., 19., 6.5)
## Its eye on the stage, and how much of the climb to the airship the head
## takes; the eyes do the rest.
const EYE := Vector2(1423., 615.)
const LIFT := .85
const STORM := preload("res://missions/tokyo/storm.gd")
# Every so often the cat shakes the rain off its head: first shake, then
# the period and length of each, in seconds.
const SHAKE := Vector3(9., 23., .5)
const SHAKE_DROPS := 7
# Now and then it yawns: first yawn, then the period and length of each.
const YAWN := Vector3(17., 41., 1.7)
# The jaw's hinge, and how far it drops at the widest.
const HINGE := Vector2(-7.6, -15.1)
const GAPE := .95
const MOUTH := Color(.5, .16, .24)
const TONGUE := Color(.86, .42, .5)
## When it washes: first, every and for how long. It licks a raised paw,
## then wipes it up over its face to the ear and puts it down.
const GROOM := Vector3(20., 56., 4.2)
## Where the near foreleg meets the chest, and the lengths of the upper
## arm and of the forearm with its paw.
const SHOULDER := Vector2(-5.6, -9.6)
const ARM := Vector2(4.4, 5.8)
## The paw's tip at rest on the lid, and where it is held under the mouth
## to be licked, in the head's own space.
const TOE := Vector2(-8., -.3)
const LICK := Vector2(-9.95, -14.25)
## The wipe's arc in the head's space: over the nose and the brow to the
## root of the near ear.
const WIPE := [Vector2(-10.5, -17.3), Vector2(-7.4, -19.3)]
## After a wash it settles with its tail curled round its paws: from just
## before the wash ends, it sweeps the tail in, holds it, then lets it go,
## in seconds.
const CURL := Vector4(-.3, 1.3, 8.5, 1.6)
## The tail curled round the paws: from its root along the lid in front of
## the hind and fore paws, the tip turned up in front of them.
const CURLED := [
	Vector2(8.2, -1.6), Vector2(7.7, -1.16), Vector2(4.6, -1.22), Vector2(.6, -1.3),
	Vector2(-3.3, -1.12), Vector2(-7.1, -1.05), Vector2(-9.2, -2.75)
]
# Seated in profile, facing the street: one closed outline from the front
# toe up the chest, over the face and both ears, down the back and haunch
# and back along the lid past the hind paw. Points 8 to 20 are the head,
# 15 and 18 the ear tips, 7 and 21 the throat and the nape.
const SITTING := [
	Vector2(-8., 0.), Vector2(-8.2, -.9), Vector2(-7.2, -1.6), Vector2(-6.9, -4.6),
	Vector2(-7., -7.3), Vector2(-7.6, -9.5), Vector2(-7.4, -11.5), Vector2(-6.8, -12.9),
	Vector2(-7.5, -13.8), Vector2(-8.6, -14.4), Vector2(-9.4, -15.1), Vector2(-9.8, -15.9),
	Vector2(-9.5, -16.9), Vector2(-8.7, -17.8), Vector2(-7.9, -18.8), Vector2(-7.6, -22.1),
	Vector2(-5.8, -19.9), Vector2(-5., -20.1), Vector2(-3.9, -21.5), Vector2(-3.1, -19.1),
	Vector2(-2.8, -17.3), Vector2(-2.5, -15.5), Vector2(-1., -13.8), Vector2(1.8, -11.9),
	Vector2(4.6, -9.9), Vector2(7.2, -7.6), Vector2(8.8, -4.7), Vector2(8.9, -1.9),
	Vector2(7.9, 0.), Vector2(2.5, 0.), Vector2(-1.6, 0.), Vector2(-2.8, -.6),
	Vector2(-3.5, -1.8), Vector2(-4.5, -.8), Vector2(-5., 0.)
]
const PIVOT := Vector2(-5.2, -14.6)
# Running, facing the way it goes. The torso as distance along the spine
# from hip to shoulder and height off it; the head about its centre.
const TORSO := [
	Vector2(-.22, .8), Vector2(-.08, 2.8), Vector2(.2, 3.), Vector2(.5, 2.7),
	Vector2(.82, 3.), Vector2(1.02, 2.2), Vector2(1.18, -1.2), Vector2(1.12, -4.4),
	Vector2(.92, -6.), Vector2(.66, -5.6), Vector2(.45, -4.4), Vector2(.26, -3.7),
	Vector2(.1, -4.6), Vector2(-.06, -5.6), Vector2(-.2, -4.), Vector2(-.27, -1.6)
]
const SKULL := [
	Vector2(-3.1, .8), Vector2(-3.3, -1.4), Vector2(-2.6, -2.6), Vector2(-4.4, -4.4),
	Vector2(-1., -3.6), Vector2(.6, -4.), Vector2(-.3, -5.4), Vector2(2., -3.3),
	Vector2(2.9, -2.4), Vector2(3.9, -1.3), Vector2(4.4, -.3), Vector2(4., .7),
	Vector2(3., 1.6), Vector2(1., 2.6), Vector2(-1.6, 2.3), Vector2(-2.8, 1.8)
]
# Gallop keys at phase 0, .25, .5 and .75: extended flight, fore stance,
# gathered flight and hind stance. Joint angles from straight down with
# forward positive: upper bone, lower bone, paw.
const FORE := [
	Vector3(1.05, 1.35, 1.55), Vector3(.15, 0., -.2), Vector3(-.75, -1.1, -2.), Vector3(.2, -1.4, -1.9)
]
const HIND := [
	Vector3(-.55, -1.35, -1.6), Vector3(.6, -.9, .3), Vector3(1.25, .1, .9), Vector3(.5, -.95, -.1)
]
# Over the drop the forelegs reach for the pavement and the hind legs trail.
const REACH := Vector3(.9, .7, .4)
const TRAIL := Vector3(-.3, -1.05, -.55)
const FORE_BONES := Vector3(5., 5.3, 1.6)
const HIND_BONES := Vector3(5.6, 5.9, 3.5)
const FORE_WIDTH := [1.55, .95, .78, .72, .6]
const HIND_WIDTH := [2.3, 1.15, .82, .7, .62]
var startled := INF
var gone := false
var light := Color(.6, .62, .85)
var lamps := Vector4.ONE
var _t := 0.
var _frame := -1
## A redraw skipped while the cat sat out of sight.
var _stale := false


func _ready() -> void:
	position = SEAT


func reset() -> void:
	startled = INF
	gone = false
	_frame = -1
	position = SEAT
	show()
	queue_redraw()


func startle(t: float) -> void:
	if startled == INF:
		startled = t


# The street light at the cat and the lantern and cabinets around it:
# fixtures as the stalls report them, lantern second, cabinets last.
func present(t: float, lamp: Color, fixtures := Vector4.ONE) -> void:
	_t = t
	light = lamp
	lamps = fixtures
	if gone:
		return
	var age := t - startled
	if age >= GONE:
		gone = true
		hide()
		return
	# Sitting, nothing moves faster than a slow tail: twenty frames a second
	# is plenty. Running or shaking off the rain, every frame.
	var frame := floori(t * 20.)
	var due := age >= 0. or frame != _frame or shake(t) >= 0. or cower(t) > 0.
	if due:
		_frame = frame
	# Out of sight, a seated cat waits for its redraw until it is back in
	# view.
	if (due or _stale) and (age >= 0. or Sight.shown(self).intersects(SEATED)):
		_stale = false
		queue_redraw()
	elif due:
		_stale = true


# Where the cat is, from its seat, some time after the report.
static func reach(age: float) -> Vector2:
	if age < RUN:
		return Vector2.ZERO
	if age < DROP:
		var u := (age - RUN) / (DROP - RUN)
		return Vector2(EDGE * u * u * (1.6 - .6 * u), 0.)
	if age < LAND:
		var u := (age - DROP) / (LAND - DROP)
		return Vector2(EDGE + HOP.x * u, -40. * u + (HOP.y + 40.) * u * u)
	return Vector2(EDGE + HOP.x + SPRINT * (age - LAND), HOP.y)


# The cat's feet on stage, for lighting.
func spot(t: float) -> Vector2:
	return SEAT + reach(t - startled)


func _draw() -> void:
	var age := _t - startled
	if age < RUN:
		_seated(clampf(age / RUN, 0., 1.))
		return
	var at := reach(age)
	# The lit glass only reaches the belly while the cat is beside it.
	var glow := clampf(1. - (SEAT.x + at.x - GLASS) / 70., 0., 1.)
	var drop := leap(age)
	var squash := 0.
	if age < DROP:
		draw_colored_polygon(_oval(at + V(0., .4), V(11., 1.3)), Color(0., .02, .05, .38))
	elif age >= LAND:
		squash = 1. - smoothstep(0., .12, age - LAND)
		draw_colored_polygon(_oval(at + V(1., 1.8), V(12., 1.7)), Color(0., .02, .05, .45))
	_running(at, stride(age, drop.x), drop.y, glow, squash)


# Over the drop: how far the legs reach out and how far the nose pitches
# down. The forelegs reach for the ground and the body levels to land.
static func leap(age: float) -> Vector2:
	if age < DROP or age >= LAND:
		return Vector2.ZERO
	var u := (age - DROP) / (LAND - DROP)
	return Vector2(
		smoothstep(0., .35, u) * (1. - .5 * smoothstep(.7, 1., u)),
		.55 * smoothstep(0., .45, u) * (1. - smoothstep(.7, 1., u))
	)


# Light reaching a point on stage: the paper lantern to the left, the sky
# above and the cabinet glass below. Each source is a direction toward
# it, a colour, a strength, the facing over which an edge catches it and
# the heights over which it fades in. The lantern finds the head and
# chest more than the paws, which the lid and the counter shade.
func _lights(at: Vector2, glow: float) -> Array:
	var lantern := SEAT + at - LANTERN
	var warm := lamps.y * .75 * (1. - smoothstep(60., 240., lantern.length()))
	var cabinet := lerpf(lamps.z, lamps.w, smoothstep(1425., 1465., SEAT.x + at.x))
	return [
		[-lantern.normalized(), WARM, warm, .35, .9, Vector2(-2., -15.)],
		[Vector2(.3, -1.).normalized(), SKY, .4 * clampf(light.b, .3, 1.2), .35, .95, Vector2.ZERO],
		[Vector2.DOWN, SODA, .3 * glow * cabinet, .5, .95, Vector2.ZERO],
	]


# How far into a shake the cat is at a time, or -1 when it is still.
## How far it is looking up at the airship at a time, from 0 to 1, before
## anything breaks the look: in bouts while the airship is in sight.
static func skyward(t: float) -> float:
	if not AIRSHIP.in_sight(t):
		return 0.
	var u := fposmod(t - AIRSHIP.LEG.x, AIRSHIP.PERIOD) - SKYWARD.x
	if u < 0.:
		return 0.
	var k := fposmod(u, SKYWARD.y)
	return smoothstep(0., .9, k) * (1. - smoothstep(SKYWARD.z - .9, SKYWARD.z, k))


## How steeply it must look up from its eye to see the airship at a time.
static func elevation(t: float) -> float:
	var at := AIRSHIP.route(t)
	return atan2(EYE.y - at.y, EYE.x - at.x)


static func shake(t: float) -> float:
	var age := fposmod(t - SHAKE.x, SHAKE.y)
	return age if t >= SHAKE.x and age < SHAKE.z else -1.


## How hard the cat cowers at a time, from 0 to 1. Thunder flattens its ears
## and drops it into a crouch with the tail drawn in: fast as the roll
## reaches it, slow to let go. The muffled roll from inside the cloud
## frightens it less.
static func cower(t: float) -> float:
	var fear := 0.
	for k in range(maxi(0, STORM.latest(t - 4.)), STORM.latest(t) + 1):
		var age := t - STORM.strike_time(k) - STORM.delay(k)
		if age >= 0. and age < 3.:
			var strength := .6 if k % 3 == 2 else 1.
			fear = maxf(fear, strength * smoothstep(0., .07, age) * (1. - smoothstep(.6, 2.6, age)))
	return fear


## How wide the cat's jaw is open at a time, from 0 to 1: it opens slowly,
## holds and snaps shut.
static func yawn(t: float) -> float:
	var age := fposmod(t - YAWN.x, YAWN.y)
	if t < YAWN.x or age >= YAWN.z:
		return 0.
	var u := age / YAWN.z
	return smoothstep(0., .35, u) * (1. - smoothstep(.78, .96, u))


## How far through a wash the cat is at a time, from 0 to 1, or -1 when it
## is not washing. It skips a wash that a shake or a yawn would break into.
static func groom(t: float) -> float:
	if t < GROOM.x:
		return -1.
	var age := fposmod(t - GROOM.x, GROOM.y)
	if age >= GROOM.z:
		return -1.
	var start := t - age - .5
	var end := t - age + GROOM.z + .5
	for each: Vector3 in [SHAKE, YAWN]:
		# The first of these to end after the wash starts.
		var k := maxi(floori((start - each.z - each.x) / each.y) + 1, 0)
		if each.x + k * each.y < end:
			return -1.
	return age / GROOM.z


## How far the tail is curled round the paws at a time, from 0 to 1. It
## curls only as it settles after a wash it really had.
static func settle(t: float) -> float:
	if t < GROOM.x:
		return 0.
	var wash := GROOM.x + floorf((t - GROOM.x) / GROOM.y) * GROOM.y
	if groom(wash + GROOM.z * .5) < 0.:
		return 0.
	var age := t - wash - GROOM.z - CURL.x
	var held := CURL.y + CURL.z
	if age < 0. or age >= held + CURL.w:
		return 0.
	return smoothstep(0., CURL.y, age) * (1. - smoothstep(held, held + CURL.w, age))


## A tail point swung about the root from where it hangs to where it lies
## curled, so the tail sweeps forward and up rather than cutting across.
static func _sweep(hang: Vector2, curl: Vector2, curl_amount: float, roots: Array) -> Vector2:
	var from: Vector2 = hang - roots[0]
	var to: Vector2 = curl - roots[1]
	var turn := wrapf(to.angle() - from.angle(), -PI, PI)
	var root: Vector2 = (roots[0] as Vector2).lerp(roots[1], curl_amount)
	return root + Vector2.from_angle(from.angle() + turn * curl_amount) * lerpf(from.length(), to.length(), curl_amount)


## The near foreleg reaching from the shoulder to the paw's tip, as one
## outline: the elbow bends down and forward, the way a cat's does.
static func foreleg(shoulder: Vector2, tip: Vector2) -> PackedVector2Array:
	var reach := tip - shoulder
	var d := clampf(reach.length(), absf(ARM.x - ARM.y) + .05, ARM.x + ARM.y - .05)
	var bend := acos(clampf((ARM.x * ARM.x + d * d - ARM.y * ARM.y) / (2. * ARM.x * d), -1., 1.))
	var along := reach.normalized()
	var one := shoulder + along.rotated(bend) * ARM.x
	var other := shoulder + along.rotated(-bend) * ARM.x
	var elbow := one if one.y > other.y else other
	var paw := elbow + (tip - elbow).normalized() * ARM.y
	return _union(_limb(shoulder, elbow, 1.25, .95), _limb(elbow, paw, .86, .8))


# A tapered capsule between two points.
static func _limb(a: Vector2, b: Vector2, from: float, to: float) -> PackedVector2Array:
	var dir := (b - a).normalized()
	var shape := PackedVector2Array()
	for k in 9:
		shape.append(b + dir.rotated(-PI * .5 + PI * k / 8.) * to)
	for k in 9:
		shape.append(a + dir.rotated(PI * .5 + PI * k / 8.) * from)
	return shape


# A point of the lower jaw dropped open about the hinge.
static func _jaw(v: Vector2, open: float) -> Vector2:
	return HINGE + (v - HINGE).rotated(-GAPE * open)


# The seated silhouette at a time, startled into a crouch from 0 to 1:
# the closed body and tail outlines and how the head is carried.
func sitting(t: float, crouch := 0.) -> Dictionary:
	var breath := 1. + .02 * sin(t * 2.7)
	# Now and then the head lifts to follow something on the street, and it
	# lifts to watch every train go over the viaduct.
	var cycle := fposmod(t, 11.9)
	var look := smoothstep(4.6, 5.3, cycle) * (1. - smoothstep(6.4, 7.1, cycle))
	var train := fposmod(t, RAIL.PERIOD)
	var passing := smoothstep(.25, .75, train) * (1. - smoothstep(2.3, 3., train))
	look = maxf(look, passing)
	# Thunder drops it low with its ears pinned until the roll has passed.
	var fear := cower(t) * (1. - crouch)
	crouch = maxf(crouch, .62 * fear)
	# A quick shiver of the head, fastest in the middle, ears flattened.
	var wet := shake(t)
	var shiver := 0.
	var flat := fear
	if wet >= 0.:
		flat = maxf(flat, sin(PI * wet / SHAKE.z) * (1. - crouch))
		shiver = .3 * flat * sin(wet * TAU * 8.5)
	# A yawn tips the head back and drops the jaw. A wet or frightened cat
	# doesn't yawn.
	var gape := yawn(t) * (1. - fear) * (1. - crouch) * (1. if wet < 0. else 0.)
	# Now and then it washes: a paw comes up under the mouth for a few
	# licks, wipes up over the face to the ear and goes back down. The head
	# bows to meet it and the street goes unwatched. A fright drops the paw.
	var wash := groom(t)
	var raise := 0.
	var licks := 0.
	var wipe := 0.
	if wash >= 0.:
		raise = smoothstep(0., .12, wash) * (1. - smoothstep(.86, 1., wash)) * (1. - fear) * (1. - crouch)
		licks = sin(TAU * 3. * clampf((wash - .12) / .43, 0., 1.))
		wipe = sin(PI * clampf((wash - .55) / .31, 0., 1.))
	look *= 1. - raise
	# While the airship is out it looks up to watch it now and then, the head
	# lifted toward it, until a train takes its eye. A wash, a yawn, a shake
	# or a fright breaks the look.
	var sky := skyward(t) * (1. - passing) * (1. - raise) * (1. - gape) * (1. - flat) * (1. - crouch)
	var nod := (
		maxf(.15 * look, sky * LIFT * elevation(t)) + .03 * sin(t * 2.7 + .6) - .14 * crouch + shiver + .2 * gape
		- raise * (.2 + .05 * licks + .16 * wipe)
	)
	var flick := maxf(1. - smoothstep(0., .14, fposmod(t, 4.3)), flat)
	var outline := []
	for i in SITTING.size():
		var v: Vector2 = SITTING[i]
		if i >= 8 and i <= 10:
			v = _jaw(v, gape * (.25 if i == 8 else 1.))
		if i == 15:
			v += Vector2(.5 * flick + 1.3 * crouch + .9 * flat, .7 * flick + 1.5 * crouch + 1.2 * flat)
		elif i == 18:
			v += Vector2(.7 * crouch + 1.2 * flat, 1.2 * crouch + 1.6 * flat)
		var weight := 1. if i >= 8 and i <= 20 else (.5 if i == 7 or i == 21 else 0.)
		outline.append(_posed(v, weight, nod, crouch, breath))
	# The tail hangs over the front of the lid, in front of the lit glass,
	# and swings slowly with a lazy flick at the tip. A frightened cat draws
	# it in against the lid and holds it still.
	var calm := 1. - fear
	var sway := sin(t * 1.9) * calm
	var tip := sin(t * 4.6 + 1.) * calm
	var hang := 1. - .5 * fear
	var hanging := [
		V(7.2, -1.8), V(8.6, -.3), V(8.8 - .4 * fear, 2.4 * hang),
		V(8.3 + .3 * sway - .9 * fear, 5.9 * hang),
		V(7.8 + .9 * sway - 1.6 * fear, 9.4 * hang),
		V(7.6 + 1.5 * sway + .3 * tip - 2.2 * fear, 12.5 * hang),
		V(8.6 + 1.8 * sway + .7 * tip - 3.4 * fear, 14.3 * hang)
	]
	# As it settles after a wash it sweeps the tail forward off the edge and
	# lays it round its paws, the tip twitching now and then, and later
	# lets it slide back over. Curled up, it stays curled through a fright.
	var curl := settle(t)
	var path := hanging
	if curl > 0.:
		var twitch := pow(maxf(0., sin(t * 2.3 + .4)), 6.)
		var curled: Array = CURLED.duplicate()
		curled[6] = curled[6] + V(.2, -.5) * twitch
		var roots := [hanging[0], curled[0]]
		path = []
		for i in hanging.size():
			path.append(_sweep(hanging[i], curled[i], curl, roots))
	var tail := _ribbon(_spline(path, false), 1.2, .8)
	# The open mouth between the jaws, from under the nose to the hinge and
	# out along the dropped lower lip.
	var mouth := PackedVector2Array()
	if gape > 0.:
		for v in [V(-9.75, -15.75), V(-8.6, -15.45), HINGE, _jaw(V(-8.6, -15.1), gape), _jaw(V(-9.5, -15.15), gape)]:
			mouth.append(_posed(v, 1., nod, crouch, breath))
	# The paw's tip, from its rest on the lid to under the mouth and along
	# the wipe, carried with the bowed head.
	var paw := PackedVector2Array()
	var tongue := 0.
	if raise > .02:
		var held: Vector2 = LICK + Vector2(0., .2 * licks)
		var u := wipe
		held = held * (1. - u) * (1. - u) + WIPE[0] * 2. * (1. - u) * u + WIPE[1] * u * u
		var rest := _posed(TOE, 0., nod, crouch, breath)
		var toe := rest.lerp(_posed(held, 1., nod, crouch, breath), raise)
		paw = foreleg(_posed(SHOULDER, 0., nod, crouch, breath), toe)
		# The tongue flicks out to the paw on each lick.
		if wash > .12 and wash < .55:
			tongue = raise * smoothstep(.2, .7, licks)
	return {
		"body": _spline(outline, true), "tail": tail, "nod": nod, "breath": breath, "flick": flick,
		"shiver": flat, "fear": fear, "crouch": crouch, "gape": gape, "mouth": mouth,
		"wash": raise, "paw": paw, "tongue": tongue, "curl": curl, "root": path[0], "sky": sky
	}


# The drops a shake flings from the crown and ears, in the cat's space:
# each a tail and a head, until it falls past the lid.
func flung(t: float, nod: float, breath: float) -> Array:
	var drops := []
	var wet := shake(t)
	if wet < 0.:
		return drops
	for i in SHAKE_DROPS:
		var age := wet - (.08 + .045 * i)
		if age < 0.:
			continue
		var spread := fposmod(i * .618, 1.)
		# Off the face and crown only: nothing falls back across the body.
		var dir := Vector2.UP.rotated(-1.5 + .17 * i + .1 * sin(i * 7.1))
		var from := _posed(PIVOT + V(-1.6, -2.4) + dir * 4.6, 1., nod, 0., breath)
		var speed := dir * (34. + 16. * spread) + V(-10., 0.)
		var head := from + speed * age + V(0., 450. * age * age)
		if head.y > .5:
			continue
		var tail := head - (speed + V(0., 900. * age)) * .014
		drops.append([tail, head])
	return drops


func _seated(crouch: float) -> void:
	var lights := _lights(Vector2.ZERO, 1.)
	var pose := sitting(_t, crouch)
	# Thunder may have dropped it lower than the startle has.
	crouch = pose.crouch
	var nod: float = pose.nod
	var breath: float = pose.breath
	var flick: float = pose.flick
	# Contact shadow on the bright lid.
	draw_colored_polygon(_oval(Vector2(.5, .4), Vector2(10., 1.5)), Color(0., .02, .05, .42))
	# Curled round the paws, the tail lies in front of them.
	var wrapped: bool = pose.curl > .5
	if not wrapped:
		draw_colored_polygon(pose.tail, INK)
	draw_colored_polygon(pose.body, INK)
	# Against the glass the tail needs no help; the lantern finds its root.
	if not wrapped:
		_rim(pose.tail, [lights[0]], [pose.body], 0., .34)
	# No rim light across an open mouth.
	var mouth: PackedVector2Array = pose.mouth
	var gap: Array = [] if mouth.is_empty() else Geometry2D.offset_polygon(mouth, .4)
	_rim(pose.body, lights, gap)
	if wrapped:
		# Its root stays in the haunch's shadow, and the light along it is
		# softer than on the outline.
		draw_colored_polygon(pose.tail, INK)
		var soft := []
		for source in lights:
			var each: Array = source.duplicate()
			each[2] = each[2] * .7
			soft.append(each)
		_rim(pose.tail, soft, [_oval(pose.root, Vector2(1.7, 1.7))], 0., .3)
	var warm: float = lights[0][2]
	var cabinet: float = lights[2][2]
	# Lantern light through the near ear, eyeshine and whiskers.
	var ear := PackedVector2Array()
	for v in [V(-7.6, -19.3), V(-7.4 + .4 * flick, -21.2 + .6 * flick), V(-6.4, -19.9)]:
		ear.append(_posed(v + V(1.3, 1.5) * crouch, 1., nod, crouch, breath))
	draw_colored_polygon(ear, Color(1., .5, .36, .3 * warm))
	var gape: float = pose.gape
	if gape > .05:
		# The open mouth, the tongue along the lower jaw and a fang at the
		# front of each jaw, lit faintly by the lantern and the glass.
		var lit := .35 + .65 * maxf(warm, cabinet)
		var shown := minf(1., gape * 2.5)
		draw_colored_polygon(mouth, Color(MOUTH * lit, shown))
		var tongue := PackedVector2Array()
		for v in [V(-9.25, -15.25), V(-7.9, -15.2), V(-8.2, -14.95), V(-9.2, -15.)]:
			tongue.append(_posed(_jaw(v, gape), 1., nod, crouch, breath))
		draw_colored_polygon(tongue, Color(TONGUE * lit, shown))
		var tooth := Color(.92, .93, 1., shown * (.45 + .5 * lit))
		draw_colored_polygon(PackedVector2Array([
			_posed(V(-9.7, -15.72), 1., nod, crouch, breath),
			_posed(V(-9.35, -15.64), 1., nod, crouch, breath),
			_posed(V(-9.55, -15.22), 1., nod, crouch, breath)
		]), tooth)
		draw_colored_polygon(PackedVector2Array([
			_posed(_jaw(V(-9.45, -15.17), gape), 1., nod, crouch, breath),
			_posed(_jaw(V(-9.1, -15.15), gape), 1., nod, crouch, breath),
			_posed(_jaw(V(-9.3, -15.58), gape), 1., nod, crouch, breath)
		]), tooth)
	var eye := _posed(V(-8.1, -16.9), 1., nod, crouch, breath)
	var shine := .4 + .55 * maxf(warm, cabinet)
	var shiver: float = pose.shiver
	# The eyes screw shut at the height of a yawn.
	if fposmod(_t + 1.3, 5.7) > .13 and shiver < .3 and gape < .55:
		draw_colored_polygon(PackedVector2Array([
			eye + V(-.75, .1), eye + V(0., -.32), eye + V(.68, -.05), eye + V(0., .33)
		]), Color(EYES, shine))
		draw_circle(eye + V(-.2, -.06), .22, Color(1., 1., .92, shine))
	var muzzle := _posed(V(-9.4, -15.3), 1., nod, crouch, breath)
	for end in [V(-3.9, -.8), V(-4.2, .2), V(-3.6, 1.3)]:
		draw_line(muzzle, muzzle + end, Color(1., .86, .7, .22 + .3 * warm), .3, true)
	# A paw raised to wash, in front of the chest and the face, lit on its
	# own edge; the tongue meets it on each lick.
	var paw: PackedVector2Array = pose.paw
	if paw.size() > 2:
		draw_colored_polygon(paw, INK)
		_rim(paw, lights, [], 0., .38)
		var tongue: float = pose.tongue
		if tongue > .02:
			var lick := _posed(V(-10.05, -14.75), 1., nod, crouch, breath)
			var lit := .35 + .65 * maxf(warm, cabinet)
			draw_colored_polygon(_oval(lick, Vector2(.42, .2)), Color(TONGUE * lit, tongue))
	# Shaken drops catch the lantern on one side and the sky on the other.
	if crouch == 0.:
		var drop := SKY.lerp(WARM, .55 * warm)
		for each in flung(_t, nod, breath):
			draw_line(each[0], each[1], Color(drop, .55), .5, true)
			draw_circle(each[1], .36, Color(drop.lightened(.5), .8))


# A seated outline point moved with the head and the crouch.
func _posed(v: Vector2, weight: float, nod: float, crouch: float, breath: float) -> Vector2:
	if weight > 0.:
		v = PIVOT + (v - PIVOT).rotated(nod * weight) + Vector2(0., .8 * crouch * weight)
	return Vector2(v.x * (1. + .05 * crouch), v.y * breath * (1. - .1 * crouch))


# The running silhouette some time after the report, about the feet and
# facing the run. The spine stretches and gathers through the gallop and
# reaches out over the drop. Legs are lists of bones, round joints and
# their radii; the far pair runs a beat behind.
func stride(age: float, stretch := 0.) -> Dictionary:
	var phase := fposmod(age * (2.4 if age < LAND else 3.), 1.)
	var wave := cos(TAU * phase)
	var length := lerpf(13. + 1.8 * wave, 15.8, stretch)
	var arch := lerpf(.9 - 1.5 * wave, -.4, stretch)
	var bob := .8 * cos(2. * TAU * phase) * (1. - stretch)
	var hip := Vector2(-length * .5, -14. - bob)
	var shoulder := Vector2(length * .5, -14.5 - bob)
	var spine := func(s: float, h: float) -> Vector2:
		var along := shoulder - hip
		return hip + along * s + Vector2(along.y, -along.x).normalized() * (arch * sin(PI * s) + h)
	var torso := []
	for v in TORSO:
		torso.append(spine.call(v.x, v.y))
	var head := shoulder + Vector2(4.4, -1.6 + .5 * bob)
	var outline := []
	for v in SKULL:
		outline.append(head + v)
	# The tail streams behind, waving with the stride. Over the drop it sinks
	# against the pitch of the body so it does not stand up like a mast.
	var root: Vector2 = spine.call(-.16, 1.6)
	var path := []
	for k in 5:
		var swing: float = [0., .3, .5, 1., 1.4][k] * sin(TAU * phase - .9 * k)
		var bend: Vector2 = [V(0, 0), V(-3.4, -.9), V(-6.8, -2.2), V(-9.8, -4.), V(-11.9, -6.2)][k]
		path.append(root + bend + Vector2(0., swing + .6 * k * stretch))
	var fore_root: Vector2 = spine.call(.9, -2.6)
	var hind_root: Vector2 = spine.call(.02, -1.6)
	var legs := []
	for lag: float in [.07, 0.]:
		var shift := Vector2(.5, -.3) * lag / .07
		legs.append(_bones(fore_root + shift, _cycle(FORE, phase + lag).lerp(REACH, stretch),
			FORE_BONES, FORE_WIDTH, 1.2, .8))
		legs.append(_bones(hind_root + shift, _cycle(HIND, phase + lag).lerp(TRAIL, stretch),
			HIND_BONES, HIND_WIDTH, 1.4, 1.3))
	return {
		"body": _spline(torso, true), "skull": _spline(outline, true), "head": head,
		"neck": PackedVector2Array([spine.call(.78, 2.2), head + V(-2.4, -1.9), head + V(.6, 2.2),
			spine.call(1.1, -2.6)]),
		"tail": _ribbon(_spline(path, false), 1.55, 1.), "far": legs.slice(0, 2), "near": legs.slice(2)
	}


func _running(at: Vector2, pose: Dictionary, tilt: float, glow: float, squash := 0.) -> void:
	# Drawn about the feet so the body can pitch and land.
	var lights := _lights(at, glow)
	draw_set_transform(at, tilt, Vector2(1. + .12 * squash, 1. - .26 * squash))
	# Far legs a shade off the ink so they part from the near.
	for leg in pose.far:
		_paint(leg, FAR)
	for part in [pose.tail, pose.body, pose.neck, pose.skull]:
		draw_colored_polygon(part, INK)
	var bones := []
	for leg in pose.near:
		_paint(leg, INK)
		bones.append_array(leg[0])
	var hull := _union(_union(pose.body, pose.neck), pose.skull)
	_rim(pose.tail, lights, [hull], tilt)
	_rim(hull, lights, bones, tilt)
	var eye: Vector2 = pose.head + V(1.5, -.8)
	draw_circle(eye, .42, Color(EYES, .35 + .4 * maxf(lights[0][2], lights[2][2])))
	draw_set_transform(Vector2.ZERO)


# Periodic Catmull-Rom through the four gallop keys.
static func _cycle(keys: Array, phase: float) -> Vector3:
	var x := fposmod(phase, 1.) * 4.
	var i := floori(x)
	var u := x - i
	var p0: Vector3 = keys[(i + 3) % 4]
	var p1: Vector3 = keys[i % 4]
	var p2: Vector3 = keys[(i + 1) % 4]
	var p3: Vector3 = keys[(i + 2) % 4]
	return .5 * (2. * p1 + (p2 - p0) * u + (2. * p0 - 5. * p1 + 4. * p2 - p3) * u * u
		+ (3. * p1 - p0 - 3. * p2 + p3) * u * u * u)


# A leg as tapered bones from the shoulder or hip, each closed by a round
# joint, ending in a paw turned forward: the bones, the joints past the
# root and their radii.
static func _bones(root: Vector2, angles: Vector3, lengths: Vector3, widths: Array, turn: float, toe: float) -> Array:
	var joints := PackedVector2Array([root])
	var at := root
	for j in 3:
		at += Vector2(sin(angles[j]), cos(angles[j])) * lengths[j]
		joints.append(at)
	joints.append(at + Vector2(sin(angles.z + turn), cos(angles.z + turn)) * toe)
	var pieces := []
	for j in joints.size() - 1:
		var a := joints[j]
		var b := joints[j + 1]
		var side := (b - a).orthogonal().normalized()
		var r0: float = widths[j]
		var r1: float = widths[j + 1]
		pieces.append(PackedVector2Array([a + side * r0, b + side * r1, b - side * r1, a - side * r0]))
	return [pieces, joints.slice(1), widths.slice(1)]


func _paint(leg: Array, color: Color) -> void:
	for piece in leg[0]:
		draw_colored_polygon(piece, color)
	for j in leg[1].size():
		draw_circle(leg[1][j], leg[2][j], color)


# The colour an edge facing this way, at this height, takes from the sources.
static func _tint(facing: Vector2, lights: Array, height := 0.) -> Color:
	var sum := Vector3.ZERO
	var weight := 0.
	for source in lights:
		var w: float = smoothstep(source[3], source[4], facing.dot(source[0])) * source[2]
		var fade: Vector2 = source[5]
		if fade != Vector2.ZERO:
			w *= smoothstep(fade.x, fade.y, height)
		var c: Color = source[1]
		sum += Vector3(c.r, c.g, c.b) * w
		weight += w
	if weight < .001:
		return Color(0., 0., 0., 0.)
	return Color(sum.x / weight, sum.y / weight, sum.z / weight, minf(weight, 1.))


# Light a silhouette's edge from inside by how each point faces each
# source. Points under another shape stay dark.
func _rim(shape: PackedVector2Array, lights: Array, masks: Array = [], tilt := 0., width := .42) -> void:
	var count := shape.size()
	if count < 3:
		return
	var turn := signf(_area(shape))
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in count + 1:
		var k := i % count
		# Average the facing over a few points so ear tips and toes do not
		# throw the inset line into spikes.
		var span := shape[(k + 2) % count] - shape[(k + count - 2) % count]
		span += 2. * (shape[(k + 1) % count] - shape[(k + count - 1) % count])
		var normal := Vector2(span.y, -span.x).normalized() * turn
		var tint := _tint(normal.rotated(tilt), lights, shape[k].y)
		if tint.a > 0.:
			for mask in masks:
				if Geometry2D.is_point_in_polygon(shape[k], mask):
					tint.a = 0.
					break
		points.append(shape[k] - normal * width * .6)
		colors.append(tint)
	draw_polyline_colors(points, colors, width, true)


static func _area(shape: PackedVector2Array) -> float:
	var sum := 0.
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		sum += a.x * b.y - b.x * a.y
	return sum * .5


# The outline of two overlapping shapes.
static func _union(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	var best := a
	var size := 0.
	for shape in Geometry2D.merge_polygons(a, b):
		var area := absf(_area(shape))
		if area > size:
			size = area
			best = shape
	return best


# Centripetal Catmull-Rom through the points, so tight ears and toes
# neither loop nor cusp.
static func _spline(points: Array, closed: bool, steps := 4) -> PackedVector2Array:
	var out := PackedVector2Array()
	var count := points.size()
	for i in count if closed else count - 1:
		var p1: Vector2 = points[i]
		var p2: Vector2 = points[(i + 1) % count]
		var p0: Vector2 = points[(i + count - 1) % count] if closed or i > 0 else p1 * 2. - p2
		var p3: Vector2 = points[(i + 2) % count] if closed or i + 2 < count else p2 * 2. - p1
		var t1 := sqrt(maxf(p0.distance_to(p1), .0001))
		var t2 := t1 + sqrt(maxf(p1.distance_to(p2), .0001))
		var t3 := t2 + sqrt(maxf(p2.distance_to(p3), .0001))
		for s in steps:
			var t := lerpf(t1, t2, float(s) / steps)
			var a1 := p0 * ((t1 - t) / t1) + p1 * (t / t1)
			var a2 := p1 * ((t2 - t) / (t2 - t1)) + p2 * ((t - t1) / (t2 - t1))
			var a3 := p2 * ((t3 - t) / (t3 - t2)) + p3 * ((t - t2) / (t3 - t2))
			var b1 := a1 * ((t2 - t) / t2) + a2 * (t / t2)
			var b2 := a2 * ((t3 - t) / (t3 - t1)) + a3 * ((t - t1) / (t3 - t1))
			out.append(b1 * ((t2 - t) / (t2 - t1)) + b2 * ((t - t1) / (t2 - t1)))
	if not closed:
		out.append(points[count - 1])
	return out


# A tapered stroke along a path with a round end, as one outline.
static func _ribbon(path: PackedVector2Array, root: float, tip: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var count := path.size()
	for i in count:
		var span := path[mini(i + 1, count - 1)] - path[maxi(i - 1, 0)]
		var side := span.orthogonal().normalized() * lerpf(root, tip, float(i) / (count - 1))
		left.append(path[i] + side)
		right.append(path[i] - side)
	var end := path[count - 1]
	var ahead := (path[count - 1] - path[count - 2]).normalized()
	for k in range(1, 6):
		var angle := PI * k / 6.
		left.append(end + (ahead.orthogonal() * cos(angle) + ahead * sin(angle)) * tip)
	right.reverse()
	left.append_array(right)
	return left


func _oval(center: Vector2, radius: Vector2) -> PackedVector2Array:
	var shape := PackedVector2Array()
	for i in 16:
		shape.append(center + Vector2(cos(i * TAU / 16.), sin(i * TAU / 16.)) * radius)
	return shape
