extends Node2D
## Doves on the rampart. They peck, preen and shuffle about, keep an eye on
## anyone who walks past, and go up together at a shot or a runner.
const Paper := preload("res://src/paint/paper.gd")
const Sheet := preload("res://src/paint/sheet.gd")
const WING := 15.           # from the shoulder to the wrist, then again to the tip
const HIP := Vector2(1., -3.2)

enum { STAND, WALK, PECK, PREEN, LOOK, LEAVE, FLY, GONE }

signal went(at: Vector2)


class Dove extends Node2D:
	var home := Vector2.ZERO
	var span := Vector2.ZERO    # how far along the wall it may wander
	var top: Callable           # the wall's height at a place
	var body: Node2D
	var head: Node2D
	var legs: Node2D
	var fold: Node2D
	var near: Array[Node2D] = []
	var away: Array[Node2D] = []
	var state := STAND
	var t := 0.
	var last := 1.
	var x := 0.
	var way := 1.               # where it means to face: 1 is right
	var facing := 1.
	var hop := 9.               # it turns round with a small hop
	var pitch := 0.
	var neck := Vector2.ZERO
	var glance := 1.
	var walked := 0.
	var wary := 0.
	var v := Vector2.ZERO
	var goal := Vector2.ZERO
	var beat := 0.
	var rng := RandomNumberGenerator.new()


var _all: Array[Dove] = []
var _down: Array[Node2D] = []       # feathers, and how each is falling
var _fall: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


## Each place is (x, how far it may wander, tone).
func _init(places: Array, top: Callable) -> void:
	for i in places.size():
		var q: Vector3 = places[i]
		var d := _make(q.z)
		d.home = Vector2(q.x, 0.)
		d.span = Vector2(q.x - q.y, q.x + q.y)
		d.top = top
		add_child(d)
		_all.append(d)
	var p := Paper.new()
	p.shape([-4.6, .6, -1., -1.5, 4.4, -.8, 1.6, 1.1, -2., 1.3], Paper.tone("#b6bdf2"))
	p.shape([-4.6, .6, 4.4, -.8, -1., .5], Paper.tone("#838dda"))
	for i in 9:
		var feather := Sheet.new(p)
		add_child(feather)
		_down.append(feather)
	begin_round()


func begin_round() -> void:
	_rng.seed = 7
	_fall.clear()
	for feather in _down:
		feather.visible = false
	for i in _all.size():
		var d := _all[i]
		d.rng.seed = 40 + i * 17
		d.visible = true
		d.state = STAND
		d.t = d.rng.randf() * 1.2
		d.last = 1.6 + d.rng.randf()
		d.x = d.home.x
		d.way = -1. if i % 3 == 1 else 1.
		d.facing = d.way
		d.hop = 9.
		d.pitch = 0.
		d.neck = Vector2.ZERO
		d.glance = 1.
		d.wary = 0.
		d.v = Vector2.ZERO
		_wings(d, false)
		_place(d)


## Everyone goes, more or less at once. A round that passes through one's
## plumage costs it some feathers.
func startle(at: Vector2) -> void:
	for d in _all:
		if d.state >= LEAVE:
			continue
		if at.distance_to(d.position + Vector2(-1., -7.5)) < 9.:
			_shed(d.position + Vector2(0., -7.), 6, 44.)
			_leave(d, 0.)
		else:
			_leave(d, .05 + minf(.10, absf(d.x - at.x) * .00012) + d.rng.randf() * .20)


## Somebody on the rampart. A walker's only watched.
func pass_by(at: Vector2, running: bool) -> void:
	for d in _all:
		if d.state >= LEAVE:
			continue
		var far := absf(d.x - at.x)
		d.wary = maxf(d.wary, 1. - smoothstep(50., 130., far))
		if running and far < 90.:
			_leave(d, d.rng.randf() * .08)


func advance(dt: float) -> void:
	for d in _all:
		if d.state == GONE:
			continue
		d.t += dt
		if d.state < LEAVE:
			_idle(d, dt)
			_place(d)
		elif d.state == LEAVE:
			# Down on its legs, then up.
			d.pitch = lerpf(d.pitch, -.20, 1. - exp(-26. * dt))
			d.neck = d.neck.lerp(Vector2(1.4, .8), 1. - exp(-26. * dt))
			_place(d)
			d.body.position.y += 1.6 * smoothstep(d.last - .07, d.last, d.t)
			if d.t > d.last:
				_go(d)
		else:
			_fly(d, dt)
	for i in _fall.size():
		# Thrown out, then rocking down from side to side.
		var f := _fall[i]
		f.t += dt
		var t: float = f.t
		var swing := smoothstep(.1, .8, t)
		_down[i].position = f.from + f.v * (1. - exp(-t * 5.)) / 5. + Vector2(
			sin(t * f.rate + f.beat) * 12. * swing - t * 8., t * 23. + 2.2 * cos(t * 2. * f.rate + f.beat)
		)
		_down[i].rotation = cos(t * f.rate + f.beat) * .75 + (1. - swing) * f.spin
		_down[i].scale = Vector2.ONE * f.size * (1. - smoothstep(4.8, 5.6, t))
		_down[i].visible = t < 5.6


func _shed(at: Vector2, count: int, force: float) -> void:
	for i in count:
		if _fall.size() == _down.size():
			return
		_fall.append({
			"t": 0., "from": at, "v": Vector2.from_angle(_rng.randf_range(-PI, .3)) * force * _rng.randf_range(2., 5.),
			"rate": _rng.randf_range(2.2, 3.1), "beat": _rng.randf() * TAU, "spin": _rng.randf_range(-3., 3.), "size": _rng.randf_range(.6, 1.05)
		})


# --- On the wall ---------------------------------------------------------------


func _idle(d: Dove, dt: float) -> void:
	var pitch := 0.
	var neck := Vector2(0., sin(d.t * 2.1 + d.home.x) * .12)
	var glance := 1.
	d.wary = maxf(0., d.wary - dt * .7)
	match d.state:
		WALK:
			# The head stays where it is in the world while the body catches up.
			var goes := signf(d.goal.x - d.x)
			var by := minf(17. * dt, absf(d.goal.x - d.x))
			d.x += by * goes
			d.walked += by
			var u := fposmod(d.walked / 4.6, 1.)
			neck.x = lerpf(1.7, -1.5, u / .72) if u < .72 else lerpf(-1.5, 1.7, smoothstep(.72, 1., u))
			neck.y = -.3
			if absf(d.goal.x - d.x) < .05:
				d.last = 0.
		PECK:
			var u := fmod(d.t, .52) / .52
			var down := smoothstep(0., .34, u) * (1. - smoothstep(.62, 1., u))
			pitch = .52 * lerpf(.75, 1., down)
			neck = Vector2(2.2, 1.6 + 4.4 * down)
		PREEN:
			pitch = -.10
			glance = -.85
			neck = Vector2(-2.6 + .5 * sin(d.t * 13.), 3.0 + .7 * sin(d.t * 21.))
		LOOK:
			glance = -1. if d.t < d.last * .6 else 1.
			neck.y -= .4
	if d.wary > .2 and d.state != WALK:
		# Up on its toes, neck long.
		pitch = -.14
		neck = Vector2(.4, -1.7)
		glance = 1.
	var soon := 1. - exp(-dt * (30. if d.state == PECK or d.state == WALK else 13.))
	d.pitch = lerpf(d.pitch, pitch, 1. - exp(-dt * 13.))
	d.neck = d.neck.lerp(neck, soon)
	# A bird's head doesn't turn, it's there or it's here.
	d.glance = move_toward(d.glance, glance, dt * 24.)
	if d.way != d.facing and d.hop > .16:
		d.hop = 0.
	d.hop += dt
	if d.hop > .07:
		d.facing = d.way
	if d.t > d.last:
		_choose(d)


func _choose(d: Dove) -> void:
	d.t = 0.
	var lot := d.rng.randf()
	if d.wary > .2 or d.state != STAND and lot < .55:
		d.state = STAND
		d.last = .5 + d.rng.randf() * 2.2
	elif lot < .40:
		d.state = PECK
		d.last = .52 * d.rng.randi_range(2, 5)
	elif lot < .68:
		d.state = WALK
		d.goal.x = clampf(d.x + d.rng.randf_range(9., 26.) * (1. if d.rng.randf() < .5 else -1.), d.span.x, d.span.y)
		d.last = 4.
		if absf(d.goal.x - d.x) > 2.:
			d.way = signf(d.goal.x - d.x)
	elif lot < .84:
		d.state = LOOK
		d.last = 1.1 + d.rng.randf()
	else:
		d.state = PREEN
		d.last = 1.3 + d.rng.randf() * 1.4


func _place(d: Dove) -> void:
	d.position = Vector2(d.x, d.top.call(d.x) - 3.4 * sin(PI * clampf(d.hop / .15, 0., 1.)))
	d.rotation = 0.
	d.scale = Vector2(d.facing, 1.)
	# It tips over its feet, and the head goes further than the body does.
	d.body.rotation = d.pitch
	d.body.position = HIP - HIP.rotated(d.pitch)
	d.head.position = d.body.transform * Vector2(4.4, -7.6) + d.neck
	d.head.rotation = d.pitch * .8 + d.neck.y * .05
	d.head.scale.x = maxf(absf(d.glance), .6) * (1. if d.glance > 0. else -1.)


# --- In the air ------------------------------------------------------------------


func _leave(d: Dove, after: float) -> void:
	d.state = LEAVE
	d.t = 0.
	d.last = after + .07


func _go(d: Dove) -> void:
	d.state = FLY
	d.t = 0.
	d.beat = 0.
	# Up off the wall and away over the town, where there's sky.
	d.way = -1.
	d.pitch = maxf(0., -d.pitch)
	d.v = Vector2(d.rng.randf_range(-70., -25.) if d.facing < 0. else d.rng.randf_range(16., 52.), d.rng.randf_range(-235., -185.))
	d.goal = Vector2(d.rng.randf_range(-430., -300.), d.rng.randf_range(-115., -52.))
	_wings(d, true)
	if _fall.size() < 2:
		_shed(d.position + Vector2(3., -9.), 1, 9.)
	went.emit(d.position)


func _fly(d: Dove, dt: float) -> void:
	# Hard beats off the wall, then a long easy stroke.
	var climb := 1. - smoothstep(.15, .85, d.t)
	d.v = d.v.lerp(d.goal, 1. - exp(-dt * 2.3))
	d.beat = fposmod(d.beat + dt * lerpf(5.4, 8.6, climb), 1.)
	var stroke := cos(d.beat * TAU)
	d.position += (d.v + Vector2(0., stroke * lerpf(26., 58., climb))) * dt
	# One that has to come about stands on its tail first and goes over.
	var about := d.facing != d.way
	d.pitch = lerpf(d.pitch, 1.42 if about else lerpf(.08, .74, climb), 1. - exp(-dt * (13. if about else 7.)))
	if about and d.pitch > 1.24:
		d.facing = d.way
	d.scale = Vector2(d.facing, 1.)
	d.rotation = -d.pitch * d.facing
	d.body.rotation = 0.
	d.body.position = Vector2.ZERO
	d.head.position = Vector2(5.9, -7.0)
	d.head.rotation = lerpf(0., .38, climb)
	d.head.scale.x = 1.
	# The wrist leads and the tip follows it, so the wing bends through the
	# stroke and folds a little on the way up.
	var a := sin(d.beat * TAU) * lerpf(.86, 1.25, climb) + .20
	var b := sin(d.beat * TAU - .95) * lerpf(1.0, 1.36, climb) + .06
	var reach := 1. - .20 * maxf(0., -cos(d.beat * TAU))
	for pair in [[d.near, 0., 1.], [d.away, .16, .92]]:
		var wing: Array = pair[0]
		var up: float = sin(a + pair[1]) * reach * pair[2]
		var on: float = sin(b + pair[1]) * reach * pair[2]
		var root: Vector2 = Vector2(1.6, -7.4) + Vector2(2.4, .4) * (pair[1] / .16)
		wing[0].position = root
		wing[0].scale = Vector2(1., up if absf(up) > .06 else .06)
		wing[1].position = root + Vector2(-2.2 * absf(up), -WING * wing[0].scale.y)
		wing[1].scale = Vector2(1., on if absf(on) > .06 else .06)
	if d.position.y < -190. or d.position.x < -420.:
		d.state = GONE
		d.visible = false


func _wings(d: Dove, on: bool) -> void:
	d.legs.visible = not on
	d.fold.visible = not on
	for w in d.near + d.away:
		w.visible = on


# --- The drawing -------------------------------------------------------------------


## `tone` runs from a white dove, 0, to a slate one, 1.
static func _make(tone: float) -> Dove:
	# No paler than the wall they sit on: they're found by their shape.
	var lit := Color("#aab2ef").lerp(Color("#6f7acb"), tone)
	var dim := Color("#7883d6").lerp(Color("#4a54a8"), tone)
	var deep := Color("#5560b4").lerp(Color("#323a84"), tone)
	var d := Dove.new()
	d.away = [_wing(Paper.tone(deep), Paper.tone(deep), false), _wing(Paper.tone(deep), Paper.tone(deep), true)]
	for w in d.away:
		d.add_child(w)
	var p := Paper.new()
	p.shape([-.5, -3.4, .5, -3.4, .3, 0., 1.6, .1, -.9, .1], Paper.tone("#3d4393"))
	p.shape([2.0, -3.4, 3.0, -3.4, 2.9, 0., 4.2, .1, 1.7, .1], Paper.tone("#474e9f"))
	d.legs = Sheet.new(p)
	d.add_child(d.legs)
	p = Paper.new()
	p.shape([-15.4, -4.9, -7.4, -6.6, -4., -3.4, -14.4, -3.1], Paper.tone(deep))
	p.shape(Paper.join([
		[-9.6, -6.2], Paper.curve([-6.2, -8.2, -2.2, -10., 1.6, -11.1, 4.0, -11.9], 3),
		Paper.curve([6.9, -11.2, 7.8, -8.4, 6.4, -5.2, 2.6, -2.9, -2.0, -2.5, -7.6, -3.5], 3)
	]), Paper.tone(lit))
	p.shape(Paper.join([Paper.curve([7.4, -7., 6.4, -5.2, 2.6, -2.9, -2.0, -2.5, -7.6, -3.5], 3), [-1.4, -4.4], [4.0, -5.8]]), Paper.tone(dim))
	d.body = Sheet.new(p)
	d.add_child(d.body)
	p = Paper.new()
	p.shape([-13.4, -4.6, -6.6, -7.9, -1.4, -9.6, 3.0, -9.0, 3.4, -7.0, .4, -4.9, -5., -4.0], Paper.tone(dim))
	p.shape([-8.8, -4.4, -6.0, -7.1, -4.6, -6.8, -6.9, -4.2], Paper.tone(deep))
	p.shape([-5.6, -4.1, -2.6, -7.3, -1.3, -6.9, -3.7, -4.1], Paper.tone(deep))
	d.fold = Sheet.new(p)
	d.body.add_child(d.fold)
	p = Paper.new()
	# From the neck: its throat shows the colours a dove's does.
	p.shape(Paper.join([[-2.6, 1.6], Paper.curve([-1.7, -2.6, -1.2, -5.6, .9, -7.5, 3.5, -7.1, 4.5, -5.0, 3.8, -2.6, 3.1, .2], 3), [2.6, 2.2]]), Paper.tone(lit))
	p.shape([-2.6, 1.6, -1.9, -1.5, 1.0, -.6, 3.3, -.9, 2.6, 2.2], Paper.tone(Color("#6d7cd4").lerp(Color("#4f5fb8"), tone)))
	p.shape([-1.9, -1.5, -1.6, -2.7, 1.2, -1.7, 3.5, -1.9, 3.3, -.9, 1.0, -.6], Paper.tone(Color("#9180d0").lerp(Color("#6c60b2"), tone)))
	p.shape([4.3, -5.7, 7.0, -4.3, 4.3, -3.9], Paper.tone("#34357c"))
	p.shape([2.2, -5.6, 2.9, -6.0, 3.4, -5.4, 2.8, -4.9], Paper.tone("#1a1c4a"))
	d.head = Sheet.new(p)
	d.add_child(d.head)
	d.near = [_wing(Paper.tone(dim), Paper.tone(lit), false), _wing(Paper.tone(dim), Paper.tone(deep), true)]
	for w in d.near:
		d.add_child(w)
	return d


## Half a spread wing, standing straight up from its root.
static func _wing(back, front, tip: bool) -> Sheet:
	var p := Paper.new()
	var l := WING
	if tip:
		p.shape([4.4, .3, 3.2, -l * .5, -3.4, -l * 1.10, -8.6, -l * 1.02, -7.0, -l * .74, -9.0, -l * .60, -6.6, -l * .42, -8.0, -l * .22, -6.2, .3], back)
		p.shape([4.4, .3, 3.2, -l * .5, -3.4, -l * 1.10, -.8, -l * .5, .6, .3], front)
	else:
		p.shape([3.6, 1.2, 4.6, -l * .5, 2.2, -l - .3, -8.4, -l - .3, -7.0, -l * .55, -8.4, -l * .3, -6.0, 1.2], back)
		p.shape([3.6, 1.2, 4.6, -l * .5, 2.2, -l - .3, -1.6, -l - .3, .2, -l * .5, -.6, 1.2], front)
	return Sheet.new(p)
