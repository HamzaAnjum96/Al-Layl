extends Node2D
## A Ferris wheel on the waterfront, between the lamp post and the lantern.
## It turns once in six minutes, too slowly to see at a glance; through the
## scope its gondolas creep round, each hanging plumb from its pivot with
## its cabin lit when someone rides it. LEDs on the rim and the spokes run a
## show on the stage clock: a rainbow turning round the wheel, colours
## wiping round it one after another, a pinwheel, rings running out from
## the hub and a field of slow twinkles, each fading into the next. Nothing
## in it flashes, and reduced flashes holds the twinkles steady. Lightning
## lifts the steel. The A-frame is painted with the towers, so the
## waterfront's rooflines hide its feet; the turning parts and the lights
## are planes over the towers that redraw only while the wheel is in sight.
## Rounds pass it by.
const Sight := preload("res://missions/tokyo/sight.gd")
## The hub and the rim's outer and inner chords, in the towers' units. The
## gondolas hang from pivots on the outer chord.
const HUB := Vector2(78., 323.)
const RIM := 27.
const INNER := 25.4
const SPOKES := 16
const CARS := 24
## Seconds for one turn.
const TURN := 360.
## Where the A-frame's legs meet the ground behind the waterfront, and how
## far each foot stands out from under the hub.
const FEET := 430.
const SPLAY := 16.
## How far a cabin hangs below its pivot, and its size.
const HANG := .9
const CAB := Vector2(2.5, 2.8)
## Everything the turning parts can paint over: the rim, the cabins hanging
## below it and the glow round them.
const REACH := Rect2(HUB.x - 40., HUB.y - 40., 80., 80.)
## The LEDs: how many round the rim and along each spoke.
const LEDS := 96
const STUDS := 6
## The show: how long each programme runs and how long each takes to fade
## into the next.
const SHOW := 14.
const FADE := 1.8
enum Programme { RAINBOW, WIPE, PINWHEEL, RINGS, STARS }
const PROGRAMMES := 5
## How long one colour takes to wipe round, how soft its front is, and the
## colours in turn.
const LAP := 3.5
const EDGE := .12
const WIPES := [Color("ff5d7a"), Color("ffc65c"), Color("5cf0c0"), Color("6aa8ff"), Color("c58cff")]
const PINK := Color("ff6fb8")
const CYAN := Color("5fe6ff")
const GOLD := Color("ffd27a")
const EMBER := Color("ff8a4c")
const ICE := Color("a8d8ff")
## Steel lit from below by the city, the cable spokes, the cabins' liveries
## and the light inside them.
const STEEL := Color("3a4e8c")
const CABLE := Color("31427c")
const LIVERY := [Color("a8475a"), Color("c0903c"), Color("3a8a6e"), Color("4570b8")]
const WARM := Color(1., .84, .6)
const COOL := Color(.66, .8, 1.)
## The low mist over the waterfront, as the towers paint it.
const MIST := Color("4d66a9")
const AURA := preload("res://src/lighting/aura.png")
var frame := Frame.new()
var cars := Cars.new()
var lights := Lights.new()
var t := 0.
var flash := 0.
var reduced := false
## The LEDs' segments on the turning wheel, round its hub: their ends, the
## angle of each one's middle, its reach from the hub and how bright it
## burns. The rim's come first, then each spoke's in turn.
var _ends := PackedVector2Array()
var _angles := PackedFloat32Array()
var _reaches := PackedFloat32Array()
var _burns := PackedFloat32Array()
## The soft halo under the LEDs: the rim's segments, then one along each
## spoke.
var _halo := PackedVector2Array()
## When the cabins and the lights were last drawn, and where the wheel had
## turned to.
var _cars_turn := INF
var _cars_flash := -1.
var _lit_at := -INF
var _lit_calm := false


func _ready() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	lights.material = add
	for part in [frame, cars, lights]:
		part.wheel = self
		add_child(part)
	frame.position = HUB
	lights.position = HUB
	for i in LEDS:
		var a0 := TAU * i / LEDS
		var a1 := TAU * (i + .82) / LEDS
		_ends.append(Vector2.from_angle(a0) * (RIM + .3))
		_ends.append(Vector2.from_angle(a1) * (RIM + .3))
		_angles.append((a0 + a1) * .5)
		_reaches.append(1.)
		_burns.append(1.)
	_halo.append_array(_ends)
	for s in SPOKES:
		var a := TAU * s / SPOKES
		var along := Vector2.from_angle(a)
		for j in STUDS:
			var r0 := 3.4 + (INNER - 4.) * j / STUDS
			var r1 := 3.4 + (INNER - 4.) * (j + .7) / STUDS
			_ends.append(along * r0)
			_ends.append(along * r1)
			_angles.append(a)
			_reaches.append((r0 + r1) * .5 / RIM)
			_burns.append(.85)
		_halo.append(along * 3.4)
		_halo.append(along * (INNER - .6))


## The steel turns as one piece. The cabins redraw once the wheel has
## turned them a quarter of a pixel on screen, or lightning changes; the
## lights at most thirty times a second. Nothing redraws out of sight.
func present(at: float, strike: float, calm: bool) -> void:
	t = at
	flash = strike
	reduced = calm
	var spin := turned(at)
	frame.rotation = spin
	lights.rotation = spin
	frame.modulate = Color(1. + 1.47 * strike, 1. + 1.06 * strike, 1. + .49 * strike)
	if not Sight.shown(self).intersects(REACH):
		return
	var zoom := get_global_transform_with_canvas().get_scale().x
	var moved := absf(angle_difference(_cars_turn, spin)) if _cars_turn != INF else INF
	if moved * RIM * zoom >= .25 or absf(strike - _cars_flash) > .04:
		_cars_turn = spin
		_cars_flash = strike
		cars.queue_redraw()
	if absf(at - _lit_at) >= 1. / 30. or calm != _lit_calm:
		_lit_at = at
		_lit_calm = calm
		lights.queue_redraw()


## Redraw for a new crop of a frozen stage.
func invalidate_view() -> void:
	frame.queue_redraw()
	cars.queue_redraw()
	lights.queue_redraw()


static func hashed(x: float) -> float:
	return fposmod(sin(x * 12.9898 + 78.233) * 43758.5453, 1.)


## How far the wheel has turned at a time, in radians.
static func turned(at: float) -> float:
	return TAU * fposmod(at / TURN, 1.)


## Where a gondola's pivot is at a time.
static func pivot(car: int, at: float) -> Vector2:
	return HUB + Vector2.from_angle(turned(at) + TAU * car / CARS) * RIM


## The middle of a gondola's cabin at a time, plumb below its pivot.
static func cabin(car: int, at: float) -> Vector2:
	return pivot(car, at) + Vector2(0., HANG + CAB.y * .5)


## Whether anyone rides a gondola, so its cabin is lit warm. An empty one
## shows only a faint cold light.
static func riding(car: int) -> bool:
	return hashed(car * 3.7 + 1.1) > .22


## The low mist over the waterfront at a height, as the towers paint it.
static func mist(y: float) -> float:
	return .57 * clampf((y - 331.) / 148., 0., 1.)


## Which programme runs at a time, which comes next, and how far the fade
## into the next has got.
static func programme(at: float) -> Vector3:
	var u := fposmod(at, SHOW * PROGRAMMES)
	var k := floori(u / SHOW)
	return Vector3(k, (k + 1) % PROGRAMMES, smoothstep(SHOW - FADE, SHOW, u - k * SHOW))


## An LED's colour at a time, with its brightness in the alpha: at a turn
## round the wheel, measured on the stage clockwise from the top from 0 to
## 1, and a reach from the hub, 0 at the hub and 1 at the rim. Each LED
## twinkles on its own beat, keyed by where it sits on the wheel.
static func led(at: float, turn: float, reach: float, calm := false, key := -1.) -> Color:
	return lit(programme(at), at, turn, reach, calm, key)


## The same for a programme already looked up, so a frame of the show asks
## the timetable once.
static func lit(plan: Vector3, at: float, turn: float, reach: float, calm: bool, key := -1.) -> Color:
	if key < 0.:
		key = floorf(turn * LEDS) * 1.7 + floorf(reach * STUDS) * 31.3
	var now := _show(int(plan.x), at, turn, reach, calm, key)
	if plan.z <= 0.:
		return now
	return now.lerp(_show(int(plan.y), at, turn, reach, calm, key), plan.z)


static func _show(kind: int, at: float, turn: float, reach: float, calm: bool, key: float) -> Color:
	match kind:
		Programme.RAINBOW:
			return Color.from_hsv(fposmod(turn - at * .045 + reach * .12, 1.), .7, 1., .8)
		Programme.WIPE:
			# Each colour wipes round from the top over the one before it,
			# its soft front starting just short of the top and finishing
			# just past it, so one lap hands on to the next unbroken.
			var lap := at / LAP
			var n := floori(lap)
			var front := (lap - n) * (1. + EDGE) - EDGE
			var behind := 1. - smoothstep(front, front + EDGE, turn)
			var was: Color = WIPES[(n + WIPES.size() - 1) % WIPES.size()]
			return Color(was.lerp(WIPES[n % WIPES.size()], behind), .78)
		Programme.PINWHEEL:
			var arm := fposmod(turn * 4. + reach * .9 - at * .32, 1.)
			var lit := smoothstep(0., .12, arm) * (1. - smoothstep(.42, .56, arm))
			return Color(PINK.lerp(CYAN, reach), .16 + .7 * lit)
		Programme.RINGS:
			var ring := fposmod(reach * 2.2 - at * .55, 1.)
			var lit := 1. - smoothstep(0., .24, minf(ring, 1. - ring))
			return Color(EMBER.lerp(GOLD, lit).lerp(Color.WHITE, .25 * lit), .22 + .7 * lit)
	# Slow twinkles, each LED on its own beat.
	var phase := hashed(key)
	var glint := .4 if calm else pow(.5 + .5 * sin(at * (1.1 + phase) + phase * TAU), 6.)
	return Color(ICE.lerp(Color.WHITE, glint), .16 + .66 * glint)


## The colour the whole show adds up to at a time, and how bright it is
## on average, sampled round the rim: the light the wheel throws on the
## wet road below it.
static func glow(at: float, calm := false) -> Color:
	var plan := programme(at)
	var total := Color(0., 0., 0., 0.)
	for i in 16:
		var c := lit(plan, at, (i + .5) / 16., 1., calm, i * 6.1)
		total += Color(c.r * c.a, c.g * c.a, c.b * c.a, c.a)
	var weight := maxf(total.a, .01)
	return Color(total.r / weight, total.g / weight, total.b / weight, total.a / 16.)


## The steel's colour, lifted by lightning.
static func steel(strike: float) -> Color:
	return STEEL.lerp(Color(.78, .84, 1.), .6 * clampf(strike, 0., 1.))


## The steel, drawn once round the hub and turned as one piece: cable
## spokes in crossed pairs, the rim's two chords and their zigzag truss, and
## the hub. Lightning lifts it through its modulation.
func paint_frame(item: CanvasItem) -> void:
	var lines := PackedVector2Array()
	for s in SPOKES:
		var a := TAU * s / SPOKES
		for side: float in [-1., 1.]:
			lines.append(Vector2.from_angle(a + side * .5) * 2.3)
			lines.append(Vector2.from_angle(a - side * .05) * INNER)
	item.draw_multiline(lines, Color(CABLE, .8), .12, true)
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var truss := PackedVector2Array()
	for i in LEDS + 1:
		var a := TAU * i / LEDS
		outer.append(Vector2.from_angle(a) * RIM)
		inner.append(Vector2.from_angle(a) * INNER)
	for i in LEDS:
		truss.append(inner[i] if i % 2 == 0 else outer[i])
		truss.append(outer[i + 1] if i % 2 == 0 else inner[i + 1])
	item.draw_multiline(truss, Color(STEEL, .7), .13, true)
	item.draw_polyline(outer, STEEL, .34, true)
	item.draw_polyline(inner, STEEL, .26, true)
	item.draw_circle(Vector2.ZERO, 2.6, STEEL.darkened(.3), true, -1., true)
	item.draw_arc(Vector2.ZERO, 2.45, 0., TAU, 24, STEEL.lightened(.3), .3, true)
	item.draw_circle(Vector2.ZERO, .95, STEEL.lightened(.2), true, -1., true)


## The cabins hanging plumb from their pivots by short yokes, each in its
## livery, lit warm where someone rides and faintly cold where no one does.
func paint_cars(item: CanvasItem) -> void:
	var metal := steel(flash)
	var yokes := PackedVector2Array()
	var xy := PackedVector2Array()
	var tints := PackedColorArray()
	var tri := PackedInt32Array()
	var w := CAB.x * .5
	var h := CAB.y * .5
	var c := .32 * w
	var outline := [
		Vector2(-w + c, -h), Vector2(w - c, -h), Vector2(w, -h + c), Vector2(w, h - c),
		Vector2(w - c, h), Vector2(-w + c, h), Vector2(-w, h - c), Vector2(-w, -h + c),
	]
	var lift := .35 * clampf(flash, 0., 1.)
	for car in CARS:
		var hook := pivot(car, t)
		var mid := cabin(car, t)
		var haze := mist(mid.y)
		yokes.append(hook)
		yokes.append(mid - Vector2(0., h))
		var paint: Color = LIVERY[car % LIVERY.size()].darkened(.25)
		paint = paint.lerp(MIST, haze).lerp(Color(.8, .85, 1.), lift)
		var base := xy.size()
		for v: Vector2 in outline:
			xy.append(mid + v)
			tints.append(paint)
		for k in range(1, 7):
			tri.append_array(PackedInt32Array([base, base + k, base + k + 1]))
		# The windows, a band across the cabin's upper half.
		var glass := WARM if riding(car) else COOL
		glass = paint.lerp(glass, (.75 if riding(car) else .22) * (1. - haze))
		var top := mid + Vector2(-w * .72, -h * .6)
		base = xy.size()
		xy.append_array(PackedVector2Array([top, top + Vector2(w * 1.44, 0.), top + Vector2(w * 1.44, h * .68), top + Vector2(0., h * .68)]))
		for k in 4:
			tints.append(glass)
		tri.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
	item.draw_multiline(yokes, Color(metal, .9), .16, true)
	RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), tri, xy, tints)


## The LEDs on the rim and the spokes, drawn round the hub on the turning
## wheel, with a soft halo under each strip and the glow the wheel throws
## round itself, all added over what lies behind.
func paint_lights(item: CanvasItem) -> void:
	var spin := turned(t)
	var count := _angles.size()
	var colors := PackedColorArray()
	colors.resize(count)
	var total := Color(0., 0., 0., 0.)
	var plan := programme(t)
	for i in count:
		var screen := _angles[i] + spin
		var c := lit(plan, t, fposmod(screen / TAU + .25, 1.), _reaches[i], reduced, i * 1.7)
		c.a *= _burns[i] * (1. - mist(HUB.y + sin(screen) * RIM * _reaches[i]))
		colors[i] = c
		if i < LEDS:
			total += Color(c.r * c.a, c.g * c.a, c.b * c.a, c.a)
	var weight := maxf(total.a, .01)
	var shade := Color(total.r / weight, total.g / weight, total.b / weight)
	var ext := Vector2(RIM + 12., RIM + 12.)
	item.draw_texture_rect(AURA, Rect2(-ext, ext * 2.), false, Color(shade, .3 * total.a / LEDS))
	var halo := PackedColorArray()
	halo.resize(LEDS + SPOKES)
	for i in LEDS:
		halo[i] = Color(colors[i], colors[i].a * .2)
	for s in SPOKES:
		var mean := Color(0., 0., 0., 0.)
		for j in STUDS:
			mean += colors[LEDS + s * STUDS + j]
		mean /= STUDS
		halo[LEDS + s] = Color(mean, mean.a * .2)
	item.draw_multiline_colors(_halo, halo, 1.5, false)
	item.draw_multiline_colors(_ends, colors, .46, true)


## The steel, drawn once and turned by the wheel.
class Frame:
	extends Node2D
	var wheel

	func _draw() -> void:
		wheel.paint_frame(self)


## The cabins, redrawn as the wheel carries them round.
class Cars:
	extends Node2D
	var wheel

	func _draw() -> void:
		wheel.paint_cars(self)


## The LEDs, painted by the wheel and added over what lies behind.
class Lights:
	extends Node2D
	var wheel

	func _draw() -> void:
		wheel.paint_lights(self)
