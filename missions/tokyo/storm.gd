extends "res://src/ink.gd"
## Lightning far out over the bay, between the cloud layer and the skyline,
## so the towers stand dark against it. Strikes follow a fixed timetable on
## the stage clock: a replay, pause or photo shows the same sky. Reduce
## flashes leaves one slow, dim glow and no bolt.
const FIRST := 23.
const GAP := 31.
const ROLL := 2.7
const PULSES := [Vector2(0., 1.), Vector2(.085, .55), Vector2(.21, .82), Vector2(.33, .3)]
# Cells in open sky between the skyline landmarks, clear of the moon, the
# lamp post and the HUD. Every third strike stays inside the cloud.
const CELLS := [
	Vector2(252., 150.), Vector2(120., 165.), Vector2(484., 146.),
	Vector2(356., 152.), Vector2(190., 158.), Vector2(274., 148.),
]
var flash := 0.
var _k := -1
var _age := INF
var _quiet := false


func _ready() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = add


static func strike_time(k: int) -> float:
	return FIRST + GAP * k + 7. * sin(k * 2.3)


# Sound takes longer from the further cells.
static func delay(k: int) -> float:
	return ROLL + .9 * fposmod(k * .618, 1.)


static func latest(t: float) -> int:
	var k := maxi(0, floori((t - FIRST) / GAP) + 1)
	while k > 0 and strike_time(k) > t:
		k -= 1
	return k if strike_time(k) <= t else -1


static func origin(k: int) -> Vector2:
	return CELLS[posmod(k, CELLS.size())]


func present(t: float, reduced: bool) -> void:
	_quiet = reduced
	var k := latest(t)
	var age := t - strike_time(k) if k >= 0 else INF
	var level := 0.
	if age < 1.3:
		if reduced:
			level = .2 * smoothstep(0., .35, age) * (1. - smoothstep(.35, 1.2, age))
		else:
			for pulse in PULSES:
				if age >= pulse.x:
					level += pulse.y * exp(-(age - pulse.x) / .055)
	if level == flash and k == _k:
		return
	flash = level
	_k = k
	_age = age
	queue_redraw()


func centre() -> Vector2:
	return position + origin(_k)


func _draw() -> void:
	if flash < .002 or _k < 0:
		return
	var at := origin(_k)
	# Light inside the cloud deck, then a broad lift of the whole bay sky.
	glow(at, 290., Color(.62, .7, 1., .52 * flash))
	glow(at + V(70, 90), 560., Color(.3, .36, .72, .3 * flash))
	if _quiet or _k % 3 == 1 or _age > .3:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (_k + 3)
	var path := PackedVector2Array([at + V(18, -46)])
	var p := path[0]
	for i in 15:
		p += V(rng.randf_range(-9., 9.) - 1.6, rng.randf_range(11., 19.))
		path.append(p)
	var fork := PackedVector2Array([path[5]])
	var q := path[5]
	for i in 6:
		q += V(rng.randf_range(2., 11.), rng.randf_range(7., 13.))
		fork.append(q)
	var core := minf(1., flash * 1.3)
	for line in [path, fork]:
		draw_polyline(line, Color(.5, .62, 1., .26 * core), 6., true)
		draw_polyline(line, Color(.93, .96, 1., core), 1.3 if line == path else .8, true)
