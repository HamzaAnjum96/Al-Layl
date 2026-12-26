extends RefCounted
## A strip of light cloth: a chain that drags through the air. Three points a
## link, so the dark side can roll into view as the cloth twists.
const NODES := 7

var at := PackedVector2Array()
var was := PackedVector2Array()
var link := 14.
var wide := 9.
var beat := 7.
var phase := 0.
var weight := 620.
var _fresh := true
var _t := 0.


func _init(link_: float, wide_: float, phase_: float) -> void:
	link = link_
	wide = wide_
	phase = phase_
	at.resize(NODES)
	was.resize(NODES)


func step(root: Vector2, air: Vector2, dt: float) -> void:
	_t += dt
	if _fresh:
		var lay := (air * .9 + Vector2(0., 110.)).normalized()
		for i in NODES:
			at[i] = root + lay * link * i
			was[i] = at[i]
		_fresh = false
	var left := dt
	while left > .0001:
		var h := minf(left, .0111)
		left -= h
		at[0] = root
		for i in range(1, NODES):
			var v := (at[i] - was[i]) / h
			var wind := air - v
			var along := (at[i] - at[i - 1]).normalized()
			# Cloth catches the air across its width, not along it.
			var side := along.orthogonal()
			var push := along * wind.dot(along) * 2.2 + side * wind.dot(side) * 7.
			var flap := side * sin(_t * beat - i * .95 + phase) * (90. + air.length() * 1.5) * (i / float(NODES))
			was[i] = at[i]
			at[i] += v * h * .996 + (push + flap + Vector2(0., weight)) * h * h
		for n in 3:
			for i in range(1, NODES):
				var d := at[i] - at[i - 1]
				var far := maxf(d.length(), .01)
				var fix := d * ((far - link) / far)
				if i == 1:
					at[i] -= fix
				else:
					at[i] -= fix * .5
					at[i - 1] += fix * .5
			at[0] = root


## Writes edge, crease and edge for every link.
func lay(pts: PackedVector2Array, from: int, root_dir: Vector2) -> void:
	for i in NODES:
		var a := at[maxi(0, i - 1)]
		var b := at[mini(NODES - 1, i + 1)]
		var dir := (b - a).normalized() if i > 0 else (root_dir * .5 + (b - a).normalized()).normalized()
		var side := Vector2(-dir.y, dir.x)
		var u := i / float(NODES - 1)
		var w := wide * (.62 + .62 * sin(PI * minf(1., .12 + u * .86)))
		var twist := sin(_t * beat * .52 - i * .82 + phase * 1.7)
		w *= .66 + .34 * absf(twist)
		var cut := 0.
		if i == NODES - 1:
			# The end is cut on the slant.
			cut = wide * .9
			w *= .55
		pts[from + i * 3] = at[i] + side * w * .5 + dir * cut
		pts[from + i * 3 + 2] = at[i] - side * w * .5 - dir * cut * .4
		pts[from + i * 3 + 1] = pts[from + i * 3].lerp(pts[from + i * 3 + 2], clampf(.5 + .62 * twist, .04, .96))
