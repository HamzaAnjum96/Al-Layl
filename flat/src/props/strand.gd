extends Node2D
## A loose length of rope.
const Cord := preload("res://src/props/cord.gd")

var at := PackedVector2Array()
var was := PackedVector2Array()
var link := 8.
var floor_at := 757.
var _cord: Cord


func _init(cord: Cord) -> void:
	_cord = cord
	add_child(cord)


## Starts from a taut run between two places.
func start(a: Vector2, b: Vector2, kick := Vector2.ZERO) -> void:
	var n := clampi(int(a.distance_to(b) / 9.) + 2, 3, 20)
	link = a.distance_to(b) / (n - 1)
	at.resize(n)
	was.resize(n)
	for i in n:
		at[i] = a.lerp(b, i / float(n - 1))
		# It was under load, so the cut end whips back.
		was[i] = at[i] - kick * pow(i / float(n - 1), 2.)
	_cord.lay(at)


func advance(dt: float, root: Vector2) -> void:
	if at.is_empty():
		return
	var left := dt
	while left > .0001:
		var h := minf(left, .0084)
		left -= h
		for i in at.size():
			var v := (at[i] - was[i]) * .994
			was[i] = at[i]
			at[i] += v + Vector2(0., 1700.) * h * h
			if at[i].y > floor_at:
				at[i].y = floor_at
				was[i].x = lerpf(was[i].x, at[i].x, .5)
		for n in 6:
			at[0] = root
			for i in range(1, at.size()):
				var d := at[i] - at[i - 1]
				var far := maxf(d.length(), .01)
				var fix := d * ((far - link) / far)
				if i == 1:
					at[i] -= fix
				else:
					at[i] -= fix * .5
					at[i - 1] += fix * .5
	_cord.lay(at)
