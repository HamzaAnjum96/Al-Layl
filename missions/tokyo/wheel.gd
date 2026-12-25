extends Node2D
## A Ferris wheel on the waterfront, between the lamp post and the lantern.
## It turns once in six minutes, too slowly to see at a glance; through the
## scope its gondolas creep round, each hanging plumb from its pivot with
## its cabin lit when someone rides it. LEDs on the rim and the spokes run a
## show on the stage clock: a rainbow turning round the wheel, colours
## wiping round it one after another, a pinwheel, rings running out from
## the hub and a field of slow twinkles, each fading into the next. Nothing
## in it flashes, and reduced flashes holds the twinkles steady. Lightning
## lifts the steel. The rain falling past the rim catches the light of the
## LEDs beside it. The A-frame is painted with the towers, so the
## waterfront's rooflines hide its feet; the turning parts and the lights
## are planes over the towers that redraw only while the wheel is in sight.
## Rounds pass it by.
const Sight := preload("res://missions/tokyo/sight.gd")
const Breeze := preload("res://src/air/breeze.gd")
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
## How far the show's light reaches into the rain off the rim, and how far
## off it, either way, a drop can be lit at all.
const SHINE := 1.7
const WET := 2.2
## The rain round the rim: how fast it falls, how far apart its lines
## stand, how far past the light its bands reach, how many drops fall in
## each unit of a band, how far a drop takes to come and go at a band's
## ends, and how long its streak is.
const FALL := 18.
const COLUMN := .7
const MARGIN := 3.
const DENSITY := .1
const EASE := 1.5
const STREAK := 1.6
## The street's rain, which leans left as it falls.
const WIND := -.31
## The rain is too fine to see through less of the scope than this, so it
## isn't drawn.
const FINE := 2.
## Each drop of the rain round the rim, worked out once: its line's middle
## off the hub, its band's top off the hub and length, how fast it runs
## down the band, where in its run it starts, and its key.
static var _drops: Array[PackedFloat32Array] = []
var frame := Frame.new()
var cars := Cars.new()
var lights := Lights.new()
var rain := Rain.new()
## The rim's LEDs as last painted, for the rain beside them.
var _rim := PackedColorArray()
var _rim_at := INF
var _rim_calm := false
var _rain_on := false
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
	rain.material = add
	for part in [frame, cars, lights, rain]:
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
		# Too fine to see at low power, the rain clears once and stays
		# undrawn.
		var fine := zoom >= FINE
		if fine or _rain_on:
			rain.queue_redraw()
		_rain_on = fine


## Redraw for a new crop of a frozen stage.
func invalidate_view() -> void:
	frame.queue_redraw()
	cars.queue_redraw()
	lights.queue_redraw()
	rain.queue_redraw()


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


## How far the rain leans across for each unit it falls. The gust reaches
## the wheel at its own place along the bay.
static func lean(at: float, calm := false) -> float:
	if calm:
		return WIND
	return -WIND * Breeze.flow(at, HUB.x) / .75


## Where the rain round the rim falls: in each line a little apart across
## the wheel, a short band where the line crosses the rim above the hub and
## another below it, or one band down the wheel's side where the two meet.
## Each band reaches MARGIN past where the light gives out. As (line's
## middle off the hub, top off the hub, foot off the hub, drops in it).
static func bands() -> Array[Vector4]:
	var out: Array[Vector4] = []
	var outer := RIM + WET
	var inner := RIM - WET
	var lines := ceili(outer / COLUMN)
	for c in range(-lines, lines):
		var lo := c * COLUMN
		var hi := lo + COLUMN
		var near := 0. if lo < 0. and hi > 0. else minf(absf(lo), absf(hi))
		var far := maxf(absf(lo), absf(hi))
		if near >= outer:
			continue
		var top := sqrt(outer * outer - near * near) + MARGIN
		var hole := sqrt(maxf(0., inner * inner - far * far)) - MARGIN
		var middle := lo + COLUMN * .5
		var spans := PackedVector2Array([Vector2(-top, top)])
		if hole > 0.:
			spans = PackedVector2Array([Vector2(-top, -hole), Vector2(hole, top)])
		for span in spans:
			out.append(Vector4(middle, span.x, span.y, maxf(1., roundf((span.y - span.x) * COLUMN * DENSITY))))
	return out


## Every drop of the rain round the rim, worked out once.
static func drops() -> Array[PackedFloat32Array]:
	if _drops.is_empty():
		var lines := PackedFloat32Array()
		var tops := PackedFloat32Array()
		var lengths := PackedFloat32Array()
		var rates := PackedFloat32Array()
		var starts := PackedFloat32Array()
		var keys := PackedFloat32Array()
		var each := bands()
		for b in each.size():
			var band := each[b]
			for j in int(band.w):
				var key := b * 3.17 + j * 1.31 + 5.
				lines.append(band.x)
				tops.append(band.y)
				lengths.append(band.z - band.y)
				rates.append(FALL * (.85 + .3 * hashed(key + 4.1)) / (band.z - band.y))
				starts.append(hashed(key))
				keys.append(key)
		_drops.assign([lines, tops, lengths, rates, starts, keys])
	return _drops


## Drop d at a time: it runs down its band, crossing its line half way
## down, each run on a new place across the line. Answers its tip and how
## far down the band it has fallen.
static func drop(at: float, d: int, slant: float) -> Vector3:
	var each := drops()
	var u := at * each[3][d] + each[4][d]
	var cycle := floorf(u)
	var length := each[2][d]
	var fall := (u - cycle) * length
	var x := HUB.x + each[0][d] + (hashed(each[5][d] + cycle * 3.71) - .5) * COLUMN + slant * (fall - length * .5)
	return Vector3(x, HUB.y + each[1][d] + fall, fall)


## How brightly the rim lights the rain at a point: fully on the rim,
## fading off it either way to nothing at WET.
static func shine(at: Vector2) -> float:
	var off := absf(at.distance_to(HUB) - RIM)
	if off >= WET:
		return 0.
	return exp(-off * off / (SHINE * SHINE)) * (1. - smoothstep(WET - .7, WET, off))


## The drops the rim lights at a time, five numbers each: its tip, the
## tail of its streak and how brightly the rim lights it. A drop eases in
## and out at its band's ends, and a streak never reaches further from the
## hub than WET past the rim. The same sums as drop() and shine(), run
## inline over the whole rain at once.
static func streaks(at: float, calm: bool) -> PackedFloat32Array:
	var slant := lean(at, calm)
	var each := drops()
	var lines := each[0]
	var tops := each[1]
	var lengths := each[2]
	var rates := each[3]
	var starts := each[4]
	var keys := each[5]
	var outer := RIM + WET
	var inner := RIM - WET
	# A drop's place across its line moves it at most this far from the
	# line's middle, so a drop this far out of the light is out of it.
	var loose := outer + COLUMN * .5
	var tight := inner - COLUMN * .5
	var back := Vector2(slant, 1.) * STREAK
	var out := PackedFloat32Array()
	for d in lengths.size():
		var u := at * rates[d] + starts[d]
		var cycle := floorf(u)
		var length := lengths[d]
		var fall := (u - cycle) * length
		var dy := tops[d] + fall
		var dx := lines[d] + slant * (fall - length * .5)
		var reach := dx * dx + dy * dy
		if reach >= loose * loose or reach <= tight * tight:
			continue
		dx += (fposmod(sin((keys[d] + cycle * 3.71) * 12.9898 + 78.233) * 43758.5453, 1.) - .5) * COLUMN
		var off := absf(sqrt(dx * dx + dy * dy) - RIM)
		if off >= WET:
			continue
		var light := exp(-off * off / (SHINE * SHINE)) * (1. - smoothstep(WET - .7, WET, off))
		light *= smoothstep(0., EASE, fall) * smoothstep(0., EASE, length - fall)
		if light < .02:
			continue
		var tail := Vector2(dx, dy) - back
		if tail.length_squared() > outer * outer:
			continue
		out.append_array([HUB.x + dx, HUB.y + dy, HUB.x + tail.x, HUB.y + tail.y, light])
	return out


## Which of the rim's LEDs stands beside a point, as the wheel has turned.
static func beside(point: Vector2, spin: float) -> int:
	return posmod(roundi(((point - HUB).angle() - spin) / TAU * LEDS - .41), LEDS)


## The colour of rim LED i as it is painted, haze and all: the colour the
## rain beside it takes.
static func rim_led(plan: Vector3, at: float, spin: float, calm: bool, i: int) -> Color:
	var screen := TAU * (i + .41) / LEDS + spin
	var c := lit(plan, at, fposmod(screen / TAU + .25, 1.), 1., calm, i * 1.7)
	c.a *= 1. - mist(HUB.y + sin(screen) * RIM)
	return c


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
	_rim = colors.slice(0, LEDS)
	_rim_at = t
	_rim_calm = reduced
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


## The lit rain in one batch: each streak bright at the drop, fading up its
## trail.
func paint_rain(item: CanvasItem) -> void:
	if item.get_global_transform_with_canvas().get_scale().x < FINE:
		return
	var spin := turned(t)
	var plan := programme(t)
	# The rim's colours as the lights last painted them this frame, or
	# worked out afresh.
	if _rim_at != t or _rim_calm != reduced or _rim.size() != LEDS:
		_rim.resize(LEDS)
		for i in LEDS:
			_rim[i] = rim_led(plan, t, spin, reduced, i)
		_rim_at = t
		_rim_calm = reduced
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var each := streaks(t, reduced)
	for k in range(0, each.size(), 5):
		var tip := Vector2(each[k], each[k + 1])
		var tail := Vector2(each[k + 2], each[k + 3])
		var c := _rim[beside(tip, spin)]
		var strength: float = each[k + 4] * c.a
		if strength < .02:
			continue
		var middle := (tip + tail) * .5
		points.append_array([tail, middle, middle, tip])
		colors.append(Color(c, .35 * strength))
		colors.append(Color(c, strength))
	if not points.is_empty():
		item.draw_multiline_colors(points, colors, .24, true)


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


## The rain round the rim, lit by the LEDs beside it. The drops belong to
## the sky, not the wheel, so it turns on through them, and with reduced
## flashes they hold their slant.
class Rain:
	extends Node2D
	var wheel

	func _draw() -> void:
		wheel.paint_rain(self)
