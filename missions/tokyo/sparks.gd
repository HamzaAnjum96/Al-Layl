extends "res://src/ink.gd"
## Sparks where a stray round strikes something across the bay: a flash at
## the point in the tint of what it struck, and a few fragments, hot metal
## or glass lit by it, that arc out, cool from yellow to red and fall. A
## burst plays from the moment its round arrives, on the stage clock, and
## the node redraws only while one is playing. None with reduced flashes.
const LIFE := .9
const FLASH := .12
const GRAVITY := 46.
const FRAGMENTS := 7
## [where, when it starts, tint, seed, size] for each burst.
var bursts: Array = []
## How large this plane's bursts are: the far blocks sit behind the haze
## and the scope's soft focus, so their sparks are bigger to read at all.
var size := 1.
var _t := 0.
var _alive := false


func burst(at: Vector2, start: float, tint: Color) -> void:
	bursts.append([at, start, tint, at.x * 1.37 + at.y * 2.11 + bursts.size() * 5.3, size])


func clear() -> void:
	bursts.clear()
	_alive = false
	queue_redraw()


## Whether any burst is playing at a time.
func alive(t: float) -> bool:
	for each in bursts:
		var age: float = t - each[1]
		if age >= 0. and age < LIFE:
			return true
	return false


func present(t: float, reduced: bool) -> void:
	var now := alive(t) and not reduced
	if now or _alive:
		_t = t
		queue_redraw()
	_alive = now


static func hashed(n: float) -> float:
	return fposmod(sin(n * 12.9898 + 78.233) * 43758.5453, 1.)


## Where a fragment of a burst is at an age: thrown up and out, then falling.
static func fragment(at: Vector2, key: float, i: int, age: float) -> Vector2:
	var k := key + i * 3.7
	var angle := -PI * (.08 + .84 * hashed(k))
	var speed := 8. + 16. * hashed(k + 1.3)
	return at + Vector2.from_angle(angle) * speed * age + Vector2(0., .5 * GRAVITY * age * age)


## How long a fragment glows.
static func lifetime(key: float, i: int) -> float:
	return LIFE * (.5 + .5 * hashed(key + i * 9.1))


func _draw() -> void:
	if not _alive:
		return
	for each in bursts:
		var age: float = _t - each[1]
		if age < 0. or age >= LIFE:
			continue
		var at: Vector2 = each[0]
		var tint: Color = each[2]
		var big: float = each[4]
		if age < FLASH:
			var f := 1. - age / FLASH
			glow(at, 2.8 * big, Color(tint, .55 * f))
			draw_circle(at, (.2 + .35 * f) * big, Color(tint.lerp(Color.WHITE, .6), f))
		for i in FRAGMENTS:
			var life := lifetime(each[3], i)
			if age >= life:
				continue
			var heat := 1. - age / life
			var hot := Color(1., .3 + .55 * heat, .08 + .5 * heat * heat)
			var tail := at + (fragment(at, each[3], i, maxf(age - .07, 0.)) - at) * big
			var head := at + (fragment(at, each[3], i, age) - at) * big
			draw_line(tail, head, Color(hot.lerp(tint, .35), heat * heat), .2 * big, true)
