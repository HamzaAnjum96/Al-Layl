extends RefCounted
## A strip of light cloth: a chain that drags through the air. Four points a
## link: its two edges, and between them the band where it turns its dark side
## out.
const NODES := 7
const EACH := 4

var at := PackedVector2Array()
var was := PackedVector2Array()
var link := 14.
var wide := PackedFloat32Array()    # how broad it is at every link
var dark: Array[Vector2] = []       # the band at every link: from, to, across its width
var beat := 7.
var phase := 0.
var weight := 620.
var _fresh := true
var _t := 0.


func _init(link_: float, wide_: Array, dark_: Array, weight_: float, phase_: float) -> void:
	link = link_
	wide = PackedFloat32Array(wide_)
	dark.assign(dark_)
	weight = weight_
	phase = phase_
	at.resize(NODES)
	was.resize(NODES)


func step(root: Vector2, air: Vector2, dt: float) -> void:
	_t += dt
	if _fresh:
		var lay := (air * .9 + Vector2(0., weight * .12)).normalized()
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


## Writes both edges and both sides of the dark band for every link.
func lay(pts: PackedVector2Array, from: int, root_dir: Vector2) -> void:
	for i in NODES:
		var a := at[maxi(0, i - 1)]
		var b := at[mini(NODES - 1, i + 1)]
		var dir := (b - a).normalized() if i > 0 else (root_dir * .5 + (b - a).normalized()).normalized()
		var side := Vector2(-dir.y, dir.x)
		# It narrows wherever it turns edge on.
		var twist := sin(_t * beat * .52 - i * .82 + phase * 1.7)
		var loose := i / float(NODES - 1)
		var w := wide[i] * lerpf(1., .74 + .30 * absf(twist), minf(1., loose * 1.6))
		var top := at[i] + side * w * .5
		var low := at[i] - side * w * .5
		# The band widens as the back of the cloth comes round.
		var band := dark[i]
		var back := maxf(0., twist) * .34 * minf(1., loose * 2.)
		band = Vector2(maxf(0., band.x - back), band.y)
		# Streaming the other way, its upper edge is the other one.
		var up := smoothstep(.4, -.4, side.y)
		band = Vector2(1. - band.y, 1. - band.x).lerp(band, up)
		pts[from + i * EACH] = top
		pts[from + i * EACH + 1] = low
		pts[from + i * EACH + 2] = top.lerp(low, band.x)
		pts[from + i * EACH + 3] = top.lerp(low, band.y)
