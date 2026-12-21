extends "res://src/ink.gd"
## Cracked panes on the glass spire where stray rounds struck: a crushed
## white star, cracks that run out to the pane's frame and stop there, and
## a frosted haze over the broken glass. A crack shows once its round
## arrives, and a crack never runs over a block nearer than the spire.
const ANCHOR := Vector2(222., 224.)
const STOREY := 5.
const ROWS := 28
const MOST := 8
## Each crack: where, and when its round arrives.
var cracks: Array[Vector3] = []
## Whether a rect of the towers' space is occluded by blocks nearer than the
## spire; the towers set it.
var occluded: Callable
var _shown := -1


## The spire's half-width a distance below its top.
static func half(y: float) -> float:
	return 20. * sqrt(maxf(0., 1. - pow((y - 88.) / 99., 2.)))


## The glass of the storey a point falls on, inside its frame, or none.
static func pane(at: Vector2) -> Rect2:
	var y := at.y - ANCHOR.y
	if y < 0. or y >= ROWS * STOREY:
		return Rect2()
	var top := floorf(y / STOREY) * STOREY
	var a := half(top)
	var glass := Rect2(ANCHOR.x - a + .25, ANCHOR.y + top + .7, a * 2. - .5, STOREY - 1.)
	return glass if glass.has_point(at) else Rect2()


static func hashed(n: float) -> float:
	return fposmod(sin(n * 12.9898 + 78.233) * 43758.5453, 1.)


## A stray round reaching the towers, and when it arrives: whether it
## strikes the spire's glass.
func pierce(at: Vector2, arrive: float) -> bool:
	if not pane(at).has_area():
		return false
	if occluded.is_valid() and occluded.call(Rect2(at, Vector2.ZERO).grow(.05)):
		return false
	if cracks.size() < MOST:
		cracks.append(Vector3(at.x, at.y, arrive))
	return true


func clear() -> void:
	cracks.clear()
	_shown = 0
	queue_redraw()


## How many rounds have arrived by a time.
func arrived(t: float) -> int:
	var n := 0
	for each in cracks:
		n += int(each.z <= t)
	return n


func present(t: float) -> void:
	var n := arrived(t)
	if n != _shown:
		_shown = n
		queue_redraw()


func _draw() -> void:
	for k in mini(_shown, cracks.size()):
		_crack(Vector2(cracks[k].x, cracks[k].y), k)


func _crack(at: Vector2, k: int) -> void:
	var frame := pane(at)
	var key := k * 5.17 + at.x * .43 + at.y * .71
	var frost := Rect2(at.x - 3.2, frame.position.y, 6.4, frame.size.y).intersection(frame)
	if not _covers(frost.get_center()):
		draw_rect(frost, Color(.7, .82, 1., .09))
		draw_rect(frost.grow(-.9).intersection(frame), Color(.78, .88, 1., .07))
	var crack := Color(.86, .93, 1.)
	for i in 9:
		var a := TAU * (i + hashed(key + i * 1.9) * .7) / 9.
		var length := 1.2 + 3.6 * hashed(key + i * 4.3)
		var p := at
		for j in 2:
			a += (hashed(key + i * 2.6 + j) - .5) * .6
			var q := (p + Vector2.from_angle(a) * length * .5).clamp(frame.position, frame.end)
			if _covers(q):
				break
			draw_line(p, q, Color(crack, .5 - .17 * j), .17 - .04 * j, true)
			p = q
	draw_circle(at, .6, Color(.84, .9, 1., .32))
	draw_circle(at, .36, Color(.92, .96, 1., .45))
	draw_circle(at, .2, Color(0., 0., .02, .9))


func _covers(at: Vector2) -> bool:
	return occluded.is_valid() and occluded.call(Rect2(at, Vector2.ZERO).grow(.05))
