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


## A plain pointed arch.
static func pointed(c: float, half: float, foot: float, spring: float, apex: float) -> PackedVector2Array:
	var rise := spring - apex
	var left := Paper.join([
		[c - half, foot], Paper.curve([c - half, spring, c - half * .93, spring - rise * .30, c - half * .70, spring - rise * .58, c - half * .36, spring - rise * .82, c, apex], 5)
	])
	var out := left.duplicate()
	for i in range(left.size() - 2, -1, -1):
		out.append(Vector2(2. * c - left[i].x, left[i].y))
	return out


## The doorway on the night at the end of the room, cut in the near face of the
## wall. DEEP is how the far face of it shifts from where we stand.
const DEEP := Vector2(-13., 9.)
const FOOT := 372.

static func night_front() -> PackedVector2Array:
	return pointed(964., 39., FOOT, 134., 78.)


## What's really open: where the near and the far face agree.
static func night_hole() -> PackedVector2Array:
	var near := night_front()
	var back := Transform2D(0., DEEP) * near
	for i in back.size():
		back[i].y = minf(back[i].y, FOOT)
	return Geometry2D.intersect_polygons(near, back)[0]


## The wide arch the letter changes hands under.
static func _mouth() -> PackedVector2Array:
	return Paper.join([
		[1097, FOOT], Paper.curve([1097, 132, 1101, 115, 1113, 98, 1131, 82, 1152, 68.5, 1172, 55, 1184, 45, 1192, 35], 5),
		Paper.curve([1192, 35, 1201, 45, 1212, 56, 1219, 71, 1221, 86, 1220, 102], 5), [1221, FOOT]
	])


## Plaster by the lamp: brick red under the roof, orange where the light pools.
## Without it, dusk. Its hood leaves the top of the wall in the dark.
static func _plaster(at: Vector2) -> Paper.Tone:
	var y := at.y + (at.x - 1090.) * .03
	var hot := Color("#a94538").lerp(Color("#c65a3b"), smoothstep(40., 135., y))
	hot = hot.lerp(Color("#e57038"), smoothstep(125., 215., y)).lerp(Color("#f08340"), smoothstep(215., 300., y))
	hot = hot.lerp(Color("#c9614f"), .55 * (1. - smoothstep(985., 1060., at.x)))
	var cool := Color("#412f78").lerp(Color("#3b2a6e"), smoothstep(900., 1250., at.x)).lerp(Color("#3a2f86"), .5 * smoothstep(120., 330., at.y))
	return Paper.tone(cool, hot, HALL, -.86)


## Under the arch, brightest by the lamp itself.
static func _glow(at: Vector2) -> Paper.Tone:
	var d := (at - Vector2(1163., 112.)).length()
	var hot := Color("#ffa540").lerp(Color("#fb9038"), smoothstep(20., 95., d)).lerp(Color("#f08039"), smoothstep(95., 230., d))
	var cool := Color("#6f3e6e").lerp(Color("#84466a"), smoothstep(60., 320., at.y))
	return Paper.tone(cool, hot, HALL, 0.)


## The far wall on the right: the lamp hardly gets there.
static func _shade(at: Vector2) -> Paper.Tone:
	var cool := Color("#2b1d59").lerp(Color("#32247c"), smoothstep(40., 200., at.y)).lerp(Color("#2b2a8c"), smoothstep(200., 300., at.y))
	var bounce := (1. - smoothstep(1250., 1300., at.x)) * smoothstep(120., 270., at.y)
	return Paper.tone(cool, cool.lerp(Color("#3a2c7c"), .5).lerp(Color("#8a4858"), .62 * bounce), HALL, 0.)


static func room() -> Paper:
	var p := Paper.new()
	var roof := func(x: float) -> float: return 74. - (x - 898.) * .19
	var wall := Paper.pts([896, roof.call(896.), 1240, roof.call(1240.), 1240, FOOT, 896, FOOT])
	for piece in Geometry2D.clip_polygons(wall, night_front()):
		p.spread(piece, 22., _plaster)
	_night(p)
	p.spread([1236, roof.call(1236.), 1356, roof.call(1356.), 1356, FOOT, 1236, FOOT], 24., _shade)
	_lobes(p)
	p.spread(_mouth(), 20., _glow)
	_pier(p)
	# Low down, behind the screen, the lamplight pools on the foot of the wall.
	p.shape([1003, rail_y(1003.) + 7., 1356, rail_y(1356.) + 7., 1356, FOOT, 1003, FOOT], Paper.ramp(Paper.tone("#5d3868", "#f27b3a", HALL, .01), Paper.tone("#6b3f66", "#fd9a3c", HALL, .01), 1000., 0., 1100., 0.))
	p.shape([896, rail_y(896.) + 7., 1003, rail_y(1003.) + 7., 1003, FOOT, 896, FOOT], Paper.ramp(Paper.tone("#54346c", "#d9643f", HALL, .01), Paper.tone("#5d3868", "#f27b3a", HALL, .01), 896., 0., 1003., 0.))
	return p


## The doorway's jamb, blue-black at the top and warmer where the floor lights it.
static func _night(p: Paper) -> void:
	var jamb := func(at: Vector2) -> Paper.Tone:
		var cool := Color("#15174f").lerp(Color("#221f66"), smoothstep(100., 300., at.y))
		return Paper.tone(cool, cool.lerp(Color("#4b2b70"), smoothstep(110., 260., at.y)), HALL, 0.)
	for piece in Geometry2D.clip_polygons(night_front(), night_hole()):
		if not Geometry2D.triangulate_polygon(piece).is_empty():
			p.spread(piece, 24., jamb)


## The wide arch has an inner edge cut in lobes, which shows on its far side.
static func _lobes(p: Paper) -> void:
	var edge := Paper.join([
		[1190, FOOT, 1190, 60, 1210, 52], Paper.curve([1222, 60, 1231, 66, 1237, 75, 1238, 85.5], 4), Paper.curve([1242, 87, 1245, 92, 1243.4, 98.5], 3),
		Paper.curve([1247, 101.5, 1250, 107, 1250.5, 116], 3), [1250.5, FOOT]
	])
	p.spread(edge, 24., func(at: Vector2) -> Paper.Tone:
		var hot := Color("#bd5138").lerp(Color("#dd6a35"), smoothstep(56., 110., at.y)).lerp(Color("#ee8038"), smoothstep(110., 190., at.y))
		return Paper.tone(Color("#63386c").lerp(Color("#743f68"), smoothstep(60., 300., at.y)), hot, HALL, 0.))


## The pier beyond it with its capital, the small arch that springs from that,
## and a window of stars.
static func _pier(p: Paper) -> void:
	var dark := Paper.tone("#150f38", "#1d1338", HALL)
	# The next arch of the row: a dark edge, and the wall inside it.
	var outer := pointed(1304., 45., 88., 88., 33.)
	var inner := pointed(1304., 34., 88., 88., 46.)
	p.shape(outer, Paper.tone("#17103c", "#1e1540", HALL))
	p.spread(inner, 24., _shade)
	_stars(p, 1304., 23.5, 96., 58., 167.)
	# Three courses of stone.
	p.shape([1238.5, 84, 1271, 84, 1271, 90, 1245, 90.5], dark)
	p.shape([1245, 90.5, 1267, 90, 1267, 98.5, 1243.6, 98.5], Paper.ramp(Paper.tone("#3f2b78", "#7a4570", HALL), Paper.tone("#392673", "#4b2d78", HALL), 1244., 0., 1267., 0.))
	p.shape([1243.6, 98.5, 1271, 98.5, 1270, 109, 1250.5, 110], dark)
	# Its shaft turns away from the lamp.
	p.shape([1250.5, 109.5, 1269, 109, 1269, FOOT, 1250.5, FOOT], Paper.ramp(Paper.tone("#35256f", "#45296d", HALL), Paper.tone("#33257a", "#6d3d62", HALL), 0., 110., 0., 280.))
	p.shape([1269, 109, 1275, 109, 1275, FOOT, 1269, FOOT], Paper.tone("#241a5e", "#28194f", HALL))


## Eight-pointed stars cut from a board, set cornerwise. What's left between
## them makes crosses.
static func _stars(p: Paper, c: float, half: float, spring: float, apex: float, foot: float) -> void:
	var outline := pointed(c, half, foot, spring, apex)
	p.shape(outline, Paper.ramp(Paper.tone("#1f1448", "#43234f", HALL), Paper.tone("#1f1448", "#4d284c", HALL), 0., apex, 0., foot))
	var inside: PackedVector2Array = Geometry2D.offset_polygon(outline, -1.6, Geometry2D.JOIN_MITER)[0]
	var pitch := 9.9
	var star := PackedVector2Array()
	for k in 16:
		star.append(Vector2(6.55 if k % 2 == 0 else 5.02, 0.).rotated(TAU * k / 16.))
	var amber := func(at: Vector2) -> Paper.Tone:
		var hot := Color("#ffb04a").lerp(Color("#f58c38"), smoothstep(10., 62., (at - Vector2(c - 4., 118.)).length()))
		return Paper.tone(Color("#70406c").lerp(Color("#7d466c"), smoothstep(apex, foot, at.y)), hot, HALL, 0.)
	p.mask = inside
	for j in 24:
		for i in range(-3, 4):
			if posmod(i + j, 2) == 0:
				var at := Vector2(c + i * pitch, apex + 4. + j * pitch)
				p.place = Transform2D(0., at)
				p.shape(star, amber.call(at))
	p.mask = PackedVector2Array()
	p.place = Transform2D.IDENTITY
	p.shape([c - half - 2., foot - .6, c + half + 2., foot - .6, c + half + 2., foot + 3.4, c - half - 2., foot + 3.4], Paper.tone("#231755", "#5b3260", HALL))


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
	var front := Paper.ramp(Paper.tone("#512756"), Paper.tone("#3b1e4a"), x - 10., 100., x + 26., 360.)
	var lit := Paper.tone("#5a2d5e")
	var dark := Paper.tone("#17113a", "#32193a", HALL)
	var y := lift
	# Brackets at the head. The right one would stand in front of the window.
	if x < 1000.:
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
	var screen := Paper.ramp(Paper.tone("#231540", "#331b46", HALL * .8), Paper.tone("#20133c", "#2d1842", HALL * .8), 900., 0., 1440., 0.)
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
		p.shape([a, rail_y(a) + 2, b - 5, rail_y(b), b - 5, beam_y(b) + 6, a, beam_y(a) + 6], Paper.tone("#432556"))
		p.shape([b - 5, rail_y(b), b + 1, rail_y(b) + 2, b + 1, beam_y(b) + 6, b - 5, beam_y(b) + 6], Paper.tone("#17113a"))
	# The top rail and its shade.
	var rail := Paper.ramp(Paper.tone("#4f2857"), Paper.tone("#3c1f4a"), 898., 0., 1460., 0.)
	p.shape([898, rail_y(898) + 13, 1454, rail_y(1454) + 13, 1454, rail_y(1454) + 17, 898, rail_y(898) + 17], Paper.tone("#17113a"))
	p.shape([897, rail_y(897), 1456, rail_y(1456), 1456, rail_y(1456) + 13.5, 897, rail_y(897) + 13.5], rail)
	p.shape([897, rail_y(897), 1456, rail_y(1456), 1456, rail_y(1456) + 2.2, 897, rail_y(897) + 2.2], Paper.tone("#6f4078", "#b8624f", HALL * .8))
	# The floor beam.
	p.shape([869, 382, 1452, 361, 1452, 372, 940, 388, 869, 387], Paper.tone("#140f33"))
	p.shape([869, beam_y(869), 1452, beam_y(1452), 1452, beam_y(1452) + 20, 869, beam_y(869) + 21], Paper.ramp(Paper.tone("#432454"), Paper.tone("#371d48"), 869., 0., 1452., 0.))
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
