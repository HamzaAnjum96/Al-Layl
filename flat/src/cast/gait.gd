extends RefCounted
## Feet that stay where they're put.
##
## A walker's planted foot never slides: the body travels over it, rolling
## from heel to toe. Everything here is in body units, where a person stands
## 100 tall. X runs right across the stage, Y up, Z towards the viewer.

const THIGH := 24.6
const SHIN := 24.6
const LEG := THIGH + SHIN
const HIP := 53.0           # hip joints above the floor when standing easy
const HIP_HALF := 4.5
const ANKLE := 3.6
const HEEL := -2.8          # sole points along the foot, from the ankle
const BALL := 6.2
const TOE := 10.8
const KNEE_DOWN := -32.     # where the feet go for a knee on the ground
const KNEE_UP := 19.
const BRISK := 80.          # 1.4 m/s for a person 1.75 m tall


class Foot:
	var side := 1.          # 1 is the left foot, -1 the right
	var x := 0.             # where the flat sole's ankle stands
	var z := 0.
	var ground := 0.        # height of whatever it stands on
	var yaw := 0.
	var pitch := 0.         # toe up is positive
	var planted := true
	var t := 1.             # progress through a step
	var from := Vector3.ZERO
	var from_yaw := 0.
	var from_pitch := 0.
	var from_height := 0.
	var span := .36         # seconds a placed step takes
	var goal := Vector3.ZERO
	var goal_yaw := 0.
	var ankle := Vector3.ZERO
	var hop := 0.
	var load := .5          # share of the weight
	var toes := 0.          # 1 keeps the toes flat while the heel is up


var x := 0.                 # the body's place along the stage
var base := 0.              # height of the floor under the body
var plane := 0.             # height of the floor at x = 0
var slope := 0.             # how much it rises along the stage
var v := 0.                 # speed along the stage, signed
var pace := 0.              # speed asked for, signed
var pull := 170.            # how hard it speeds up and slows down
var phase := 0.             # the left foot lands at 0, the right at .5
var yaw := 0.               # 0 faces right, half a turn faces left
var walking := false
var haste := 0.             # 0 asks for a walk, 1 for a run
var run := 0.               # how far into a run they are
var left := Foot.new()
var right := Foot.new()
var stance := 4.2           # half the distance between standing feet
var stagger := 2.6          # how far the left foot stands ahead, negative for the right
var trail := 0.             # both feet this far behind the body, to lean on something
var brace := 0.             # 1 pushes: the feet keep their stance and shuffle after the body
var toe_out := .16
var kneel := 0.             # 1 goes down on one knee
var rear := -1.             # which one: 1 the left, -1 the right
var rooted := false         # seated or braced: the feet stay where they are
var treads: Array = []      # stairs, as (left, right, height) in body units
var climbing := false
var landed := 0             # counts footfalls, for sound
var landed_at := 0.
var hip_drop := 0.
var step_length := 42.

var _cadence := 1.9
var _duty := .6
var _tread := -1
var _rolling := false


func _init() -> void:
	right.side = -1.


## Height of the floor anywhere along it.
func level(at: float) -> float:
	return plane + at * slope


## Puts both feet down where the body stands.
func settle(at: float, facing: float) -> void:
	x = at
	base = level(at)
	yaw = facing
	v = 0.
	pace = 0.
	walking = false
	_rolling = false
	# Every night starts on the same foot.
	phase = 0.
	haste = 0.
	run = 0.
	kneel = 0.
	rear = -1.
	climbing = false
	landed = 0
	landed_at = 0.
	hip_drop = 0.
	step_length = 42.
	_cadence = 1.9
	_duty = .6
	_tread = -1
	for foot in [left, right]:
		foot.hop = 0.
		foot.toes = 0.
		foot.load = .5
		var home := _home(foot)
		foot.x = home.x
		foot.z = home.z
		foot.yaw = facing + foot.side * -toe_out
		foot.ground = home.y
		foot.planted = true
		foot.pitch = 0.
		foot.hop = 0.
		foot.t = 1.
		_solve(foot)


func _home(foot: Foot) -> Vector3:
	# The body's weight falls through the middle of the foot, not the heel.
	var fwd := stagger * foot.side - 3.1 - trail
	if kneel > 0.:
		fwd = lerpf(fwd, KNEE_DOWN if foot.side == rear else KNEE_UP, kneel)
	var at := x + cos(yaw) * fwd + sin(yaw) * foot.side * stance
	return Vector3(at, level(at), sin(yaw) * fwd - cos(yaw) * foot.side * stance)


func advance(dt: float) -> void:
	v = move_toward(v, pace, pull * dt)
	run = move_toward(run, haste, 3.6 * dt)
	if climbing:
		_climb(dt)
	elif walking:
		_walk(dt)
	else:
		if absf(pace) > 4. and brace < .5:
			_set_off()
			_walk(dt)
		else:
			x += v * dt
			_stand(dt)
	if not climbing:
		base = move_toward(base, level(x), 12. * dt)
	for foot in [left, right]:
		_solve(foot)


## Which foot leads off: whichever is behind.
func _set_off() -> void:
	walking = true
	if _rolling:
		# Off the stairs the next step follows from the last one.
		_rolling = false
		return
	var d := signf(pace)
	var trail := left if (left.x - right.x) * d < 0. else right
	if not left.planted:
		trail = left
	elif not right.planted:
		trail = right
	phase = fposmod(_duty_at(maxf(absf(v), maxf(absf(pace) * .5, 34.))) - (0. if trail == left else .5) + .0005, 1.)
	# A foot already in the air carries on from there.
	if not trail.planted:
		_lift(trail)
		trail.from_height = trail.hop


func _duty_at(speed: float) -> float:
	return lerpf(lerpf(.66, .59, clampf(speed / BRISK, 0., 1.)), .37, run)


func _walk(dt: float) -> void:
	var speed := absf(v)
	var asked := maxf(speed, maxf(absf(pace) * .5, 34.))
	step_length = 39. * sqrt(asked / BRISK) * lerpf(1., 1.12, run)
	_cadence = asked / maxf(step_length, 1.)
	_duty = _duty_at(asked)
	x += v * dt
	phase = fposmod(phase + dt * _cadence * .5, 1.)
	var cycle := 2. / _cadence
	for foot in [left, right]:
		var f := fposmod(phase + (0. if foot.side > 0. else .5), 1.)
		# A change of pace moves the moment a foot should land. One in the air
		# finishes its swing before it takes any weight.
		if f < _duty and (foot.planted or foot.t > .97):
			if not foot.planted:
				_land(foot)
			var q := f / _duty
			var strike := lerpf(.33, .10, run) * minf(1., speed / BRISK)
			var push := lerpf(.86, 1.02, run) * smoothstep(0., 60., speed)
			foot.pitch = strike * (1. - smoothstep(0., .17, q)) - push * pow(smoothstep(.50, 1.06, q), 1.35)
			foot.t = 1.
			foot.hop = 0.
			foot.load = smoothstep(0., .16, q) * (1. - smoothstep(.84, 1., q))
		else:
			if foot.planted:
				_lift(foot)
			var u := clampf((f - _duty) / (1. - _duty) if f >= _duty else 1., foot.t, foot.t + 4. * dt)
			var left_over := (1. - u) * (1. - _duty) * cycle
			var reach := v * _duty * cycle * .5
			foot.goal = Vector3(
				x + v * left_over + reach - clampf(v / 20., -1., 1.) * 2.2 + sin(yaw) * foot.side * 2.4, 0.,
				-cos(yaw) * foot.side * lerpf(2.4, 1.2, run)
			)
			foot.goal_yaw = yaw - foot.side * .07
			# The last step of a walk goes straight to where they'll stand.
			var last := 1. - smoothstep(4., 30., maxf(speed, absf(pace)))
			if last > 0.:
				foot.goal = foot.goal.lerp(_home(foot), last)
				foot.goal_yaw = lerp_angle(foot.goal_yaw, yaw - foot.side * toe_out, last)
			foot.goal.y = level(foot.goal.x)
			_swing(foot, u)
			foot.load = 0.
	if absf(pace) < 1. and speed < 26.:
		# Close the last step rather than stop with one foot in the air.
		if left.planted and right.planted:
			walking = false


func _lift(foot: Foot) -> void:
	foot.planted = false
	foot.from = Vector3(foot.x, foot.ground, foot.z)
	foot.from_yaw = foot.yaw
	foot.from_pitch = foot.pitch
	foot.from_height = 0.
	foot.t = 0.


func _land(foot: Foot) -> void:
	foot.planted = true
	foot.x = foot.goal.x
	foot.z = foot.goal.z
	foot.ground = foot.goal.y
	foot.yaw = foot.goal_yaw
	foot.hop = 0.
	foot.t = 1.
	landed += 1
	landed_at = foot.x


## A swinging foot. It leaves off the toe, folds up behind, passes low and
## reaches out toe up.
func _swing(foot: Foot, u: float) -> void:
	foot.t = u
	var go := _ease(u)
	foot.x = lerpf(foot.from.x, foot.goal.x, go)
	foot.z = lerpf(foot.from.z, foot.goal.z, go)
	foot.ground = lerpf(foot.from.y, foot.goal.y, go)
	foot.yaw = lerp_angle(foot.from_yaw, foot.goal_yaw, smoothstep(.1, .9, u))
	var brisk := minf(1., absf(v) / BRISK)
	var kick := lerpf(1.04, 1.55, run) * brisk
	var reach := lerpf(.33, .10, run) * brisk
	var back := lerpf(foot.from_pitch, -kick, smoothstep(0., .3, u))
	foot.pitch = lerpf(back, reach, smoothstep(.26, .86, u))
	var low := sin(PI * u)
	foot.hop = (1.5 * low * low + .6 * low) * (1. - run) + run * 17. * pow(sin(PI * pow(u, .82)), 1.6)
	foot.hop += foot.from_height * (1. - u) * (1. - u)


## Fast off the ground, slow to land.
static func _ease(u: float) -> float:
	var a := u * u * u * (u * (u * 6. - 15.) + 10.)
	return lerpf(a, sin(u * PI * .5), .22)


## Standing feet that fall behind the body take one short step at a time.
func _stand(dt: float) -> void:
	if rooted:
		return
	var moving: Foot = null
	for foot in [left, right]:
		if not foot.planted:
			moving = foot
	if moving:
		moving.t = minf(1., moving.t + dt / moving.span)
		var home := _home(moving)
		home.x += v * .30
		moving.goal = moving.goal.lerp(home, 1. - exp(-14. * dt)) if moving.t < .7 else moving.goal
		moving.goal_yaw = yaw - moving.side * toe_out
		var u := moving.t
		var go := _ease(u)
		moving.x = lerpf(moving.from.x, moving.goal.x, go)
		moving.z = lerpf(moving.from.z, moving.goal.z, go)
		moving.ground = lerpf(moving.from.y, moving.goal.y, go)
		moving.yaw = lerp_angle(moving.from_yaw, moving.goal_yaw, smoothstep(.05, .9, u))
		var far := Vector2(moving.goal.x - moving.from.x, moving.goal.z - moving.from.z).length()
		var low := sin(PI * u)
		moving.hop = low * low * clampf(1.2 + far * .16, 1.2, 4.5)
		moving.pitch = lerpf(moving.from_pitch, 0., smoothstep(0., .5, u)) - .5 * clampf(far / 16., .25, 1.) * sin(PI * clampf(u * 1.35, 0., 1.)) * (1. - u)
		moving.load = 0.
		if u >= 1.:
			_land(moving)
			moving.pitch = 0.
		return
	# The foot that is furthest from home goes first.
	var worst: Foot = null
	var most := 1.
	for foot in [left, right]:
		foot.pitch = move_toward(foot.pitch, -1.35 * kneel if foot.side == rear else 0., dt * 5.)
		foot.load = .5
		var home := _home(foot)
		var off := Vector2(home.x - foot.x, home.z - foot.z).length() / lerpf(3.6, 7.5, brace)
		off = maxf(off, absf(angle_difference(foot.yaw, yaw - foot.side * toe_out)) / .55)
		if off > most:
			most = off
			worst = foot
	if worst:
		_lift(worst)
		worst.goal = _home(worst) + Vector3(v * .30, 0., 0.)
		worst.span = clampf(.46 - most * .035, .27, .42)


## Up the stairs, a foot on every tread or on every other one.
func _climb(dt: float) -> void:
	var skip := 2 if run > .4 else 1
	x += v * dt
	var moving: Foot = null
	for foot in [left, right]:
		if not foot.planted:
			moving = foot
	if moving == null:
		# Push off the lower foot once the body has moved up to it.
		var low := left if left.ground < right.ground - .5 or (absf(left.ground - right.ground) <= .5 and left.x < right.x) else right
		var high := right if low == left else left
		var next := mini(_tread + skip, treads.size() - 1)
		if next > _tread and x > high.x - 9.:
			_tread = next
			var tread: Vector3 = treads[next]
			_lift(low)
			low.goal = Vector3(minf((tread.x + tread.y) * .5 - 3., tread.x + 9.), tread.z, low.side * -2.6)
			low.goal_yaw = yaw - low.side * .06
			low.span = clampf(absf(low.goal.x - low.from.x) / maxf(30., absf(v)) * .47, .20, .52)
		elif next == _tread:
			climbing = false
			walking = false
			_rolling = true
			plane = treads[treads.size() - 1].z
			slope = 0.
	else:
		moving.t = minf(1., moving.t + dt / moving.span)
		var u := moving.t
		# Up first, then over the nosing, then down flat.
		var up := smoothstep(0., .62, u)
		var over := smoothstep(.12, .95, u)
		moving.x = lerpf(moving.from.x, moving.goal.x, over)
		moving.z = lerpf(moving.from.z, moving.goal.z, over)
		moving.ground = lerpf(moving.from.y, moving.goal.y, up)
		moving.hop = 4.2 * sin(PI * u)
		moving.yaw = lerp_angle(moving.from_yaw, moving.goal_yaw, u)
		var toe := -.95 * sin(PI * minf(1., u * 1.5)) * (1. - u) + .12 * sin(PI * u)
		moving.pitch = lerpf(moving.from_pitch, toe, smoothstep(0., .42, u))
		# The arms go with the legs here too.
		phase = fposmod((1. if moving == left else .5) - .5 * (1. - u), 1.)
		if u >= 1.:
			_land(moving)
			moving.pitch = 0.
	for foot in [left, right]:
		if foot.planted:
			# The trailing heel peels up as the body leaves it.
			var behind := clampf((x - foot.x - 5.) / 16., 0., 1.)
			foot.pitch = move_toward(foot.pitch, -.8 * behind * behind, dt * 7.)
	base = lerpf(base, (left.ground + right.ground) * .5 + 1.5, 1. - exp(-9. * dt))


func start_climb(steps: Array) -> void:
	treads = steps
	_tread = -1
	climbing = true
	walking = false
	_rolling = false


## Ankle from the sole: the foot rolls about its heel or its ball.
func _solve(foot: Foot) -> void:
	var c := cos(foot.pitch)
	var s := sin(foot.pitch)
	var ball := clampf(-foot.pitch * 6., 0., 1.)
	if not foot.planted:
		ball *= 1. - smoothstep(.2, .9, foot.t)
	# How far the ankle moves when the sole turns about each end.
	var about_heel := HEEL - HEEL * c - ANKLE * s
	var about_ball := BALL - BALL * c - ANKLE * s
	var along := lerpf(about_heel, about_ball, ball)
	foot.toes = 1. if foot.planted else 1. - smoothstep(0., .34, foot.t)
	# Whatever hangs lowest rests on the ground: heel, ball or toe tip.
	var lift := -HEEL * s
	if s < 0.:
		lift = -BALL * s + (TOE - BALL) * sin(-foot.pitch * (1. - foot.toes))
	foot.ankle = Vector3(
		foot.x + cos(foot.yaw) * along, foot.ground + foot.hop + lift + ANKLE * c, foot.z + sin(foot.yaw) * along
	)


## How high the hips can ride without a planted leg coming off its foot.
func reach_limit(hip: Vector3, foot: Foot) -> float:
	var dx := hip.x - foot.ankle.x
	var dz := hip.z - foot.ankle.z
	var most := LEG * .992
	return foot.ankle.y + sqrt(maxf(60., most * most - dx * dx - dz * dz))
