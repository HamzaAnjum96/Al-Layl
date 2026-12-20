extends "res://missions/tokyo/spatter_layer.gd"
## Rain meeting the open tops of the street. Each exposed roof, rail and
## ledge throws a small crown of beads where a drop lands, the viaduct's
## deck sheds drips across the mouth of the arcade, and the wet edges catch
## a cold glint when lightning lights the bay. Every splash is a function of
## the stage clock, so a pause, a seek or a replay shows the same water.
## Interactive props stay dry: no splash may single out something to shoot.
##
## This node paints the planes in front of the cast: the inn's rails and
## roofs, the stair rails, the parapet and the deck drips. Three siblings,
## placed by the stage, paint the stair roofs behind the cast, the counter's
## tiles above the diners, and the truss and moving train roofs inside the
## viaduct.
const Layer := preload("res://missions/tokyo/spatter_layer.gd")
const INN := preload("res://missions/tokyo/inn.gd")
const STAIRS := preload("res://missions/tokyo/gallery_ink.gd")
const COACH := preload("res://missions/tokyo/viaduct_coach.gd")
const LIFE := .26
const BEADS := 900.
const FALL := 1422.
const WIND := -.31
const COOL := Color(.47, .62, 1.)
const AMBER := Color(1., .63, .27)
const NEON_RED := Color(1., .3, .24)
const CORAL := Color(1., .4, .5)
enum { LINE, INN_ROOF, HIP, TILES }
enum { PLAIN, TRUSS, PARAPET }
# Water collects along the deck's drip edge between the piers and leaves
# it at the same places every time: x, period, phase.
const DRIPS := [
	Vector3(-236., 1.73, .12), Vector3(-92., 2.11, .58), Vector3(148., 1.37, .31),
	Vector3(197., 1.91, .77), Vector3(241., 1.52, .05), Vector3(309., 2.27, .46),
	Vector3(362., 1.64, .89), Vector3(418., 1.29, .63), Vector3(466., 1.98, .24),
]
const DECK := 511.
const KERB := 731.
# One stretch of exposed surface. Rain lands anywhere on it, at a rate
# set by how much open sky it sees.
class Strip:
	var shape := 0
	var trim := 0
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var params := Vector4.ZERO
	var span := Vector2(0., 1.)
	var rate := 0.
	var size := 1.
	var row := -1
	var spill := 1.
	var open := 1.
	var bounds := Rect2()
	var seed := 0.
	# Each landing slot's cycles per second and phase, fixed at build.
	var beats := PackedFloat32Array()
	var phases := PackedFloat32Array()

	func clock() -> void:
		var slots := ceili(rate * .62)
		beats.resize(slots)
		phases.resize(slots)
		for j in slots:
			beats[j] = 1. / (.45 + .34 * fposmod(j * .7548 + seed, 1.))
			phases[j] = fposmod(j * .5698 + seed * .31, 1.)


var train := Layer.new()
## Carriage roofs are lit so brightly that added light vanishes on them.
## This subtractive layer, under the train's splashes, dents the sheen
## where each drop lands, so the crown has something dark to rise out of.
var dent := Layer.new()
var back := Layer.new()
var awning := Layer.new()
var _stage
var _t := -1.
var _flash := 0.
var _perched := true
var _room_x := 0.
var _lamps := PackedFloat32Array()
var _blade := 1.
var _bulbs := Vector4.ONE
var _ramen := 1.
var _fixtures := Vector4.ONE
var _pole := Vector3.ZERO
var _lit := {}
var _lit_state := 0
var _front: Array[Strip] = []
var _back: Array[Strip] = []
var _tiles: Array[Strip] = []
var _steel: Array[Strip] = []
var _roofs: Array[Strip] = []


func _init() -> void:
	painter = _paint_front
	train.painter = _paint_train
	dent.painter = _paint_dents
	back.painter = _paint_back
	awning.painter = _paint_awning
	# The inn's balcony rails sit under deep eaves and see little rain. The
	# pine's trunk stands in front of the first rail's left end.
	_front.append(_line(V(985, 175), V(1138, 175), 3., 0, .35))
	_front.append(_line(V(1236, 175), V(1538, 175), 3., 0, .35))
	_front.append(_line(V(920, 521), V(1536, 521), 3.2, 2, .4))
	# The top roof clears the pine's pads from x 1125. The karaoke blade
	# covers the right end of the upper pent roof.
	_front.append(_inn_roof(1044, 1561, 72, 45, 1125, 1542, -1, 1.))
	_front.append(_inn_roof(894, 1561, 242, 26, 906, 1515, 0, .5))
	_front.append(_inn_roof(898, 1552, 414, 20, 910, 1540, 1, .55))
	# The stair rails, up to the inn's corner post.
	for piece in STAIRS.STEPS:
		var a: Vector2 = piece[0]
		var b: Vector2 = piece[1]
		if b.x < a.x:
			var swap := a
			a = b
			b = swap
		var lift := (b - a).normalized().orthogonal() * 2.3
		if lift.y > 0.:
			lift = -lift
		b = a.lerp(b, minf(1., (905. - a.x) / (b.x - a.x)))
		_front.append(_line(a + V(0, -35) + lift, b + V(0, -35) + lift, 4.5, -1, .8))
	# The parapet up to the stair's first landing.
	_front.append(_line(V(-383, 454.1), V(526, 454.1), 6.5, -1, 1.))
	_front[-1].trim = PARAPET
	# Stair roofs. The inn covers the right end of the third; the flight
	# crosses the canopy over the stair foot, so that one stays out.
	_back.append(_hip(638, 808, 133, 39, 0., 1.))
	_back.append(_hip(527, 683, 231, 43, 0., 1.))
	_back.append(_hip(774, 925, 107, 28, 0., (890. - 774.) / 151.))
	_back.append(_hip(543, 637, 343, 11, 0., 1.))
	# The front two rows of kawara. The inn's slab hides the back row and
	# the ramen blade covers the left end.
	var tiles := Strip.new()
	tiles.shape = TILES
	tiles.span = Vector2((912. - 905.) / 655., 1.)
	tiles.rate = 12. * 6.4
	tiles.row = 2
	tiles.spill = .45
	tiles.bounds = Rect2(905, 556, 657, 26)
	tiles.seed = 7.3
	_tiles.append(tiles)
	# The truss's top flange, open to the sky along its whole length.
	_steel.append(_line(V(-375, 357), V(555, 357), 6., -1, 1.))
	_steel[0].trim = TRUSS
	for serial in 3:
		var roof := Strip.new()
		roof.rate = 9. * 7.4
		roof.seed = 13.7 + serial * 5.1
		_roofs.append(roof)
	for strip in _front + _back + _tiles + _steel + _roofs:
		strip.clock()


func _ready() -> void:
	for layer in [self, train, back, awning]:
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		layer.material = add
	var sub := CanvasItemMaterial.new()
	sub.blend_mode = CanvasItemMaterial.BLEND_MODE_SUB
	dent.material = sub


func _line(a: Vector2, b: Vector2, density: float, row: int, open: float) -> Strip:
	var strip := Strip.new()
	strip.a = a
	strip.b = b
	strip.rate = density * a.distance_to(b) / 100.
	strip.row = row
	strip.open = open
	strip.size = .85 if open < .5 else 1.
	strip.bounds = Rect2(a, Vector2.ZERO).expand(b).grow(9.)
	strip.seed = fposmod(a.x * .0137 + a.y * .0291, 1.) * 61.
	return strip


func _inn_roof(left: float, right: float, base: float, rise: float, x0: float, x1: float, row: int, spill: float) -> Strip:
	var strip := Strip.new()
	strip.shape = INN_ROOF
	strip.params = Vector4(left, right, base, rise)
	strip.span = Vector2((x0 - left) / (right - left), (x1 - left) / (right - left))
	strip.rate = 14. * (x1 - x0) / 100.
	strip.row = row
	strip.spill = spill
	strip.bounds = Rect2(x0, base - rise - 22., x1 - x0, rise + 26.)
	strip.seed = fposmod(left * .0173 + base * .0311, 1.) * 47.
	return strip


func _hip(x: float, right: float, y: float, h: float, u0: float, u1: float) -> Strip:
	var strip := Strip.new()
	strip.shape = HIP
	strip.params = Vector4(x, right, y, h)
	strip.span = Vector2(u0, u1)
	strip.rate = 12. * (right - x) * (u1 - u0) / 100.
	strip.bounds = Rect2(x, y - h - 10., right - x, h + 14.)
	strip.seed = fposmod(x * .0217 + y * .0119, 1.) * 53.
	return strip


# Called after the viaduct, the inn, the stairs and the counter have
# presented this frame, so the coaches and every light are current.
func present(t: float, stage) -> void:
	_stage = stage
	var storm = stage.rail._bay.storm
	var flash: float = storm.flash
	if t == _t and flash == _flash:
		return
	_t = t
	_flash = flash
	_perched = t < stage.crows.launched + .2
	var inn = stage.district
	# Sample light positions at a third of the 18 px cache spacing. A swaying
	# lantern would otherwise discard every roof sample on every tick. Use
	# the same snapped positions for shading and lookup so seeks agree.
	_room_x = snappedf(inn._room.position.x, 6.)
	_lamps = PackedFloat32Array(inn._lamps)
	_blade = inn.blade
	_bulbs = stage.gallery._bulbs
	_ramen = stage.kitchen.ramen
	_fixtures = stage.kitchen.fixtures()
	var pole: Vector2 = stage.pole._at.snapped(Vector2(6., 6.))
	_pole = Vector3(pole.x, pole.y, stage.pole.power)
	var state := hash([_lamps, _blade, _bulbs, _ramen, _fixtures, _pole, _room_x])
	if state != _lit_state:
		_lit_state = state
		_lit.clear()
	invalidate_view()


# Photo mode can change the crop and detail without advancing the clock.
func invalidate_view() -> void:
	for layer in [self, train, dent, back, awning]:
		layer.queue_redraw()


func _paint_front(layer: Layer) -> void:
	var view := layer.view(14.)
	var detail := layer.detail()
	for strip in _front:
		_rain(layer, strip, view, detail)
	_glints(layer, _front)
	_drips(layer, view, detail)


func _paint_back(layer: Layer) -> void:
	var view := layer.view(14.)
	var detail := layer.detail()
	for strip in _back:
		_rain(layer, strip, view, detail)
	_glints(layer, _back)


func _paint_awning(layer: Layer) -> void:
	var view := layer.view(14.)
	var detail := layer.detail()
	for strip in _tiles:
		_rain(layer, strip, view, detail)
	_glints(layer, _tiles)


func _paint_train(layer: Layer) -> void:
	var view := layer.view(14.)
	var detail := layer.detail()
	for strip in _steel:
		_rain(layer, strip, view, detail)
	_glints(layer, _steel)
	if _stage == null:
		return
	for coach in _stage.rail.coaches:
		if coach.visible:
			_coach_roof(layer, coach, view, detail, false)


func _paint_dents(layer: Layer) -> void:
	if _stage == null:
		return
	var view := layer.view(14.)
	var detail := layer.detail()
	for coach in _stage.rail.coaches:
		if coach.visible:
			_coach_roof(layer, coach, view, detail, true)


# Deterministic arrivals. Each slot lands once per cycle at a place hashed
# from its cycle number; slots run at different periods so no two strips
# pulse together.
func _rain(layer: Layer, strip: Strip, view: Rect2, detail: int) -> void:
	if _t < 0. or not view.intersects(strip.bounds):
		return
	var beats := strip.beats
	var phases := strip.phases
	for j in range(0, beats.size(), 1 if detail > 0 else 3):
		var phase := _t * beats[j] + phases[j]
		var cycle := floorf(phase)
		var age := (phase - cycle) / beats[j]
		if age >= LIFE:
			continue
		# One hash per landing; its fractions place, size and shape it.
		var h := fposmod(sin(cycle * 12.9898 + j * 78.233 + strip.seed * 3.17) * 43758.5453, 1.)
		var at := _site(strip, lerpf(strip.span.x, strip.span.y, h), fposmod(h * 37.13, 1.))
		if at == Vector2.INF or not view.has_point(at):
			continue
		var tint := _lit_at(at, strip.row, strip.spill)
		if tint.a < .03:
			continue
		var s := strip.size * (.72 + .56 * fposmod(h * 91.7, 1.))
		_crown(layer, at, age, s, tint, 0., detail, fposmod(h * 13.37, 1.))


func _site(strip: Strip, u: float, v: float) -> Vector2:
	var c := strip.params
	match strip.shape:
		LINE:
			var at := strip.a.lerp(strip.b, u)
			if strip.trim == TRUSS:
				# The crows' perch, the signal head and the post caps.
				if _perched and at.x > 180. and at.x < 252.:
					return Vector2.INF
				if at.x > 399. and at.x < 425.:
					return Vector2.INF
				if absf(at.x + 252.5) < 9.5 or absf(at.x - 55.5) < 9.5:
					at.y = 349.
			elif strip.trim == PARAPET:
				# The heavy posts' caps stand proud of the top rail.
				if absf(fposmod(at.x - 1., 78.) - 39.) > 36.5:
					at.y = 451.7
			return at - Vector2(0, .25)
		INN_ROOF:
			var lift := -13. * pow(absf(2. * u - 1.), 8.)
			var eave := Vector2(lerpf(c.x, c.y, u), c.z + lift)
			var ridge := Vector2(lerpf(c.x + 19., c.y - 19., u), c.z - c.w + lift * .72)
			# One drop in six lands on the raised ridge cap. The karaoke
			# blade hangs in front of the lower roof's upswept corner.
			var at := ridge - Vector2(0, 7.4) if v > .84 else eave.lerp(ridge, .06 + v * 1.1)
			return Vector2.INF if INN.BLADE.grow(3.).has_point(at) else at
		HIP:
			var slant := c.w * .42
			var eave := Vector2(lerpf(c.x, c.y, u), c.z - minf(26., c.w * .54) * (u - .5) * (u - .5))
			var ridge := Vector2(lerpf(c.x + slant, c.y - slant, u), c.z - c.w + 2.)
			if v > .86:
				return Vector2(ridge.x, c.z - c.w - 2.9)
			return eave.lerp(ridge, .05 + v * 1.1)
		TILES:
			var x := lerpf(905., 1560., u)
			var k := pow(absf(x - 1233.) / 340., 12.) * 8.
			var f := .45 + .55 * v
			return Vector2(x, lerpf(558. - .28 * k, 578. - k, f))
	return Vector2.INF


# A drop meets the surface: a thin bright kiss where it flattens, a narrow
# sheet rising from the contact in a V, then two or three beads torn from
# its rim, each on its own short arc and leaning downwind. On a moving
# roof the whole crown slides back from the point of contact.
func _crown(layer: Layer, at: Vector2, age: float, s: float, tint: Color, slide: float, detail: int, seed: float) -> void:
	var k := age / LIFE
	var core := tint.lerp(Color.WHITE, .45)
	var strength := tint.a
	var c := at + Vector2(slide * age, 0)
	if k < .3:
		var f := 1. - k / .3
		var reach := (1.2 + 4. * k) * s
		layer.seg(c - Vector2(reach, 0), c + Vector2(reach * .8, 0), .6 * s, Color(core, strength * f))
	if detail == 0:
		return
	if k < .34:
		# The sheet is thin and torn: one wall stands taller than the other
		# and both lean downwind, so no two crowns share a shape.
		var rise := smoothstep(0., .2, k)
		var fade := .62 * strength * (1. - smoothstep(.1, .34, k))
		var tall := .7 + .6 * fposmod(seed * 5.3, 1.)
		for side in [-1., 1.]:
			var height := (tall if side < 0. else 1.7 - tall) * 3. * rise * s
			var tip := c + Vector2(side * (1. + 1.5 * rise) * s + WIND * 2.4 * rise, -height)
			layer.seg(c + Vector2(side * .4 * s, 0), tip, .36 * s, Color(core, fade))
	var count := 3 if detail > 1 else 2
	for i in count:
		var spin := fposmod(seed * 7.13 + i * .618, 1.)
		var pace := fposmod(seed * 3.71 + i * .377, 1.)
		var side := -1. if i == 0 else (1. if i == 1 else spin - .5)
		var flight := age - .015
		if flight < 0.:
			continue
		# The origin already travels with the crown. Only the trail needs
		# velocity in the carriage frame, including the slip over the roof.
		var vx := (side * (13. + 21. * spin) + WIND * 18.) * s
		var vy := -(60. + 40. * pace) * s
		var lift := vy * flight + .5 * BEADS * flight * flight
		if lift > 2. * s:
			continue
		var origin := c + Vector2(side * 1.5 * s, -2. * s)
		var head := origin + Vector2(vx * flight, lift)
		var tail := head - Vector2(vx + slide, vy + BEADS * flight) * .018
		var fade := strength * (1. - k * k) * (.75 + .25 * pace)
		layer.seg(tail, head, (.4 + .22 * pace) * s, Color(core, fade))


# Where a drop meets a carriage roof, in coach space: on the roof or on a
# cooler's lid, but never on the base of the motor car's collector. The
# contact sits just inside the roof's edge, on the carriage's depth plate,
# so the scope's focus keeps it sharp along with the train.
static func roof_site(serial: int, h: float) -> Vector2:
	var q := lerpf(6., 410. if serial == 0 else 437., h)
	if serial == COACH.MOTOR and q > 165. and q < 241.:
		return Vector2.INF
	var y := -6. if (q > 79. and q < 154.) or (q > 254. and q < 329.) else 0.
	return Vector2(q - 223., y + .9)


# A drop on a bright steel crest first interrupts the reflected sky. The
# dark oval opens below the contact. Two small bright lips split away
# from the crown before the sheen closes. Keep the rim on the same plate
# as the roof and use the same slip as the airborne beads.
func _coach_splash(layer: Layer, at: Vector2, age: float, s: float, slide: float,
		detail: int, dents: bool, lid: bool, seed: float) -> void:
	var c := at + Vector2(slide * age, 0.)
	var pressure := 1. - smoothstep(.025, .165, age)
	var travel := minf(1., age / .17)
	var spread := travel * (2. - travel)
	var radius := (2.4 + 4.7 * spread) * s
	if dents:
		if pressure <= 0.:
			return
		# On a cooler, the air slots behind the lid are already in shadow.
		var depth := .60 if lid else 1.
		var opacity := (.32 if detail == 0 else .91) * pressure * depth
		layer.patch(c + Vector2(0., .83), Vector2(radius, 1.86 * s),
			Color(.52, .48, .34, opacity))
		return
	var tint := _lit_at(at, -1, 1.)
	tint.a = minf(.88, tint.a * (1.19 if lid else 1.48))
	_crown(layer, at, age, s, tint, slide, detail, seed)
	if detail == 0 or pressure <= 0.:
		return
	var ice := tint.lerp(Color.WHITE, .61)
	var shine := tint.a * pressure
	# Put the thin glint on the upper edge of the dimple so the two
	# strokes survive separately at 2×. The wind tears the lower lip.
	layer.patch(c + Vector2(-.17 * radius, -.47), Vector2(radius, .97), Color(ice, .94 * shine))
	if detail > 1:
		layer.patch(c + Vector2(.68 * radius, .81), Vector2(.47 * radius, .67),
			Color(ice, .76 * shine))
	# The ragged tips tear away as the sheet folds back into the roof.
	var rise := smoothstep(0., .045, age)
	var sheet := 1. - smoothstep(.05, .115, age)
	for side: float in [-1., 1.]:
		var lift := (3.55 + side * (seed - .5) * 3.) * s * rise
		var tip := Vector2(.68 * side * radius + WIND * 5. * rise, -lift)
		if sheet > 0.:
			layer.seg(c + Vector2(.23 * side * radius, 0.), c + tip * sheet,
				.68 * s, Color(ice, .84 * shine * sheet))
		var flight := maxf(0., age - .045)
		var bead := tip + Vector2(0., flight * (-17. + .5 * BEADS * flight))
		layer.bead(c + bead, .58 * s, Color(ice, shine * rise))


func _coach_roof(layer: Layer, coach, view: Rect2, detail: int, dents: bool) -> void:
	var pose: Transform2D = coach.transform
	var span := Rect2(pose * Vector2(-223., -8.), Vector2.ZERO).expand(pose * Vector2(223., 0.)).grow(6.)
	if not view.intersects(span):
		return
	var serial: int = coach.serial
	var end := 410. if serial == 0 else 437.
	var roof := _roofs[serial]
	var seed := roof.seed
	var beats := roof.beats
	var phases := roof.phases
	var drift := -float(_stage.rail.direction)
	for j in range(0, beats.size(), 1 if detail > 0 else 3):
		var phase := _t * beats[j] + phases[j]
		var cycle := floorf(phase)
		var age := (phase - cycle) / beats[j]
		if age >= LIFE:
			continue
		var h := fposmod(sin(cycle * 12.9898 + j * 78.233 + seed * 3.17) * 43758.5453, 1.)
		var spot := roof_site(serial, h)
		if spot == Vector2.INF:
			continue
		var at := pose * spot
		if not view.has_point(at):
			continue
		var s := 1.08 * (.72 + .56 * fposmod(h * 91.7, 1.))
		# Keep the thinning contact on the panel where the drop landed.
		# Without the lip the backward slip paints the air between coaches.
		var x := spot.x + 223.
		var edge := 6.
		if spot.y < 0.:
			edge = 79. if x < 154. else 254.
		elif x > 329.:
			edge = 329.
		elif serial == COACH.MOTOR and x >= 241.:
			edge = 241.
		elif x > 154.:
			edge = 154.
		var slide := drift * minf(64., (x - edge) / .165)
		_coach_splash(layer, at, age, s, slide, detail, dents, spot.y < 0., fposmod(h * 13.37, 1.))
	if dents:
		return
	if _flash > .01:
		var glint := Color(.8, .88, 1., .5 * _flash)
		layer.seg(pose * Vector2(-217., -.4), pose * Vector2(end - 223., -.4), .7, glint)


# Water gathers on the deck's drip edge, swells to a bead, lets go and
# falls across the arcade's mouth, lit by the lamps beneath the line.
func _drips(layer: Layer, view: Rect2, detail: int) -> void:
	if _stage == null or view.end.y < DECK or view.position.y > KERB + 14.:
		return
	var drop := sqrt(2. * (KERB - DECK - 2.) / FALL)
	for spot in DRIPS:
		var x: float = spot.x
		if x < view.position.x - 20. or x > view.end.x + 20.:
			continue
		var period: float = spot.y
		# Age zero is the release. A fresh bead starts to swell immediately.
		var grow := fposmod(_t / period + spot.z - .62, 1.)
		# Street light includes moving coaches and independently breakable
		# lamps in the arcade. Only sample drips in the current crop.
		var light: Color = _stage._outside(Vector2(x, 640.))
		var peak := maxf(.001, maxf(light.r, maxf(light.g, light.b)))
		var hue := Color(light.r / peak, light.g / peak, light.b / peak)
		var strength := clampf(.25 + .75 * (peak - .5) / .6, .2, 1.)
		var bead := Vector2(x, DECK + .6 + 1.4 * grow * grow)
		layer.bead(bead, .45 + .85 * grow, Color(hue.lerp(Color.WHITE, .35), .55 * strength * grow))
		# The two most recent releases, falling or landing.
		for back_step in 2:
			var released := (grow + back_step) * period
			if released < drop:
				var y := DECK + 2. + .5 * FALL * released * released
				var head := Vector2(x + WIND * 79. * released * released, y)
				if not view.has_point(head):
					continue
				var speed := FALL * released
				var trail := minf(15., 1.2 + speed * .018)
				var ink := Color(hue.lerp(Color.WHITE, .3), .8 * strength)
				layer.seg(head - Vector2(WIND * .16, 1.).normalized() * trail, head, .82, ink)
				layer.bead(head, .95, ink)
			elif released < drop + .34:
				var splash := released - drop
				var land := Vector2(x + WIND * 79. * drop * drop, KERB + 2.2 * sin(x * .37))
				if not view.has_point(land):
					continue
				_ring(layer, land, splash / .34, Color(hue, .62 * strength))
				if splash < LIFE:
					_crown(layer, land, splash, 1.35, Color(hue, strength), 0., detail, fposmod(x * .13, 1.))


# A small ring on the wet paving where a drip lands.
func _ring(layer: Layer, at: Vector2, t: float, tint: Color) -> void:
	var r := lerpf(1.5, 9., 1. - (1. - t) * (1. - t))
	var fade := (1. - t) * (1. - .5 * t)
	var previous := at + Vector2(r, 0)
	for i in range(1, 13):
		var angle := TAU * i / 12.
		var p := at + Vector2(cos(angle) * r, sin(angle) * r * .22)
		var front := sin(angle) > 0.
		layer.seg(previous, p, .55, Color(tint, tint.a * fade * (1. if front else .55)))
		previous = p


# Lightning lights the bay: every open wet edge returns a thin cold line
# of sky for the length of the flash.
func _glints(layer: Layer, strips: Array[Strip]) -> void:
	if _flash < .01:
		return
	for strip in strips:
		var reach := _flash * (.12 + .5 * strip.open)
		match strip.shape:
			LINE:
				var cold := Color(.78, .86, 1., reach * _sky(strip.a.lerp(strip.b, .5)))
				layer.seg(strip.a + Vector2(0, -.3), strip.b + Vector2(0, -.3), .8, cold)
			INN_ROOF, HIP:
				var previous := _site(strip, strip.span.x, .9)
				var cold := Color(.78, .86, 1., reach * _sky(previous))
				for i in range(1, 13):
					var u := lerpf(strip.span.x, strip.span.y, i / 12.)
					var p := _site(strip, u, .9)
					# A ridge behind the karaoke sign returns the occlusion
					# sentinel. Keep it out of the triangle batch.
					if previous.is_finite() and p.is_finite():
						layer.seg(previous, p, 1., cold)
					previous = p
			TILES:
				var cold := Color(.78, .86, 1., .6 * reach)
				layer.seg(Vector2(912, 578.6), Vector2(1557, 578.6), .7, cold)


# Light changes slowly across a surface: sample it on a coarse grid.
func _lit_at(at: Vector2, row: int, spill: float) -> Color:
	var cell := Vector3i(floori(at.x / 18.), floori(at.y / 18.), row * 64 + roundi(spill * 20.))
	var known = _lit.get(cell)
	if known == null:
		known = _light(Vector2(cell.x * 18. + 9., cell.y * 18. + 9.), row, spill)
		_lit[cell] = known
	return known


func _sky(at: Vector2) -> float:
	var sky := 1. - smoothstep(130., 405., at.y)
	var city := 1. - smoothstep(461., 682., at.x)
	return .35 + .65 * maxf(sky, city)


func _catch(at: Vector2, source: Vector2, reach: float, power: float) -> float:
	if power <= 0.:
		return 0.
	var q := (at - source) * Vector2(1., .86) / reach
	return (1. - smoothstep(.015, 1., q.dot(q))) * power


# The light a splash catches: the cool sky and city glow, the bay whose
# glass stands behind or above it, and the practical lamps nearby. Alpha
# is how strongly the beads show.
func _light(at: Vector2, row: int, spill: float) -> Color:
	var open := maxf(1. - smoothstep(130., 405., at.y), 1. - smoothstep(461., 682., at.x))
	var weight := .3 + .45 * open
	var mix := COOL * weight
	var key := 0.
	if row >= 0 and not _lamps.is_empty():
		var local := at.x - _room_x
		var nearest := INF
		var slot := 3 * row
		for i in range(3 * row, 3 * row + 3):
			var d := absf(local - INN.LAMPS[i].get_center().x)
			if d < nearest:
				nearest = d
				slot = i
		var power: float = _lamps[slot] * spill * (1. - smoothstep(30., 200., nearest))
		mix += INN.PRACTICAL[slot] * power * 1.6
		weight += power * 1.6
		key = maxf(key, power)
	for i in 4:
		var power := _catch(at, STAIRS.LAMPS[i], 118., _bulbs[i])
		if power > 0.:
			mix += AMBER * power * 1.4
			weight += power * 1.4
			key = maxf(key, power)
	var lamp := _catch(at, Vector2(_pole.x, _pole.y), 168., _pole.z)
	var sign := _catch(at, Vector2(875, 647), 109., _ramen)
	var club := _catch(at, Vector2(1549, 303), 125., _blade)
	var lanterns := _catch(at, Vector2(965, 637), 111., _fixtures.x) + _catch(at, Vector2(1330, 637), 111., _fixtures.y)
	for pair in [[lamp, AMBER], [sign, NEON_RED], [club, CORAL], [lanterns, NEON_RED]]:
		var power: float = pair[0]
		if power > 0.:
			var hue: Color = pair[1]
			mix += hue * power * 1.3
			weight += power * 1.3
			key = maxf(key, power)
	var hue := mix / weight
	return Color(hue.r, hue.g, hue.b, clampf(.16 + .34 * open + .8 * key, 0., 1.))
