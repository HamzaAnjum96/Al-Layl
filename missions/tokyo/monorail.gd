extends Node2D
## A monorail across the waterfront, seen under the viaduct between trains:
## a double-track concrete beam on T-shaped piers, a string of small lamps
## along its side, and now and then a four-car train gliding along it, first
## one way and then the other. The cars are pale with a blue stripe and a
## band of lit windows, the leading end carries white headlamps and the
## trailing end red tail lamps. It sits in the same haze as the waterfront
## behind it. Rounds pass it by. It follows the stage clock, so a pause, a
## seek or a replay shows the same train in the same place.
## The beam's top, its depth and how far it runs either way, covering the
## waterfront wherever the scope's drift carries it.
const TOP := 398.
const DEPTH := 2.2
const FROM := -420.
const TO := 690.
## The gap between piers.
const BAY := 31.
## A car's length and height, the gap between cars and how many there are,
## and so the train's length.
const CAR := Vector2(17., 4.5)
const GAP := .5
const CARS := 4
const LENGTH := CARS * 17. + (CARS - 1) * GAP
## How far the nose rakes back at either end.
const RAKE := 3.4
## Where a pass starts and ends, both out of sight however far the drift
## carries the waterfront, how fast a train runs and how often one passes.
const LEFT := -130.
const RIGHT := 650.
const SPEED := 22.
const PERIOD := 46.
## How far into the first pass the stage clock starts, so a train is out
## on the beam from the first moment.
const LEAD := 14.
## The haze the waterfront sits in, and how much of it lies over the line.
const HAZE := Color("4d66a9")
const MIST := .2
var beam := Beam.new()
var train := Train.new()


func _ready() -> void:
	add_child(beam)
	add_child(train)


## How long a train takes from one end of its pass to the other.
static func run() -> float:
	return (RIGHT - LEFT + LENGTH) / SPEED


## Which way the train on the beam heads at a time, 1 east and -1 west,
## and where its middle is, or NAN between passes.
static func where(t: float) -> Vector2:
	var u := t + LEAD
	var trip := floori(u / PERIOD)
	var heading := 1. if posmod(trip, 2) == 1 else -1.
	var into := u - trip * PERIOD
	if into >= run():
		return Vector2(heading, NAN)
	var half := LENGTH * .5
	var travelled := into * SPEED
	var x := LEFT - half + travelled if heading > 0. else RIGHT + half - travelled
	return Vector2(heading, x)


func present(t: float) -> void:
	var at := where(t)
	train.visible = not is_nan(at.y)
	if train.visible:
		# Its skirt hides the top of the beam it straddles.
		train.position = Vector2(at.y, TOP + .8)
		train.scale = Vector2(at.x, 1.)


## The beam, its piers and the lamps along it, painted once.
class Beam:
	extends "res://missions/tokyo/batch.gd"

	## Colour seen through the waterfront's haze; lights lose less of
	## themselves to it than the paintwork.
	static func hazed(c: Color, amount := MIST) -> Color:
		return Color(c.lerp(HAZE, amount), c.a)

	func _paint_plane() -> void:
		var x := FROM
		while x <= TO:
			# A pier: a column under a T-shaped head.
			box(hazed(Color("1b2552")), x - .8, TOP + DEPTH, 1.6, 479. - TOP - DEPTH)
			box(hazed(Color("33457f")), x - .8, TOP + DEPTH, .45, 479. - TOP - DEPTH)
			box(hazed(Color("243163")), x - 2.4, TOP + DEPTH, 4.8, .9)
			x += BAY
		# The beam: its lit top edge, its face and its shadowed underside.
		box(hazed(Color("2c3c74")), FROM - 4., TOP, TO - FROM + 8., DEPTH)
		box(hazed(Color("7d92cf")), FROM - 4., TOP, TO - FROM + 8., .32)
		box(hazed(Color("1a2350")), FROM - 4., TOP + DEPTH - .4, TO - FROM + 8., .4)
		# Small lamps along the beam's side, each throwing a little light.
		x = FROM + BAY * .5
		while x <= TO:
			glow(V(x, TOP + .9), 3.2, hazed(Color(.75, .85, 1., .22), .2), 1.)
			dot(hazed(Color("d8e6ff"), .15), x, TOP + .9, .34)
			x += BAY


## The train, painted once heading east about its middle: the headlamps at
## the right-hand end, the tail lamps at the left. Heading west, it is
## mirrored.
class Train:
	extends "res://missions/tokyo/batch.gd"

	func _paint_plane() -> void:
		var half := LENGTH * .5
		var body := Beam.hazed(Color("c6d0e8"))
		var shade := Beam.hazed(Color("8492b8"))
		var stripe := Beam.hazed(Color("2f7fd0"))
		var skirt := Beam.hazed(Color("414c78"))
		var lit := Beam.hazed(Color("ffe8bd"), .06)
		var pillar := Beam.hazed(Color("39406a"))
		# The light of the saloons in the wet air round the train.
		glow(V(0., -CAR.y * .55), half + 8., Beam.hazed(Color(1., .88, .68, .16), .15), .18)
		for k in CARS:
			var x0 := -half + k * (CAR.x + GAP)
			var x1 := x0 + CAR.x
			var outline := PackedVector2Array([
				V(x0, -CAR.y * .9), V(x1, -CAR.y * .9), V(x1, 0.), V(x0, 0.)
			])
			# The end cars taper to a raked nose.
			if k == 0:
				outline = PackedVector2Array([
					V(x0 + RAKE, -CAR.y * .9), V(x1, -CAR.y * .9), V(x1, 0.), V(x0, 0.), V(x0, -CAR.y * .35)
				])
			elif k == CARS - 1:
				outline = PackedVector2Array([
					V(x0, -CAR.y * .9), V(x1 - RAKE, -CAR.y * .9), V(x1, -CAR.y * .35), V(x1, 0.), V(x0, 0.)
				])
			fill_shape(outline, body)
			# The roof's curve in shadow, the stripe and the skirt over the
			# beam.
			box(shade, x0 + (RAKE if k == 0 else 0.), -CAR.y * .9, CAR.x - (RAKE if k == 0 or k == CARS - 1 else 0.), .38)
			box(stripe, x0 + (.9 if k == 0 else 0.), -CAR.y * .27, CAR.x - (.9 if k == 0 or k == CARS - 1 else 0.), .42)
			box(skirt, x0, -.5, CAR.x, .5)
			# The band of lit windows, broken by the pillars between them.
			var w0 := x0 + (RAKE + .8 if k == 0 else .5)
			var w1 := x1 - (RAKE + .8 if k == CARS - 1 else .5)
			box(lit, w0, -CAR.y * .72, w1 - w0, CAR.y * .33)
			var x := w0 + 1.9
			while x < w1 - .3:
				box(pillar, x, -CAR.y * .72, .34, CAR.y * .33)
				x += 1.9
			# The doors, a shade darker in the paintwork.
			for door in [.25, .5, .75]:
				box(Beam.hazed(Color("9aa7cc")), x0 + CAR.x * door - .6, -CAR.y * .74, 1.2, CAR.y * .68)
				box(Color(lit, .8), x0 + CAR.x * door - .45, -CAR.y * .7, .9, CAR.y * .3)
		# The driver's windscreens, dark at the head and lit at the tail.
		p(Beam.hazed(Color("171c38")), [half - RAKE + .2, -CAR.y * .86, half - .4, -CAR.y * .42, half - 2., -CAR.y * .42, half - RAKE - .4, -CAR.y * .7])
		p(Color(lit, .7), [-half + RAKE - .2, -CAR.y * .86, -half + .4, -CAR.y * .42, -half + 2., -CAR.y * .42, -half + RAKE + .4, -CAR.y * .7])
		# White headlamps leading, red tail lamps trailing.
		glow(V(half + 1.5, -CAR.y * .24), 5.5, Beam.hazed(Color(1., .97, .9, .45), .15), .6)
		dot(Beam.hazed(Color("fffaf0"), .1), half - .35, -CAR.y * .24, .32)
		glow(V(-half - .6, -CAR.y * .24), 2.6, Beam.hazed(Color(1., .2, .18, .4), .15), 1.)
		dot(Beam.hazed(Color("ff3a30"), .1), -half + .35, -CAR.y * .24, .26)
