extends "res://src/ink.gd"
## Cracked panes on the glass towers where stray rounds struck, on the
## curved spire and on the curtain walls of the twin setback towers: a
## crushed white star, cracks that run out to the pane's frame and stop
## there, and a frosted haze over the broken glass. A crack shows once its
## round arrives, and a crack never runs over a block nearer than its
## tower.
const ANCHOR := Vector2(222., 224.)
const STOREY := 5.
const ROWS := 28
const MOST := 8
## The twin setback towers: where they stand, how far apart their prongs
## are and each prong's curtain wall above the podium, from the prong's
## left edge. The middles of the mullions across each wall and of the
## spandrels down it, and how wide each is.
const SETBACKS := Vector2(357., 265.)
const PRONG := 24.
const WALL := Rect2(2., -2.7, 13., 29.7)
const MULLIONS := [2.685, 6.425, 10.165, 13.905]
const MULLION := .77
const SPANDRELS := [4.795, 12.195, 19.595, 26.995]
const SPANDREL := 1.59
## Each crack: where, and when its round arrives.
var cracks: Array[Vector3] = []
## Whether a rect of the towers' space is occluded by blocks nearer than a
## glass tower, the spire or the setbacks; the towers set it.
var occluded: Callable
var _shown := -1


## The spire's half-width a distance below its top.
static func half(y: float) -> float:
	return 20. * sqrt(maxf(0., 1. - pow((y - 88.) / 99., 2.)))


## The pane a point falls on, inside its frame, on either glass tower, or
## none.
static func pane(at: Vector2) -> Rect2:
	var glass := spire_pane(at)
	return glass if glass.has_area() else setback_pane(at)


## Which glass tower a point's pane is on: the spire or the setbacks.
static func tower(at: Vector2) -> int:
	return 0 if spire_pane(at).has_area() else 1


## The glass of the spire's storey a point falls on, inside its frame, or
## none.
static func spire_pane(at: Vector2) -> Rect2:
	var y := at.y - ANCHOR.y
	if y < 0. or y >= ROWS * STOREY:
		return Rect2()
	var top := floorf(y / STOREY) * STOREY
	var a := half(top)
	var glass := Rect2(ANCHOR.x - a + .25, ANCHOR.y + top + .7, a * 2. - .5, STOREY - 1.)
	return glass if glass.has_point(at) else Rect2()


## The pane of a setback tower's curtain wall a point falls on, between
## its mullions and spandrels, or none.
static func setback_pane(at: Vector2) -> Rect2:
	for i in 2:
		var origin := SETBACKS + Vector2(i * PRONG, 0.)
		var local := at - origin
		if not WALL.has_point(local):
			continue
		var across := _between(local.x, WALL.position.x, WALL.end.x, MULLIONS, MULLION)
		var down := _between(local.y, WALL.position.y, WALL.end.y, SPANDRELS, SPANDREL)
		var glass := Rect2(origin + Vector2(across.x, down.x), Vector2(across.y - across.x, down.y - down.x))
		return glass if glass.size.x > 0. and glass.size.y > 0. and glass.has_point(at) else Rect2()
	return Rect2()


# The span between the bars either side of a place, inside their widths,
# or the wall's edges where no bar lies.
static func _between(at: float, start: float, end: float, bars: Array, width: float) -> Vector2:
	var low := start
	var high := end
	for bar: float in bars:
		if bar <= at:
			low = bar + width * .5
		elif bar - width * .5 < high:
			high = bar - width * .5
	return Vector2(low, high)


static func hashed(n: float) -> float:
	return fposmod(sin(n * 12.9898 + 78.233) * 43758.5453, 1.)


## A stray round reaching the towers, and when it arrives: whether it
## strikes the spire's glass.
func pierce(at: Vector2, arrive: float) -> bool:
	if not pane(at).has_area():
		return false
	if _covers(at, tower(at)):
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
	var which := tower(at)
	var key := k * 5.17 + at.x * .43 + at.y * .71
	var frost := Rect2(at.x - 3.2, frame.position.y, 6.4, frame.size.y).intersection(frame)
	if not _covers(frost.get_center(), which):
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
			if _covers(q, which):
				break
			draw_line(p, q, Color(crack, .5 - .17 * j), .17 - .04 * j, true)
			p = q
	draw_circle(at, .6, Color(.84, .9, 1., .32))
	draw_circle(at, .36, Color(.92, .96, 1., .45))
	draw_circle(at, .2, Color(0., 0., .02, .9))


func _covers(at: Vector2, which: int) -> bool:
	return occluded.is_valid() and occluded.call(Rect2(at, Vector2.ZERO).grow(.05), which)
