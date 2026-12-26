extends RefCounted
## The timber balcony where the letter changes hands. The room at its back is
## painted apart from the frame, so people can stand between the two.
const Paper := preload("res://src/paint/paper.gd")
const HALL := Paper.HALL

const FLOOR_LEFT := Vector2(869., 362.)
const FLOOR_RIGHT := Vector2(1452., 342.)


## Where feet stand on the rampart, the balcony and the gallery.
static func floor_y(x: float) -> float:
	return 360. - (x - 869.) * .0285


static func rail_y(x: float) -> float:
	return 284. - (x - 898.) * .058


static func beam_y(x: float) -> float:
	return 362. - (x - 869.) * .0343


## An arch that swells above its springing and closes to a point.
static func horseshoe(c: float, half: float, foot: float, spring: float, apex: float) -> PackedVector2Array:
	var rise := spring - apex
	var left := PackedVector2Array([Vector2(c - half, foot), Vector2(c - half, spring + 20.)])
	left.append_array(Paper.curve([c - half, spring + 20, c - half + 5, spring + 9, c - half + 2, spring], 3))
	left.append_array(Paper.curve([
		c - half + 2, spring, c - half - 1, spring - rise * .24, c - half * .84, spring - rise * .5, c - half * .5, spring - rise * .78, c, apex
	], 5))
	var out := left.duplicate()
	for i in range(left.size() - 2, -1, -1):
		out.append(Vector2(2. * c - left[i].x, left[i].y))
	return out


static func room() -> Paper:
	var p := Paper.new()
	# Plaster: dusk at the ends and under the roof, warmer towards the arches.
	var wall := func(at: Vector2) -> Paper.Tone:
		var near := smoothstep(900., 1190., at.x) * (1. - .45 * smoothstep(1300., 1370., at.x))
		var low := smoothstep(40., 300., at.y)
		var cool := Color("#43357c").lerp(Color("#352a68"), smoothstep(880., 1330., at.x))
		var hot := Color("#5a4487").lerp(Color("#b9624c"), clampf(near * (.42 + .75 * low), 0., 1.)).lerp(Color("#54418a"), .35 * (1. - low))
		return Paper.tone(cool, hot, HALL, 0.)
	p.field(Rect2(896., 0., 460., 372.), 22, 14, wall, func(x: float) -> float: return 74. - (x - 898.) * .19)
	var arch := func(c: float, half: float, spring: float, apex: float) -> void:
		# Its own edge, a step darker than the opening.
		p.shape(horseshoe(c, half + 5., 372., spring + 1., apex - 7.), Paper.tone("#3a2a66", "#a3573f", HALL))
		p.shape(horseshoe(c, half, 372., spring, apex), Paper.ramp(Paper.tone("#7a3f63", "#fb9a45", HALL), Paper.tone("#8c4a63", "#f98f43", HALL), 0., apex, 0., 372.))
	arch.call(1212., 43., 126., 47.)
	arch.call(1306., 40., 122., 44.)
	# A third, seen past the turn of the wall.
	p.shape(Paper.join([[1088, 372, 1088, 214], Paper.curve([1088, 214, 1102, 172, 1119, 134, 1131, 99], 4), Paper.curve([1131, 99, 1142, 114, 1146, 132, 1141, 146], 4), [1147, 164, 1147, 372]]),
		Paper.ramp(Paper.tone("#74406a", "#ef8144", HALL), Paper.tone("#84486a", "#f98f43", HALL), 0., 100., 0., 372.))
	# Low down, behind the screen, the lamplight pools on the floor's end wall.
	p.shape([896, rail_y(896.) + 7., 1356, rail_y(1356.) + 7., 1356, 372, 896, 372], Paper.ramp(Paper.tone("#5d3868", "#ee8142", HALL), Paper.tone("#6b3f66", "#fc9c46", HALL), 896., 0., 1180., 0.))
	return p


## Posts, roof, rail and floor: everything nearer than the people.
static func frame() -> Paper:
	var p := Paper.new()
	_roof(p)
	_post(p, 878., 0.)
	_post(p, 1345., -27.)
	_rail(p)
	_brackets(p)
	return p


static func _roof(p: Paper) -> void:
	var dark := Paper.tone("#17113a", "#241536", HALL * .5)
	var front := Paper.ramp(Paper.tone("#372064"), Paper.tone("#2b1a56"), 799., 90., 1420., 0.)
	# Boards and joist ends hanging under the beam.
	p.shape([801, 96, 1168, 30, 1432, -22, 1432, 34, 1376, 40, 1376, 74, 1352, 66, 1338, 52, 1322, 47, 1300, 27, 1270, 27, 1221, 37, 1221, 57, 1200, 60, 1200, 42, 1154, 50, 1154, 67, 1133, 70, 1133, 53, 1063, 67, 1063, 84, 1042, 87, 1042, 70, 1015, 75, 1015, 88, 986, 102, 986, 82, 961, 86, 961, 105, 945, 118, 935, 124, 898, 122, 880, 104, 826, 110], dark)
	# The beam's face, and a lighter lip along its top.
	p.shape([799, 70, 898, 51, 1168, -1, 1436, -52, 1436, -12, 1270, 16, 1168, 37, 898, 87, 801, 104], front)
	p.shape([799, 70, 898, 51, 1168, -1, 1436, -52, 1436, -49.4, 1168, 1.4, 898, 53.4, 799.4, 72.6], Paper.tone("#6a4a9c"))
	p.shape([1436, -52, 1470, -44, 1470, 12, 1436, 20], Paper.tone("#15103a"))
	# Lit undersides where the lantern reaches the joists.
	for j in [[1042., 1063., 85.], [1133., 1154., 68.5], [1200., 1221., 58.5]]:
		p.shape([j[0], j[2] - 1.6, j[1], j[2] - 3.4, j[1], j[2] - .8, j[0], j[2] + 1.4], Paper.tone("#231745", "#8a4650", HALL))


static func _post(p: Paper, x: float, lift: float) -> void:
	var front := Paper.ramp(Paper.tone("#532750"), Paper.tone("#3c1d42"), x - 10., 100., x + 26., 360.)
	var lit := Paper.tone("#5d2d58")
	var dark := Paper.tone("#17113a", "#32193a", HALL)
	var y := lift
	# Brackets either side of the head.
	p.shape([x - 53, y + 109, x - 26, y + 105, x - 20, y + 140, x - 20, y + 157, x - 44, y + 131, x - 53, y + 128], dark)
	p.shape([x - 53, y + 109, x - 35, y + 106, x - 35, y + 130, x - 53, y + 128], front)
	p.shape(Paper.join([[x + 11, y + 98, x + 66, y + 84, x + 66, y + 106], Paper.curve([x + 66, y + 106, x + 48, y + 124, x + 40, y + 146, x + 38, y + 183], 4), [x + 19, y + 183, x + 11, y + 168]]), dark)
	p.shape(Paper.join([[x + 28, y + 100, x + 56, y + 90], Paper.curve([x + 56, y + 90, x + 42, y + 118, x + 36, y + 142, x + 33, y + 166], 4), [x + 16, y + 167, x + 19, y + 136, x + 26, y + 128]]), Paper.ramp(Paper.tone("#371f4e"), Paper.tone("#2b1a45"), 0., y + 90., 0., y + 170.))
	p.shape([x - 21, y + 100, x + 11, y + 98, x + 10, y + 168, x - 21, y + 171], front)
	p.shape([x - 22, y + 169, x + 14, y + 166, x + 14, y + 174, x - 22, y + 175], dark)
	# Capital.
	p.shape([x - 9, y + 174, x + 19, y + 173, x + 19, y + 193, x - 9, y + 194], lit)
	p.shape([x + 19, y + 173, x + 35, y + 181, x + 35, y + 196, x + 19, y + 194], dark)
	# Shaft.
	p.shape([x, y + 193, x + 19, y + 193, x + 19, 374, x, 376], front)
	p.shape([x + 19, y + 190, x + 34, y + 193, x + 33, 372, x + 19, 374], dark)
	p.shape([x, y + 193, x + 2, y + 193, x + 2, 376, x, 376], Paper.tone("#7a4a82"))


static func _rail(p: Paper) -> void:
	var screen := Paper.ramp(Paper.tone("#231540", "#3a1d3c", HALL * .8), Paper.tone("#20133c", "#33193a", HALL * .8), 900., 0., 1440., 0.)
	var panel := func(a: float, b: float, cols: int) -> void:
		var quad := PackedVector2Array([
			Vector2(a, rail_y(a) + 8.), Vector2(b, rail_y(b) + 8.), Vector2(b, beam_y(b) + 6.), Vector2(a, beam_y(a) + 6.)
		])
		p.lattice(quad, cols, 3, screen)
	panel.call(910., 1044., 7)
	panel.call(1062., 1212., 8)
	panel.call(1230., 1346., 6)
	panel.call(1376., 1438., 3)
	# Newels between the panels.
	for n in [[1043., 1063.], [1211., 1231.], [1436., 1452.]]:
		var a: float = n[0]
		var b: float = n[1]
		p.shape([a, rail_y(a) + 2, b - 5, rail_y(b), b - 5, beam_y(b) + 6, a, beam_y(a) + 6], Paper.tone("#472348"))
		p.shape([b - 5, rail_y(b), b + 1, rail_y(b) + 2, b + 1, beam_y(b) + 6, b - 5, beam_y(b) + 6], Paper.tone("#17113a"))
	# The top rail and its shade.
	var rail := Paper.ramp(Paper.tone("#5a2a4c"), Paper.tone("#411f42"), 898., 0., 1460., 0.)
	p.shape([898, rail_y(898) + 13, 1454, rail_y(1454) + 13, 1454, rail_y(1454) + 17, 898, rail_y(898) + 17], Paper.tone("#17113a"))
	p.shape([897, rail_y(897), 1456, rail_y(1456), 1456, rail_y(1456) + 13.5, 897, rail_y(897) + 13.5], rail)
	p.shape([897, rail_y(897), 1456, rail_y(1456), 1456, rail_y(1456) + 2.2, 897, rail_y(897) + 2.2], Paper.tone("#6f4078", "#b8624f", HALL * .8))
	# The floor beam.
	p.shape([869, 382, 1452, 361, 1452, 372, 940, 388, 869, 387], Paper.tone("#140f33"))
	p.shape([869, beam_y(869), 1452, beam_y(1452), 1452, beam_y(1452) + 20, 869, beam_y(869) + 21], Paper.ramp(Paper.tone("#43224f"), Paper.tone("#371c44"), 869., 0., 1452., 0.))
	p.shape([869, beam_y(869), 1452, beam_y(1452), 1452, beam_y(1452) + 2, 869, beam_y(869) + 2], Paper.tone("#6c4078"))


static func _brackets(p: Paper) -> void:
	for b in [[894., 380., 1.], [1135., 372., .88]]:
		var x: float = b[0]
		var y: float = b[1]
		var k: float = b[2]
		p.shape([x + 22 * k, y - 2, x + 62 * k, y + 2, x + 61 * k, y + 98 * k, x + 34 * k, y + 99 * k, x + 27 * k, y + 93 * k], Paper.tone("#17113a"))
		p.shape(
			Paper.join([
				[x, y + 12 * k], Paper.curve([x, y + 12 * k, x + 17 * k, y + 36 * k, x + 26 * k, y + 64 * k, x + 27 * k, y + 93 * k], 5),
				[x + 49 * k, y + 93 * k], Paper.curve([x + 49 * k, y + 93 * k, x + 49 * k, y + 56 * k, x + 41 * k, y + 28 * k, x + 23 * k, y + 8 * k], 5)
			]),
			Paper.ramp(Paper.tone("#4b2550"), Paper.tone("#361c44"), x, y, x + 50., y + 90.)
		)
		p.shape([x - 1, y - 2, x + 23 * k, y - 2, x + 23 * k, y + 13 * k, x - 1, y + 13 * k], Paper.tone("#552a56"))
