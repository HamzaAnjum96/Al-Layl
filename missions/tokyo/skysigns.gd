extends Node2D
## Neon on the far blocks round the lattice tower. Two blade signs hang on
## building corners: スナック in amber left of the tower and バー in violet
## right of the crane. On a roof right of the tower stands the sign of an
## original harbour company, ミナト, in cool white tubes. It lights letter by
## letter, each tube striking with a stutter, holds, blinks twice and goes
## dark, then starts again. The boards, the steel and the cold glass are one
## static plane, the blades' light another and each letter of the roof sign
## a plane of its own, so the sign only changes opacity. The signs share the
## district's brownout when lightning strikes the tower. With reduced
## flashes the roof sign stays lit. Rain falling through each sign's light
## catches its colour, and on the roof sign follows the letters. A stray
## round that reaches a letter breaks its tube, and the letter stays dark
## and lights no rain. It follows the stage clock.
const Sight := preload("res://missions/tokyo/sight.gd")
const Breeze := preload("res://src/air/breeze.gd")

## The roof sign's face and the roof its legs stand on.
const FACE := Rect2(338., 271., 18., 6.7)
const ROOF := 280.
## The roof sign's tubes.
const COOL := Color(.78, .97, 1.)
## The blade signs: the board, its tubes' tint and its letters, top first.
const BLADES := [
	[Rect2(263.3, 288., 5.1, 19.6), Color(1., .62, .12), ["su", "na", "tsu", "ku"]],
	[Rect2(493.4, 265., 5.1, 10.4), Color(.66, .3, 1.), ["ba", "long"]],
]
## The roof sign's letters.
const WORD := ["mi", "na", "to"]
## Each letter's tubes on a 6 by 6.4 grid.
const GLYPHS := {
	"mi": [[1.1, .5, 4.9, 1.5], [1.4, 2.6, 4.7, 3.5], [.8, 4.6, 5.4, 6.]],
	"na": [[.2, 2.1, 5.8, 2.1], [3.5, .1, 3.5, 3.4, 2.9, 5., 1.3, 6.3]],
	"to": [[2.1, .1, 2.1, 6.3], [2.1, 2.5, 5., 3.9]],
	"su": [[1., .8, 4.8, .8, 4., 2.6, 2.4, 4.6, .4, 6.2], [3.1, 3.9, 5.6, 6.]],
	"tsu": [[1.5, 2.6, 2., 3.7], [2.9, 2.4, 3.3, 3.5], [4.6, 2.3, 4.2, 4.2, 2.4, 5.7]],
	"ku": [[2.4, .1, .5, 2.4], [2., 1.1, 5., 1.1, 4.4, 3.8, 2., 6.3]],
	"ba": [[2.3, 1.6, .4, 5.8], [3.6, 1.8, 5.5, 5.6], [4.4, .1, 4.8, 1.], [5.3, -.1, 5.7, .8]],
	"long": [[3., .5, 3., 5.9]],
}
## The letters' scale on the roof sign and on the blades.
const BIG := .8
const SMALL := .6
## The roof sign's cycle: dark, a letter every STEP, each striking for
## STRIKE, lit until HOLD, two blinks, then dark until CYCLE.
const CYCLE := 9.5
const DARK := .6
const STEP := .42
const STRIKE := .22
const HOLD := 6.2
const BLINKS := [Vector2(6.45, 6.75), Vector2(7., 7.6)]
## How near a letter a round must pass to break its tube.
const REACH := .5
var board := Board.new()
var light := Light.new()
var spill := Spill.new()
var letters: Array[Letter] = []
var glints := Glints.new()
## Each letter a stray round broke: the sign (-1 for the roof, else the
## blade), the letter and when the round arrives.
var breaks: Array[Vector3] = []
var _broken := {}


func _init() -> void:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_child(board)
	add_child(light)
	spill.material = add
	add_child(spill)
	for k in WORD.size():
		var letter := Letter.new()
		letter.k = k
		letters.append(letter)
		add_child(letter)
	# The rain falls in front of the tubes.
	add_child(glints)


## What each sign hides of the blocks behind it: the roof sign's face and
## catwalk, and each blade's board.
static func footprints() -> Array[Rect2]:
	var made: Array[Rect2] = [Rect2(FACE.position.x - .6, FACE.position.y, FACE.size.x + 1.2, FACE.size.y + .45)]
	for each in BLADES:
		var at: Rect2 = each[0]
		made.append(at.grow(.3))
	return made


static func hashed(n: float) -> float:
	return fposmod(sin(n * 12.9898 + 78.233) * 43758.5453, 1.)


## How brightly a letter of the roof sign burns at a time: dark, then
## striking in turn with a stutter, held, blinking twice and dark again.
## With reduced flashes it burns steadily.
static func level(t: float, k: int, reduced := false) -> float:
	if reduced:
		return 1.
	var u := fposmod(t, CYCLE)
	var on := DARK + k * STEP
	if u < on:
		return 0.
	if u < on + STRIKE:
		return 1. if hashed(floorf(u * 28.) + k * 7.) > .42 else .12
	if u < HOLD:
		return 1.
	for span: Vector2 in BLINKS:
		if u >= span.x and u < span.y:
			return 1.
	return 0.


## A brownout dims the tubes and tints them a little warmer.
static func sag(dim: float) -> Color:
	var d := lerpf(1., dim, .7)
	return Color(d, d * lerpf(1., d, .3), d * lerpf(1., d, .5))


## The letter a point falls on, as (sign, letter), or (-2, -1).
static func letter_at(at: Vector2) -> Vector2i:
	for k in WORD.size():
		if Shape.cell(-1, k).grow(REACH).has_point(at):
			return Vector2i(-1, k)
	for b in BLADES.size():
		for k in BLADES[b][2].size():
			if Shape.cell(b, k).grow(REACH).has_point(at):
				return Vector2i(b, k)
	return Vector2i(-2, -1)


## A stray round reaching the far blocks, and when it arrives: whether it
## breaks a letter's tube.
func pierce(at: Vector2, arrive: float) -> bool:
	var hit := letter_at(at)
	if hit.x < -1:
		return false
	breaks.append(Vector3(hit.x, hit.y, arrive))
	return true


## Whether a letter's tube is broken by a time.
func broken(t: float, sign: int, k: int) -> bool:
	for each in breaks:
		if int(each.x) == sign and int(each.y) == k and each.z <= t:
			return true
	return false


func mend() -> void:
	breaks.clear()


func present(t: float, reduced: bool, dim := 1.) -> void:
	var now := {}
	for each in breaks:
		if each.z <= t:
			now[Vector2i(int(each.x), int(each.y))] = true
	if now != _broken:
		_broken = now
		light.broken = now
		light.queue_redraw()
	var sum := 0.
	var lit := PackedFloat32Array()
	for letter in letters:
		var whole := not _broken.has(Vector2i(-1, letter.k))
		letter.modulate.a = level(t, letter.k, reduced) if whole else 0.
		sum += letter.modulate.a
		lit.append(letter.modulate.a)
	spill.modulate.a = sum / WORD.size()
	glints.present(t, reduced, lit, _broken)
	# Haze across the bay mutes the signs, as it does the cinema's.
	modulate = Color(.88, .9, 1.) * sag(dim)


## Where each letter and its tubes sit, in the far blocks' space.
class Shape:
	## Where a letter's cell sits: on the roof sign for sign -1, else on a
	## blade, top first.
	static func cell(sign: int, k: int) -> Rect2:
		if sign < 0:
			var w := 6. * BIG
			var gap := (FACE.size.x - w * WORD.size()) / (WORD.size() + 1.)
			return Rect2(FACE.position.x + gap + k * (w + gap), FACE.position.y + (FACE.size.y - 6.4 * BIG) * .5, w, 6.4 * BIG)
		var board_at: Rect2 = BLADES[sign][0]
		var count: int = BLADES[sign][2].size()
		var h := 6.4 * SMALL
		var gap := (board_at.size.y - h * count) / (count + 1.)
		return Rect2(board_at.position.x + (board_at.size.x - 6. * SMALL) * .5, board_at.position.y + gap + k * (h + gap), 6. * SMALL, h)

	## A letter's tubes as polylines in the far blocks' space.
	static func tubes(sign: int, k: int) -> Array[PackedVector2Array]:
		var glyph: String = WORD[k] if sign < 0 else BLADES[sign][2][k]
		var at := Shape.cell(sign, k)
		var size_k := BIG if sign < 0 else SMALL
		var made: Array[PackedVector2Array] = []
		for stroke_at in GLYPHS[glyph]:
			var line := PackedVector2Array()
			for i in range(0, stroke_at.size(), 2):
				line.append(at.position + Vector2(stroke_at[i], stroke_at[i + 1]) * size_k)
			made.append(line)
		return made


## The roof sign's steel and backing, the blades' boards and the cold glass
## of every tube.
class Board:
	extends "res://missions/tokyo/batch.gd"

	func _paint_plane() -> void:
		var f := FACE
		var steel := Color("1b1f3d")
		var legs: Array[float] = [f.position.x + 1.2, f.get_center().x, f.end.x - 1.2]
		for x in legs:
			box(steel, x - .3, f.end.y, .6, ROOF - f.end.y)
		for i in 2:
			l(Color(steel, .85), [legs[i], f.end.y + .3, legs[i + 1], ROOF - .3], .26)
			l(Color(steel, .85), [legs[i + 1], f.end.y + .3, legs[i], ROOF - .3], .26)
		box("272b50", f.position.x - .6, f.end.y, f.size.x + 1.2, .45)
		# An open steel grid behind the letters.
		box(Color("1a2052", .88), f.position.x, f.position.y, f.size.x, f.size.y)
		for i in 5:
			var x := f.position.x + f.size.x * (i + .5) / 5.
			box(Color(steel, .9), x - .12, f.position.y, .24, f.size.y)
		box(Color(steel, .9), f.position.x, f.get_center().y - .12, f.size.x, .24)
		box("3a4378", f.position.x, f.position.y, f.size.x, .25)
		for b in BLADES.size():
			var at: Rect2 = BLADES[b][0]
			var tint: Color = BLADES[b][1]
			# Dark boards, softened by the haze across the bay.
			var haze := Color("3a4590")
			box("1d2148", at.position.x - .3, at.position.y - .3, at.size.x + .6, at.size.y + .6)
			g(tint.darkened(.8).lerp(haze, .3), tint.darkened(.88).lerp(haze, .3), [at.position.x, at.position.y, at.end.x, at.position.y, at.end.x, at.end.y, at.position.x, at.end.y])
			box("2c2b48", at.position.x - .5, at.position.y - .9, at.size.x + 1., .6)
		for sign in range(-1, BLADES.size()):
			var count: int = WORD.size() if sign < 0 else BLADES[sign][2].size()
			for k in count:
				for line in Shape.tubes(sign, k):
					stroke(line, Color(.78, .84, .95, .26), .26)


## The blades' lit tubes, their outlines and the glow round them, without
## any letter a round has broken. Painted over, not added, so the colour
## holds against the haze.
class Light:
	extends "res://missions/tokyo/batch.gd"
	var broken := {}

	func _paint_plane() -> void:
		for b in BLADES.size():
			var at: Rect2 = BLADES[b][0]
			var tint: Color = BLADES[b][1]
			glow(at.get_center(), at.size.y * .55 + 4., Color(tint, .2), .5)
			var rim := at.grow(-.45)
			stroke(PackedVector2Array([rim.position, Vector2(rim.end.x, rim.position.y), rim.end, Vector2(rim.position.x, rim.end.y), rim.position]), Color(tint, .75), .2)
		for b in BLADES.size():
			var tint: Color = BLADES[b][1]
			for k in BLADES[b][2].size():
				if broken.has(Vector2i(b, k)):
					continue
				for line in Shape.tubes(b, k):
					stroke(line, Color(tint, .18), 1.8)
					stroke(line, Color(tint, .62), .95)
					stroke(line, tint.lightened(.42), .32)


## One letter of the roof sign, lit: a soft bloom in the wet air, then the
## hot white core of the tube.
class Letter:
	extends "res://missions/tokyo/batch.gd"
	var k := 0

	func _paint_plane() -> void:
		glow(Shape.cell(-1, k).get_center(), 4.6, Color(.45, .82, 1., .2), .45)
		for line in Shape.tubes(-1, k):
			stroke(line, Color(.4, .8, 1., .16), 1.8)
			stroke(line, Color(.5, .88, 1., .6), .95)
			stroke(line, COOL, .34)


## The roof sign's light on its steel, into the rain round it and onto the
## wet roof.
class Spill:
	extends "res://src/batch/plane.gd"

	func _paint_plane() -> void:
		var middle := FACE.get_center()
		glow(middle, 18., Color(.45, .8, 1., .1), .55)
		glow(Vector2(middle.x, ROOF), 11., Color(.5, .85, 1., .16), .25)


## Rain falling through each sign's light catches its colour: short streaks
## in the sign's tint that slant with the street's rain and lean further in
## a gust. On the roof sign they follow the letters as they light and go
## dark, and a broken letter lights no rain.
class Glints:
	extends "res://src/ink.gd"
	## Drops falling through the roof sign, then through each blade.
	const DROPS := [11, 8, 6]
	## How far above and below a sign its drops fall, how fast, and how far
	## a letter's light reaches into the rain.
	const MARGIN := 5.
	const SPEED := 16.
	const REACH := 2.6
	const STREAK := 1.5
	## The street's rain, which leans left as it falls.
	const WIND := -.31
	var lit := PackedFloat32Array([0., 0., 0.])
	var broken := {}
	var _t := 0.
	var _reduced := false

	func present(t: float, reduced: bool, letters_lit: PackedFloat32Array, now_broken: Dictionary) -> void:
		_t = t
		_reduced = reduced
		lit = letters_lit
		broken = now_broken
		var view := Sight.shown(self)
		for sign in range(-1, BLADES.size()):
			if view.intersects(rain(sign)):
				queue_redraw()
				return

	## Where a sign's lit rain can fall, streaks and all.
	static func rain(sign: int) -> Rect2:
		return zone(sign).grow_individual(4., MARGIN + 2., 4., MARGIN + 1.)

	static func mix(n: float) -> float:
		return fposmod(sin(n * 12.9898 + 78.233) * 43758.5453, 1.)

	## Where a sign's light falls: the roof sign's face or a blade's board.
	static func zone(sign: int) -> Rect2:
		return FACE if sign < 0 else BLADES[sign][0]

	## How far the rain leans across for each unit it falls. The gust
	## reaches each sign at its own place along the bay.
	static func lean(t: float, x: float, reduced := false) -> float:
		if reduced:
			return WIND
		return -WIND * Breeze.flow(t, x) / .75

	## Drop k through a sign at a time: its foot in the far blocks' space.
	## Each fall takes a new line.
	static func drop(t: float, sign: int, k: int, slant: float) -> Vector2:
		var area := zone(sign)
		var span := area.size.y + 2. * MARGIN
		var key := (sign + 2) * 13.7 + k * 2.31
		var u := t * SPEED * (.85 + .3 * mix(key + 4.1)) / span + mix(key)
		var cycle := floorf(u)
		var fall := (u - cycle) * span
		var x := area.position.x - 2. + (area.size.x + 4.) * mix(key + cycle * 3.71)
		# The drop crosses its line half way down.
		return Vector2(x + slant * (fall - span * .5), area.position.y - MARGIN + fall)

	## How much light a lit letter throws on a drop: all of it over the
	## letter, fading into the rain round it.
	static func catch(at: Vector2, sign: int, k: int) -> float:
		var cell := Shape.cell(sign, k)
		var gap := Vector2(
			maxf(0., maxf(cell.position.x - at.x, at.x - cell.end.x)),
			maxf(0., maxf(cell.position.y - at.y, at.y - cell.end.y))
		)
		return exp(-gap.length_squared() / (REACH * REACH))

	## How much light a drop catches from a sign: from each roof letter by
	## how brightly it burns, from each blade letter a round has not broken.
	static func shine(at: Vector2, sign: int, letters_lit: PackedFloat32Array, now_broken: Dictionary) -> float:
		var light := 0.
		if sign < 0:
			for k in WORD.size():
				light += letters_lit[k] * catch(at, sign, k)
		else:
			for k in BLADES[sign][2].size():
				if not now_broken.has(Vector2i(sign, k)):
					light += catch(at, sign, k)
		return minf(light, 1.)

	## Each sign in sight's drops as drop() places them, in one batch:
	## bright at the drop, fading up its trail.
	func _draw() -> void:
		var view := Sight.shown(self)
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for sign in range(-1, BLADES.size()):
			if not view.intersects(rain(sign)):
				continue
			var area := zone(sign)
			var slant := lean(_t, area.get_center().x, _reduced)
			var streak := Vector2(slant, 1.).normalized() * STREAK
			var tint := Color(.62, .92, 1.) if sign < 0 else (BLADES[sign][1] as Color).lightened(.35)
			for d in DROPS[sign + 1]:
				var at := drop(_t, sign, d, slant)
				var light := shine(at, sign, lit, broken)
				if light < .03:
					continue
				var mid := at - streak * .45
				points.append(at - streak)
				points.append(mid)
				colors.append(Color(tint, .25 * light))
				points.append(mid)
				points.append(at)
				colors.append(Color(tint, .7 * light))
		if not points.is_empty():
			draw_multiline_colors(points, colors, .17, true)
