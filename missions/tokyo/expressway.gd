extends Node2D
## An elevated expressway across the waterfront, seen under the catenary
## truss between trains. The near carriageway runs west, toward the left,
## with its headlamps leading; the far one runs east. Each lane is painted
## once over two repeats and slides along the deck, so a frame costs two
## transforms. The carriageway sits behind the traffic, the parapet, lamp
## standards and sign gantry in front of it. On the wet road every vehicle
## trails a lamp-lit mist of spray, red behind its tail lamps, and the far
## lane's lamps streak the asphalt under it. Lightning flashes in the wet
## road and along the parapet's top. Everything follows the stage clock, so
## a pause, a seek or a replay shows the same traffic.
const SLOPE := -.012
## The deck is drawn in its own units with the near parapet's foot at
## height zero at the origin, then scaled onto the stage.
const SIZE := 1.45
const ORIGIN := Vector2(0., 431.)
const LEVEL := 0.
const SPAN := 900.
const LEFT := -300.
const RIGHT := 560.
## Deck units a second: 36 and 31 stage pixels, about 85 km/h here.
const NEAR_SPEED := 25.
const FAR_SPEED := 21.5
const LAMPS := [-286., -242., -198., -154., -110., -66., -22., 22., 66., 110., 198., 242., 286., 330., 374., 418., 462., 506., 550.]
const PIERS := [-276., -230., -184., -138., -92., -46., 0., 46., 92., 138., 184., 230., 276., 322., 368., 414., 460., 506., 552.]
const GANTRY := 148.
## Where the piers vanish behind the viaduct's parapet.
const FOOT := 36.
var deck := Carriageway.new()
var sheen := Sheen.new()
var gleam := Sheen.new()
var far := Lane.new()
var near := Lane.new()
var front := Parapet.new()


func _ready() -> void:
	far.heading = 1.
	far.wheels = 2.5
	far.dim = .8
	far.seed = 70213
	near.seed = 51871
	scale = Vector2(SIZE, SIZE)
	gleam.near = true
	for part in [deck, sheen, far, near, front, gleam]:
		part.visible = part != sheen and part != gleam
		add_child(part)


## Height of the near parapet's foot at a point along the deck.
static func level(x: float) -> float:
	return Strip.level(x)


## Westbound offset along the deck; eastbound runs the other way.
static func slide(t: float, speed: float) -> float:
	return -fposmod(t * speed, SPAN)


func present(t: float, drift: Vector2, flash := 0.) -> void:
	position = ORIGIN + drift * Vector2(8., 3.)
	for lit in [sheen, gleam]:
		lit.visible = flash > .002
		lit.modulate.a = clampf(flash, 0., 1.)
	var west := slide(t, NEAR_SPEED)
	near.position = Vector2(west, west * SLOPE)
	var east := -SPAN - slide(t, FAR_SPEED)
	far.position = Vector2(east, east * SLOPE)


class Strip:
	extends "res://src/batch/plane.gd"

	# These cores are 0.2 to 0.5 units in radius. Eight spokes preserve
	# the soft rim at 4×. Scale both rings by sqrt(PI / (2 * sqrt(2)))
	# so the octagons cover the same area as the original round lights.
	const RAYS := [
		Vector2(1.0539, 0.), Vector2(.7452, .7452),
		Vector2(0., 1.0539), Vector2(-.7452, .7452),
		Vector2(-1.0539, 0.), Vector2(-.7452, -.7452),
		Vector2(0., -1.0539), Vector2(.7452, -.7452),
	]

	func lamp_core(at: Vector2, tint: Color, radius: float) -> void:
		var center := _xy.size()
		var outer := radius + FEATHER * (radius if radius < .5 else 1.)
		var clear := Color(tint, 0.)
		_xy.append(at)
		_tints.append(tint)
		for i in RAYS.size():
			var ray: Vector2 = RAYS[i]
			_xy.append(at + radius * ray)
			_xy.append(at + outer * ray)
			_tints.append(tint)
			_tints.append(clear)
			var j := center + 1 + 2 * i
			var k := center + 1 + 2 * ((i + 1) % RAYS.size())
			_tri.append_array(PackedInt32Array([center, j, k, j, j + 1, k, k, j + 1, k + 1]))


	static func level(x: float) -> float:
		return LEVEL + SLOPE * x

	# A band along the deck between two heights above the parapet foot.
	func band(top: float, bottom: float, upper: Variant, lower: Variant, a := LEFT - 60., b := RIGHT + 60.) -> void:
		var c := paint(upper)
		var d := paint(lower)
		shade_shape(
			PackedVector2Array([V(a, level(a) + top), V(b, level(b) + top), V(b, level(b) + bottom), V(a, level(a) + bottom)]),
			PackedColorArray([c, c, d, d])
		)


## The wet carriageway and the far parapet, behind the traffic.
class Carriageway:
	extends Strip

	func _paint_plane() -> void:
		band(-5.1, -4.3, "2c3d7a", "26366f")
		band(-5.1, -4.75, "7f95d899", "7f95d830")
		band(-4.3, -1.5, "16204f", "1b2758")
		_flush()
		# The lamps shine on the wet asphalt, and the traffic lights a thin
		# haze over the deck.
		for x: float in LAMPS:
			glow(V(x - 3., level(x) - 2.9), 6., Color(.78, .87, 1., .32), .3)
		for i in 20:
			var x := LEFT + i * 45.
			glow(V(x, level(x) - 5.), 36., Color(.6, .7, 1., .1), .28)


## The sky's flash on the wet road and the far parapet's rounded top,
## under the traffic; or, in front of everything, along the near parapet's.
class Sheen:
	extends Strip
	var near := false

	func _paint_plane() -> void:
		if near:
			band(-1.75, -1.3, Color(.88, .93, 1., .55), Color(.88, .93, 1., .1))
			return
		band(-4.3, -1.5, Color(.72, .8, 1., .34), Color(.72, .8, 1., .12))
		band(-5.1, -4.75, Color(.86, .92, 1., .5), Color(.86, .92, 1., .2))


## One carriageway of traffic, painted over two repeats of the span.
class Lane:
	extends Strip
	enum { CAR, WAGON, VAN, TRUCK, BUS, TAXI }
	const BODIES := ["10173a", "1c2140", "2b3150", "3d4462", "151b44", "262040"]
	# Taxis: the deep indigo of the newer cabs, black and a fleet's yellow.
	const CABS := ["1f2a5c", "121521", "b8932e"]
	var heading := -1.
	## Height of the wheels above the parapet foot.
	var wheels := .3
	var dim := 1.
	var seed := 0
	var _glows := []
	var _cores := []
	## What was painted and where, in order, for the tests.
	var kinds: Array[int] = []
	var starts: Array[float] = []

	func _paint_plane() -> void:
		_glows.clear()
		_cores.clear()
		kinds.clear()
		starts.clear()
		for copy in 2:
			var rng := RandomNumberGenerator.new()
			rng.seed = seed
			var x := LEFT + copy * SPAN + rng.randf_range(6., 40.)
			var end := LEFT + (copy + 1) * SPAN - 14.
			var saloons := 0
			while true:
				var roll := rng.randf()
				var kind := CAR if roll < .5 else WAGON if roll < .64 else VAN if roll < .76 else TRUCK if roll < .92 else BUS
				# Every third saloon is a taxi.
				if kind == CAR:
					kind = TAXI if saloons % 3 == 1 else CAR
					saloons += 1
				var length: float = [rng.randf_range(6.2, 7.6), 7., 5.6, rng.randf_range(12., 17.), 16.5, 6.8][kind]
				if x + length > end:
					break
				kinds.append(kind)
				starts.append(x)
				_vehicle(kind, x, length, rng)
				x += length + rng.randf_range(15., 96.)
		# Bodies first, then every lamp's halo in one run of the texture,
		# then the bright cores.
		_flush()
		for each in _glows:
			glow(each[0], each[1], each[2], each[3])
		for each in _cores:
			lamp_core(each[0], each[1], each[2])

	func _vehicle(kind: int, x: float, length: float, rng: RandomNumberGenerator) -> void:
		var base := level(x + length * .5) - wheels
		var nose := x if heading < 0. else x + length
		var tail := x + length if heading < 0. else x
		var lit := Color(.62, .74, 1., .42 * dim)
		var lamp_h := 1.25
		match kind:
			CAR:
				var body := Color(BODIES[rng.randi() % BODIES.size()])
				box(_dim(body), x, base - 2.1, length, 2.1)
				var cab := x + length * (.32 if heading < 0. else .18)
				box(_dim(body.darkened(.3)), cab, base - 3.1, length * .5, 1.05)
				box(lit, cab + .25, base - 3.1, length * .5 - .5, .32)
				box(Color(.5, .62, .95, .3 * dim), x, base - 2.1, length, .3)
			WAGON:
				# A long, raked windscreen and a square hatch. Both lanes
				# share this profile, measured forward from the rear lamps.
				var paintwork := Color(BODIES[rng.randi() % BODIES.size()]).lerp(Color("7183ae"), .42)
				var sill := base - 2.
				var roof := base - 3.55
				var hatch := tail + heading * .26
				var pillar := tail + heading * 4.3
				box(_dim(paintwork), x, sill, length, 2.)
				p(_dim(Color("18234a")), [tail, sill, hatch, roof, pillar, roof, nose - heading, sill])
				box(lit, minf(hatch, pillar), roof + .21, absf(hatch - pillar), .72)
				for offset in [1.6, 3.2]:
					box(_dim(Color("131c43")), tail + heading * offset - .12, roof, .24, 1.1)
				l(_dim(Color("c9dcff")), [hatch, roof, pillar, roof], .23)
				l(lit, [pillar, roof, nose - heading, sill], .38)
				lamp_h = 1.5
			VAN:
				var body := Color("c9d0e4" if rng.randf() < .5 else "39406a")
				box(_dim(body.darkened(.45)), x, base - 3.1, length, 3.1)
				box(lit, x + .2, base - 3.1, length - .4, .34)
				var glass := x + (.4 if heading < 0. else length - 2.)
				box(Color(.46, .58, .9, .55 * dim), glass, base - 2.8, 1.6, .9)
				lamp_h = 1.3
			TRUCK:
				var cab_len := 3.
				var cab_x := x if heading < 0. else x + length - cab_len
				var box_x := x + cab_len + .35 if heading < 0. else x
				var box_len := length - cab_len - .35
				box(_dim(Color("2f3d74")), cab_x, base - 3.7, cab_len, 3.7)
				var screen := cab_x + (.3 if heading < 0. else cab_len - 1.5)
				box(Color(.55, .68, 1., .5 * dim), screen, base - 3.4, 1.2, 1.)
				var side := Color("5a6da4") if rng.randf() < .6 else Color("8a6a5c")
				g(_dim(side.lightened(.12)), _dim(side.darkened(.35)), [box_x, base - 4.9, box_x + box_len, base - 4.9, box_x + box_len, base - .7, box_x, base - .7])
				box(Color(.72, .82, 1., .55 * dim), box_x, base - 4.9, box_len, .36)
				box(_dim(Color("141a3c")), box_x, base - .7, box_len, .7)
				# Side marker lamps along the sill, and clearance lamps at the
				# top corners: amber ahead, red behind.
				var count := floori(box_len / 2.6)
				for i in count:
					var u := box_x + .9 + i * (box_len - 1.8) / maxf(1., count - 1.)
					_cores.append([V(u, base - .95), Color(1., .7, .26, dim), .24])
					_glows.append([V(u, base - .95), 1.3, Color(1., .6, .2, .32 * dim), 1.])
				var top_front := box_x if heading < 0. else box_x + box_len
				var top_back := box_x + box_len if heading < 0. else box_x
				_cores.append([V(top_front + heading * .3, base - 4.75), Color(1., .74, .3, dim), .26])
				_cores.append([V(top_back - heading * .3, base - 4.75), Color(1., .2, .24, dim), .26])
				lamp_h = 1.5
			TAXI:
				# A saloon with its lamp on the roof, and the red vacancy sign
				# glowing behind the windscreen when it is free.
				var paint := Color(CABS[rng.randi() % CABS.size()])
				box(_dim(paint), x, base - 2.1, length, 2.1)
				var cab := x + length * (.3 if heading < 0. else .2)
				var roof_len := length * .5
				box(_dim(paint.darkened(.35)), cab, base - 3.1, roof_len, 1.05)
				box(lit, cab + .25, base - 3.1, roof_len - .5, .32)
				box(Color(.5, .62, .95, .3 * dim), x, base - 2.1, length, .3)
				var andon := V(cab + roof_len * .5, base - 3.45)
				box(_dim(Color("2a2a3a")), andon.x - .7, andon.y + .2, 1.4, .25)
				_cores.append([andon, Color(1., .93, .72, dim), .34])
				_glows.append([andon, 1.6, Color(1., .86, .55, .45 * dim), .55])
				if (int(x * 7.) % 3) != 0:
					var screen := V(cab + (.35 if heading < 0. else roof_len - .35), base - 2.55)
					_cores.append([screen, Color(1., .24, .2, dim), .2])
					_glows.append([screen, 1.1, Color(1., .2, .18, .5 * dim), 1.])
			BUS:
				box(_dim(Color("8a98c6")), x, base - 4.3, length, 4.3)
				box(lit, x, base - 4.3, length, .4)
				box(_dim(Color("3557a6")), x, base - 1.3, length, .55)
				# A warm band of passenger windows with dark pillars.
				box(Color(1., .89, .68, .9 * dim), x + 1.3, base - 3.6, length - 2.6, 1.25)
				for i in range(1, 8):
					box(_dim(Color("6d7aa8")), x + 1.3 + i * (length - 2.6) / 8. - .15, base - 3.6, .3, 1.25)
				var sign_x := x + .4 if heading < 0. else x + length - 2.6
				box(Color(1., .55, .2, dim), sign_x, base - 4.05, 2.2, .42)
				_glows.append([V(x + length * .5, base - 3.), length * .7, Color(1., .8, .55, .22 * dim), .3])
				lamp_h = 1.4
		var head := V(nose - heading * .3, base - lamp_h)
		var rear := V(tail + heading * .3, base - lamp_h - .1)
		# Spray off the wheels hangs behind the vehicle, lit by the deck
		# lamps; heavy vehicles throw more of it.
		var heavy := kind == TRUCK or kind == BUS
		var mist := 4.2 + length * .42
		var behind := V(tail - heading * (2.4 + length * .12), base - 1.1)
		_glows.append([behind, mist, Color(.74, .8, .98, (.21 if heavy else .12) * dim), .42])
		# The tail lamps glow red through it.
		_glows.append([rear + V(-heading * 2.2, .5), 4.4, Color(1., .16, .22, .2 * dim), .55])
		# Each headlamp throws a short beam down the road ahead.
		_glows.append([head + V(heading * 7.2, .15), 9.5, Color(1., .96, .88, .42 * dim), .26])
		_glows.append([head, 2.7, Color(1., .97, .9, .95 * dim), 1.])
		_glows.append([rear, 3., Color(1., .1, .18, .78 * dim), 1.])
		# On the far lane the wet asphalt between the wheels and the near
		# parapet shows each lamp again, drawn out toward the viewer.
		if wheels > 1.:
			_glows.append([V(head.x, base + .9), 1.5, Color(1., .95, .85, .34 * dim), 2.6])
			_glows.append([V(rear.x, base + .9), 1.5, Color(1., .14, .2, .3 * dim), 2.6])
		_cores.append([head, Color(1., .99, .95, dim), .5])
		_cores.append([rear, Color(1., .3, .32, dim), .42])

	func _dim(c: Color) -> Color:
		return Color(c.darkened(1. - dim), c.a)


## The near parapet, deck fascia and piers, the lamp standards and a sign
## gantry, all in front of the traffic.
class Parapet:
	extends Strip

	func _paint_plane() -> void:
		for x: float in PIERS:
			var top := level(x) + 4.3
			g("1a2660", "26387a", [x - 2.3, top, x + 2.3, top, x + 2.3, FOOT, x - 2.3, FOOT])
			box("3e5aa880", x + 1.55, top, .6, FOOT - top)
			box("1f2b69", x - 3.7, top, 7.4, 1.8)
		band(0., 4.4, "28397e", "17235a")
		band(3.9, 4.4, "4b66b48c", "4b66b48c")
		band(-1.75, 0., "34477f", "293a72")
		band(-1.75, -1.35, "93aae8aa", "93aae860")
		# Parapet panels, and an expansion joint over every pier.
		for i in 79:
			var x := LEFT + 2. + i * 11.
			box("24336a", x, level(x) - 1.75, .28, 1.75)
		for x: float in PIERS:
			box("121b48", x - .2, level(x), .4, 4.4)
		for x: float in LAMPS:
			var foot := level(x) - 1.75
			l("2a3a74", [x, foot, x, foot - 11.2], .58)
			l("2a3a74", [x + .2, foot - 11.2, x - 3.1, foot - 11.7], .46)
			box("dde9ff", x - 3.95, foot - 12., 1.6, .55)
		_gantry(GANTRY)
		_flush()
		for x: float in LAMPS:
			var head := V(x - 3.15, level(x) - 1.75 - 11.6)
			glow(head, 5.2, Color(.86, .93, 1., .75))
			glow(head + V(0., 8.5), 11., Color(.7, .82, 1., .17), .55)
		glow(V(GANTRY, level(GANTRY) - 12.), 13., Color(.82, .94, .86, .22), .6)
		# Delineators along the parapet pick up the lamps.
		for i in 96:
			var x := LEFT + 4. + i * 9.
			lamp_core(V(x, level(x) - 1.55), Color(1., .86, .64, .42), .2)

	# A green direction sign over the carriageway, lit from its walkway.
	func _gantry(x: float) -> void:
		var foot := level(x) - 1.75
		for side: float in [-1., 1.]:
			l("2a3a74", [x + side * 9., foot, x + side * 9., foot - 14.2], .7)
		box("2c3c76", x - 9.6, foot - 14.6, 19.2, .9)
		box("34478a", x - 9.6, foot - 13.75, 19.2, .35)
		g("1f7451", "145a3d", [x - 7., foot - 13.4, x + 7., foot - 13.4, x + 7., foot - 8.2, x - 7., foot - 8.2])
		box("d3e2e0d8", x - 7., foot - 13.4, 14., .3)
		box("d3e2e0d8", x - 7., foot - 8.5, 14., .3)
		box("d3e2e0d8", x - 7., foot - 13.4, .3, 5.2)
		box("d3e2e0d8", x + 6.7, foot - 13.4, .3, 5.2)
		# Two lines of place names and a route shield, too far to read.
		for i in 4:
			box("e6eeeab8", x - 5.6 + i * 2.1, foot - 12.4, 1.5, .55)
		for i in 3:
			box("e6eeeab8", x - 5.6 + i * 2.3, foot - 10.8, 1.7, .55)
		box("2a6fd0", x + 3.2, foot - 12.5, 2.6, 1.9)
		box("f1f6f0", x + 3.75, foot - 11.95, 1.5, .3)
		l("f1f6f0", [x + 3.4, foot - 9.6, x + 5.9, foot - 9.6], .4)
		box("f2f5ff", x - 4., foot - 14.05, 1.1, .4)
		box("f2f5ff", x + 2.9, foot - 14.05, 1.1, .4)
