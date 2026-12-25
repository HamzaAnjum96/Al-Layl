extends Node2D
## A rooftop sign for an old cinema, on a far block left of the lattice
## tower: キネマ in lit letters on a red board, framed by bulbs that chase
## around it. Every so often the chase stops, the whole frame blinks twice
## and the chase runs back the other way. The board and each third of the
## bulbs are static planes painted once, so the chase only changes their
## opacity. A filament takes a moment to warm up and to fade, so each third
## swells and dies away rather than switching. When lightning strikes the
## tower the sign shares its brownout and its bulbs sag to a dull orange.
## With reduced flashes the frame glows steadily. It follows the stage clock.
## A stray round pops the bulbs it strikes; the chase runs on round the
## gaps and the sign throws a little less light.
const FACE := Rect2(262.5, 266.5, 21., 9.)
# The block's roof and the plant room the middle legs stand on.
const ROOF := 283.
const PLANT := Rect2(268., 277., 13., 6.)
# Bulbs along the long and short sides of the frame: a multiple of three
# in all, so the chase is seamless round the corners.
const ACROSS := 13
const DOWN := 5
const PHASES := 3
## One step of the chase, a run of it and the blinks between runs.
const STEP := .12
const CHASE := 7.2
const BLINKS := [Vector2(0., .3), Vector2(.5, .8), Vector2(1., 1.4)]
const BLINK := 1.4
# How fast a filament follows its switch.
const LAG := .035
## How near a bulb a round must pass to pop it.
const REACH := 1.1
var board := Board.new()
var spill := Spill.new()
var bulbs: Array[Bulbs] = []
## Each bulb a stray round popped, and when the round arrives.
var pops: Array[Vector2] = []
var _dead := 0
# How much of the frame's light is left.
var _whole := 1.


func _init() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_child(board)
	spill.material = add
	add_child(spill)
	for k in PHASES:
		var row := Bulbs.new()
		row.phase = k
		row.material = add
		bulbs.append(row)
		add_child(row)


## Whether a third of the bulbs is switched on at a time: forward round the
## frame, two blinks of the whole frame, back the other way, two blinks.
static func switched(t: float, phase: int) -> bool:
	var leg := CHASE + BLINK
	var u := fposmod(t, leg * 2.)
	var back := u >= leg
	var into := u - leg * int(back)
	if into >= CHASE:
		var blink := into - CHASE
		for span: Vector2 in BLINKS:
			if blink >= span.x and blink < span.y:
				return true
		return false
	var step := floori(into / STEP)
	return posmod(-step if back else step, PHASES) == phase


## How bright a third of the bulbs is: its switching, smoothed the way a
## filament heats and cools.
static func level(t: float, phase: int, reduced := false) -> float:
	if reduced:
		return .8
	var sum := 0.
	var weight := 0.
	for k in 7:
		var w := exp(-k * .015 / LAG)
		sum += w * float(switched(t - k * .015, phase))
		weight += w
	return sum / weight


## A brownout's dull orange: the filament's colour as its voltage sags.
static func sag(dim: float) -> Color:
	return Color(pow(dim, .8), pow(dim, 1.35), pow(dim, 2.1))


## A stray round reaching the sign, in the far blocks' space, and when it
## arrives: whether it pops any bulbs.
func pierce(at: Vector2, arrive: float) -> bool:
	if not FACE.grow(REACH).has_point(at):
		return false
	var ring := Bulbs.ring()
	var popped := false
	for i in ring.size():
		if ring[i].distance_to(at) < REACH:
			pops.append(Vector2(i, arrive))
			popped = true
	return popped


## A bit for each bulb popped by a time.
func dead(t: float) -> int:
	var mask := 0
	for each in pops:
		if each.y <= t:
			mask |= 1 << int(each.x)
	return mask


func mend() -> void:
	pops.clear()


func present(t: float, reduced: bool, dim := 1.) -> void:
	var mask := dead(t)
	if mask != _dead:
		_dead = mask
		var lost := 0
		for row in bulbs:
			row.dead = mask
			row.queue_redraw()
		for i in (ACROSS + DOWN) * 2:
			lost += int(mask & (1 << i) != 0)
		_whole = 1. - float(lost) / ((ACROSS + DOWN) * 2.)
	var sum := 0.
	for row in bulbs:
		row.modulate.a = level(t, row.phase, reduced)
		sum += row.modulate.a
	spill.modulate.a = clampf(sum / PHASES * 1.6, 0., 1.) * _whole
	# Haze across the bay mutes the sign a little, as it does the screen.
	modulate = Color(.88, .9, 1.) * sag(dim)


## The bulbs in a third of the frame: a halo in the wet air, then a hot
## core.
class Bulbs:
	extends "res://missions/tokyo/batch.gd"
	var phase := 0
	## A bit for each popped bulb, which stays dark.
	var dead := 0

	## Every bulb round the frame, clockwise from the top left.
	static func ring() -> PackedVector2Array:
		var inner := FACE.grow(-.75)
		var corners := [inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y)]
		var counts := [ACROSS, DOWN, ACROSS, DOWN]
		var points := PackedVector2Array()
		for side in 4:
			var a: Vector2 = corners[side]
			var b: Vector2 = corners[(side + 1) % 4]
			for i in counts[side]:
				points.append(a.lerp(b, float(i) / counts[side]))
		return points

	func _paint_plane() -> void:
		var points := ring()
		for i in points.size():
			if i % PHASES == phase and dead & (1 << i) == 0:
				glow(points[i], 2., Color(1., .64, .28, .3))
		_flush()
		for i in points.size():
			if i % PHASES == phase and dead & (1 << i) == 0:
				dot(Color(1., .8, .48), points[i].x, points[i].y, .4)
				dot(Color(1., .97, .88), points[i].x, points[i].y, .2)


## The light the bulbs throw on the board, into the rain round it and onto
## the wet roof.
class Spill:
	extends "res://missions/tokyo/batch.gd"

	func _paint_plane() -> void:
		var middle := FACE.get_center()
		glow(middle, 24., Color(1., .58, .3, .1), .6)
		glow(middle, 14., Color(1., .66, .38, .12), .55)
		glow(Vector2(middle.x, ROOF), 15., Color(1., .62, .36, .2), .22)


## The steel, the board and its letters.
class Board:
	extends "res://missions/tokyo/batch.gd"
	# The glyphs are drawn on a 6 by 6.4 grid, scaled to the board.
	const GLYPH := .82
	const GLYPHS := [
		[[.5, 1.9, 5.4, 1.4], [.2, 3.9, 5.8, 3.4], [2.5, .1, 3.4, 6.3]],
		[[2.9, .1, 3.3, .9], [.8, 1.7, 4.9, 1.7, 1., 5.], [3., 3.6, 3., 6.4], [3.7, 4., 5.3, 5.3]],
		[[.5, 1.1, 5.6, 1.1, 2.7, 4.3], [2.1, 3.3, 4.4, 6.2]],
	]

	func _paint_plane() -> void:
		var f := FACE
		var steel := Color("1d2040")
		# Legs down to the roof, and to the plant room for the middle pair.
		var legs: Array[float] = [f.position.x + 1.3, 270.5, 277.5, f.end.x - 1.3]
		for x in legs:
			var foot := PLANT.position.y if x > PLANT.position.x and x < PLANT.end.x else ROOF
			box(steel, x - .35, f.end.y, .7, foot - f.end.y)
		for i in 3:
			var a := legs[i]
			var b := legs[i + 1]
			l(Color(steel, .85), [a, f.end.y + .6, b, PLANT.position.y - .4], .32)
			l(Color(steel, .85), [b, f.end.y + .6, a, PLANT.position.y - .4], .32)
		# A catwalk along the foot of the board, then the frame and the board.
		box("2a2e52", f.position.x - .8, f.end.y, f.size.x + 1.6, .55)
		box("120f26", f.position.x - .5, f.position.y - .5, f.size.x + 1., f.size.y + 1.)
		g("861d3b", "4f0f27", [f.position.x, f.position.y, f.end.x, f.position.y, f.end.x, f.end.y, f.position.x, f.end.y])
		box("b8405a70", f.position.x, f.position.y, f.size.x, .3)
		# A gilt rule inside the bulbs, and the bulbs' cold glass.
		var rule := f.grow(-1.5)
		for side in [[rule.position.x, rule.position.y, rule.end.x, rule.position.y], [rule.end.x, rule.position.y, rule.end.x, rule.end.y], [rule.end.x, rule.end.y, rule.position.x, rule.end.y], [rule.position.x, rule.end.y, rule.position.x, rule.position.y]]:
			l(Color(.95, .72, .4, .45), side, .16)
		for at in Bulbs.ring():
			dot(Color(.86, .78, .72, .4), at.x, at.y, .27)
		# The letters are lit from inside.
		glow(f.get_center(), 10., Color(1., .74, .5, .16), .42)
		for k in GLYPHS.size():
			var origin := f.position + Vector2(1.95 + k * 6.15, 1.85)
			for stroke_at in GLYPHS[k]:
				var points := []
				for i in range(0, stroke_at.size(), 2):
					points.append_array([origin.x + stroke_at[i] * GLYPH, origin.y + stroke_at[i + 1] * GLYPH])
				_stroke(Color(1., .72, .5, .2), points, 1.05)
				_stroke(Color(1., .95, .84), points, .5)

	func _stroke(c: Color, points: Array, width: float) -> void:
		for i in range(0, points.size() - 2, 2):
			l(c, [points[i], points[i + 1], points[i + 2], points[i + 3]], width)
