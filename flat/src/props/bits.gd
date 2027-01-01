extends Node2D
## What's left when something breaks: pieces cut from the same drawing, chips,
## scraps of paper and flat puffs of dust. They fall, land and stay.
signal knocked(sound: String, at: Vector2)

const Paper := preload("res://src/paint/paper.gd")
const Sheet := preload("res://src/paint/sheet.gd")
const Fire := preload("res://src/props/fire.gd")
const Tumble := preload("res://src/props/tumble.gd")
const FALL := 1650.


class Bit:
	var node: Node2D
	var at := Vector2.ZERO
	var v := Vector2.ZERO
	var turn := 0.
	var spin := 0.
	var floor_at := 750.
	var drag := .2
	var flutter := 0.       # paper rocks its way down
	var phase := 0.
	var age := 0.
	var life := INF         # chips are gone soon after they land
	var down := false
	var lie := 0.
	var kept := false       # belongs to a prop and goes back into its box
	var alight := 0.        # seconds it still burns, blackening as it goes
	var flame: Node2D


var _bits: Array[Bit] = []
var _puffs: Array = []
var _things: Array[Tumble] = []
var _spills: Array = []
var _rng := RandomNumberGenerator.new()


func clear() -> void:
	for b in _bits:
		if b.flame:
			b.flame.queue_free()
		if b.kept:
			remove_child(b.node)
		else:
			b.node.queue_free()
	for p in _puffs:
		p.node.queue_free()
	for t in _things:
		if not t.kept:
			t.node.queue_free()
	for s in _spills:
		s.node.queue_free()
	_bits.clear()
	_puffs.clear()
	_things.clear()
	_spills.clear()
	_rng.seed = 7


## Cuts a drawing into pieces round a point. `draw` paints the whole thing.
static func cut(draw: Callable, hub: Vector2, count: int, rings := 2, seed := 3, reach := 400.) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var turns := PackedFloat32Array()
	for i in count:
		turns.append(TAU * (i + rng.randf_range(-.3, .3)) / count)
	var out := []
	for i in count:
		var a := turns[i]
		var b := turns[(i + 1) % count] + (TAU if i == count - 1 else 0.)
		var near := rng.randf_range(12., 24.)
		for ring in rings:
			var r0 := 0. if ring == 0 else near
			var r1 := near if ring < rings - 1 else reach
			var cell := PackedVector2Array()
			if r0 <= 0.:
				cell.append(hub)
			else:
				cell.append(hub + Vector2(r0, 0.).rotated(b))
				cell.append(hub + Vector2(r0, 0.).rotated(a))
			cell.append(hub + Vector2(r1, 0.).rotated(a))
			if r1 > near:
				cell.append(hub + Vector2(r1 * 1.3, 0.).rotated((a + b) * .5))
			cell.append(hub + Vector2(r1, 0.).rotated(b))
			Paper.stencil = cell
			var p: Paper = draw.call()
			Paper.stencil = PackedVector2Array()
			if p.empty():
				continue
			var mid := p.middle()
			var node := Node2D.new()
			var sheet := Sheet.new(p)
			sheet.position = -mid
			node.add_child(sheet)
			out.append([node, mid])
	return out


## Throws a set of cut pieces from where the whole thing stood.
func scatter(pieces: Array, from: Transform2D, hit: Vector2, floor_at: float, force := 210., lift := 120.) -> void:
	for piece in pieces:
		var b := Bit.new()
		b.node = piece[0]
		b.kept = true
		b.at = from * (piece[1] as Vector2)
		b.turn = from.get_rotation()
		b.node.scale = from.get_scale()
		var away := (b.at - hit)
		b.v = away.normalized() * force * _rng.randf_range(.5, 1.2) / (1. + away.length() / 90.) + Vector2(_rng.randf_range(-24., 24.), -lift * _rng.randf_range(.3, 1.2))
		b.spin = _rng.randf_range(-7., 7.)
		b.floor_at = floor_at + _rng.randf_range(-3., 7.)
		b.node.modulate = Color.WHITE
		add_child(b.node)
		_bits.append(b)
	_place()


## Lets a whole thing go. It stays under whichever layer it's in.
func toss(thing: Tumble) -> void:
	_things.append(thing)


## Something wet, spreading where it fell.
func spill(at: Vector2, tone: Paper.Tone, wide: float) -> void:
	var p := Paper.new()
	p.shape(Paper.curve([-1., .02, -.72, -.12, -.3, -.10, .1, -.17, .55, -.11, 1., 0., .7, .12, .3, .10, -.1, .17, -.6, .12], 3, true), tone)
	var node := Sheet.new(p)
	node.position = at
	node.scale = Vector2.ZERO
	add_child(node)
	move_child(node, 0)
	_spills.append({"node": node, "age": 0., "wide": wide})


## Leaves of a palm, or anything else that takes its time and doesn't come back.
func shed(shapes: Array, hit: Vector2, floor_at: float) -> void:
	var first := _bits.size()
	var pieces := []
	for row in shapes:
		pieces.append([row[0], row[1]])
	flutter(pieces, Transform2D.IDENTITY, hit, floor_at)
	for i in range(first, _bits.size()):
		_bits[i].kept = false
		_bits[i].v *= .35


## Small splinters in one paint.
func chip(at: Vector2, tone: Paper.Tone, count: int, floor_at: float, force := 190., big := 4.) -> void:
	for i in count:
		var p := Paper.new()
		var n := _rng.randi_range(3, 4)
		var r := _rng.randf_range(.4, 1.) * big
		var shape := PackedVector2Array()
		for k in n:
			shape.append(Vector2(r * _rng.randf_range(.6, 1.3), 0.).rotated(TAU * k / n + _rng.randf_range(-.3, .3)))
		p.shape(shape, tone)
		var b := Bit.new()
		b.node = Sheet.new(p)
		b.at = at
		b.v = Vector2(_rng.randf_range(.3, 1.) * force, 0.).rotated(_rng.randf_range(-PI, 0.) if _rng.randf() < .8 else _rng.randf_range(0., PI))
		b.spin = _rng.randf_range(-14., 14.)
		b.floor_at = floor_at + _rng.randf_range(-2., 6.)
		b.life = _rng.randf_range(1.1, 2.)
		add_child(b.node)
		_bits.append(b)
	_place()


## Paper that takes its time.
func flutter(pieces: Array, from: Transform2D, hit: Vector2, floor_at: float) -> void:
	var first := _bits.size()
	scatter(pieces, from, hit, floor_at, 150., 70.)
	for i in range(first, _bits.size()):
		var b := _bits[i]
		b.flutter = _rng.randf_range(.8, 1.3)
		b.phase = _rng.randf() * TAU
		b.drag = 4.2
		b.floor_at = floor_at + _rng.randf_range(-2., 4.)


## The same, on fire.
func burn(pieces: Array, from: Transform2D, hit: Vector2, floor_at: float) -> void:
	var first := _bits.size()
	flutter(pieces, from, hit, floor_at)
	for i in range(first, _bits.size()):
		var b := _bits[i]
		b.alight = _rng.randf_range(1.1, 1.9)
		b.flame = Sheet.new(Fire.tongue())
		add_child(b.flame)


func dust(at: Vector2, tone: Paper.Tone, count: int, wide: float, big := 12.) -> void:
	for i in count:
		var p := Paper.new()
		var shape := PackedVector2Array()
		var n := 9
		for k in n:
			shape.append(Vector2(_rng.randf_range(.82, 1.12), 0.).rotated(TAU * k / n) * Vector2(1., .72))
		p.shape(Paper.curve(shape, 3, true), tone)
		var node := Sheet.new(p)
		add_child(node)
		var side := _rng.randf_range(-1., 1.)
		_puffs.append({
			"node": node, "at": at + Vector2(side * wide, _rng.randf_range(-3., 2.)), "v": Vector2(side * 90., _rng.randf_range(-46., -10.)),
			"r": big * _rng.randf_range(.5, 1.2), "age": _rng.randf_range(-.06, 0.), "life": _rng.randf_range(.45, .85)
		})
		node.scale = Vector2.ZERO


func advance(dt: float) -> void:
	for t in _things:
		if not t.still and t.advance(dt) > 130. and t.says and t.knocks < 4:
			knocked.emit(t.says, t.at)
	for s in _spills:
		s.age += dt
		s.node.scale = Vector2.ONE * s.wide * (1. - exp(-s.age * 3.4))
	for i in range(_bits.size() - 1, -1, -1):
		var b := _bits[i]
		b.age += dt
		if b.alight > 0.:
			b.alight -= dt
			b.node.modulate = Color("#33203c").lerp(Color.WHITE, clampf(b.alight / 1.1 - .15, 0., 1.))
			var high := 13. * smoothstep(0., .5, b.alight) * smoothstep(0., .12, b.age)
			b.flame.scale = Vector2(high * .8, high * (.85 + .3 * sin(b.age * 23. + b.phase)))
			b.flame.skew = .3 * sin(b.age * 13. + b.phase)
			if b.alight <= 0.:
				b.flame.queue_free()
				b.flame = null
		if not b.down:
			if b.flutter > 0.:
				var s := sin(b.age * 5.2 * b.flutter + b.phase)
				b.v.y += (FALL * .32 - b.v.y * b.drag) * dt
				b.v.x += (s * 96. - b.v.x * b.drag) * dt
				b.turn += (s * .7 - b.turn) * minf(1., dt * 6.)
			else:
				b.v.y += FALL * dt
				b.v.x -= b.v.x * b.drag * dt
				b.turn += b.spin * dt
			b.at += b.v * dt
			if b.at.y > b.floor_at and b.v.y > 0.:
				b.at.y = b.floor_at
				if b.v.y > 160. and b.flutter <= 0.:
					b.v = Vector2(b.v.x * .55, -b.v.y * .24)
					b.spin *= -.5
				else:
					b.down = true
					b.lie = 0.
					b.life = minf(b.life, b.age + .9) if b.life < INF else INF
		else:
			# Settle flat on the ground.
			b.lie = minf(1., b.lie + dt * 9.)
			b.node.scale.y = absf(b.node.scale.x) * lerpf(1., .5, b.lie)
			b.at.x += b.v.x * dt
			b.v.x *= exp(-9. * dt)
		if b.age > b.life:
			var gone := (b.age - b.life) / .3
			b.node.scale = Vector2.ONE * maxf(0., 1. - gone)
			if gone >= 1.:
				b.node.queue_free()
				_bits.remove_at(i)
	for i in range(_puffs.size() - 1, -1, -1):
		var p: Dictionary = _puffs[i]
		p.age += dt
		if p.age >= p.life:
			p.node.queue_free()
			_puffs.remove_at(i)
			continue
		if p.age < 0.:
			continue
		var u: float = p.age / p.life
		p.at += p.v * dt
		p.v *= exp(-3.2 * dt)
		p.node.position = p.at
		p.node.scale = Vector2.ONE * p.r * smoothstep(0., .28, u) * (1. - smoothstep(.45, 1., u))
	_place()


func _place() -> void:
	for b in _bits:
		b.node.position = b.at
		b.node.rotation = b.turn
		if b.flame:
			b.flame.position = b.at + Vector2(0., 1.)


func busy() -> bool:
	for t in _things:
		if not t.still:
			return true
	for b in _bits:
		if not b.down:
			return true
	return false
