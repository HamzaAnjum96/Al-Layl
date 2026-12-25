extends Node2D
## A bank of sea mist lying on the water along the waterfront, behind the
## expressway and in front of the waterfront's lower floors. Its torn top
## veils the lowest windows and the monorail above the far parapet, and its
## body glows between the expressway's piers. It is painted once and drifts
## slowly west along the shore, thickening and thinning over the best part
## of a minute. The Ferris wheel's show and the video screen's colour light
## it below them, the monorail's windows glow in it as a train glides
## through, and lightning lights it all. With reduced flashes it holds
## still. It follows the stage clock, so a pause, a seek or a replay shows
## the same mist. Rounds pass through it.
const AURA := preload("res://src/lighting/aura.png")
## How far the scope's drift carries it: between the waterfront's and the
## expressway's.
const DRIFT := Vector2(9.5, 3.5)
## How far the bank runs before it repeats, where its first copy starts and
## how fast it drifts.
const SPAN := 1400.
const LEFT := -470.
const SPEED := 1.6
## The lobes it is built from, a little apart along the shore, and the band
## it lies in: from the top of its highest wisp to the foot of its body.
const LOBES := 120
const TOP := 386.
const FOOT := 472.
## How thick it lies at its thinnest and its thickest, and how long it
## takes to breathe.
const THIN := .72
const BREATH := 53.
## Its body, its crest catching the sky's light and its underside taking the
## light of the shore below.
const BODY := Color(.64, .7, 1.)
const CREST := Color(.82, .86, 1.)
const UNDER := Color(1., .8, .74)
## Where the wheel's, the screen's and a monorail train's light falls on
## it, and how far each spreads.
const POOLS := [Vector4(0., 416., 48., 19.), Vector4(0., 408., 30., 11.), Vector4(0., 398., 46., 7.)]
## The light of a train's windows in the mist.
const WINDOWS := Color(1., .88, .7, .26)
var bank := Bank.new()
var pools: Array[Node2D] = []


func _init() -> void:
	add_child(bank)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for each in POOLS:
		var pool := Pool.new()
		pool.size = Vector2(each.z, each.w)
		pool.position.y = each.y
		pool.material = add
		pools.append(pool)
		add_child(pool)


## The time, whether flashes are reduced, the lightning, and where along the
## mist the wheel, the screen and a train stand, with the colour each throws
## on it.
func present(t: float, reduced: bool, flash: float, places: PackedFloat32Array, tints: PackedColorArray) -> void:
	var time := 0. if reduced else t
	bank.position.x = slide(time)
	bank.modulate = Color(1. + .55 * flash, 1. + .6 * flash, 1. + .8 * flash, minf(1., thickness(time) * (1. + 1.4 * flash)))
	for i in pools.size():
		pools[i].position.x = places[i]
		pools[i].modulate = tints[i]
		pools[i].visible = tints[i].a > .004


## How far the bank has drifted at a time: west, round and round its span.
static func slide(t: float) -> float:
	return -fposmod(t * SPEED, SPAN)


## How thick it lies at a time, from THIN to 1.
static func thickness(t: float) -> float:
	return lerpf(THIN, 1., .5 + .5 * sin(TAU * t / BREATH))


static func hashed(n: float) -> float:
	return fposmod(sin(n * 12.9898 + 78.233) * 43758.5453, 1.)


## How thickly the mist lies along the shore, in patches that repeat with
## its span.
static func patch(x: float) -> float:
	var u := (x - LEFT) / SPAN
	var lie := .55 + .45 * sin(TAU * 7. * u + 1.3) * sin(TAU * 3. * u + .4) + .2 * sin(TAU * 17. * u + 2.1)
	return clampf(lie, .06, 1.)


## Each lobe of one copy as (x, y, half width, half height), with its
## density in density(): the low body, the crest over it and the thin wisps
## that tear off its top.
static func lobes() -> Array[Vector4]:
	var out: Array[Vector4] = []
	for i in LOBES:
		var x := LEFT + (i + .8 * (hashed(i * 1.7) - .5)) * SPAN / LOBES
		var kind := posmod(i, 3)
		var h := hashed(i * 3.1 + 7.)
		match kind:
			0:
				out.append(Vector4(x, 428. + 10. * (h - .5), 26. + 20. * hashed(i * 5.3), 12. + 5. * hashed(i * 2.9)))
			1:
				out.append(Vector4(x, 403. + 6. * (h - .5), 16. + 16. * hashed(i * 4.1), 6. + 3. * hashed(i * 6.7)))
			_:
				out.append(Vector4(x, 393. + 4. * (h - .5), 26. + 26. * hashed(i * 8.3), 2.4 + 1.4 * hashed(i * 9.1)))
	return out


## How dense lobe i is at its heart.
static func density(i: int, lobe: Vector4) -> float:
	var peak: float = [.3, .24, .15][posmod(i, 3)]
	return peak * (.7 + .3 * hashed(i * 2.3 + 1.)) * patch(lobe.x)


## The bank itself: two copies of its lobes end to end, so it repeats
## seamlessly as it slides.
class Bank:
	extends "res://missions/tokyo/batch.gd"
	const RIM := 14

	func _paint_plane() -> void:
		var Mist: Script = get_parent().get_script()
		var each: Array[Vector4] = Mist.lobes()
		for copy in 2:
			for i in each.size():
				var lobe: Vector4 = each[i]
				lobe.x += copy * SPAN
				_lobe(lobe, Mist.density(i, each[i]))

	## A soft lobe: dense through its heart, fading from a ring at seven
	## tenths of its size to nothing at its rim, its top lit by the sky and
	## its underside by the shore.
	func _lobe(lobe: Vector4, dense: float) -> void:
		var middle := Vector2(lobe.x, lobe.y)
		var base := _xy.size()
		_xy.append(middle)
		_tints.append(Color(BODY, dense))
		for ring in 2:
			var reach := .7 if ring == 0 else 1.
			for k in RIM:
				var angle := TAU * k / RIM
				var at := Vector2(cos(angle), sin(angle))
				_xy.append(middle + at * Vector2(lobe.z, lobe.w) * reach)
				var light := CREST if at.y < 0. else UNDER
				var tint := BODY.lerp(light, absf(at.y) * .75)
				_tints.append(Color(tint, dense * .8 if ring == 0 else 0.))
		for k in RIM:
			var next := (k + 1) % RIM
			_tri.append_array([base, base + 1 + k, base + 1 + next])
			_tri.append_array([base + 1 + k, base + 1 + RIM + k, base + 1 + RIM + next])
			_tri.append_array([base + 1 + k, base + 1 + RIM + next, base + 1 + next])


## Light thrown on the mist: drawn once in white and tinted.
class Pool:
	extends Node2D
	var size := Vector2.ONE

	func _draw() -> void:
		draw_texture_rect(AURA, Rect2(-size, size * 2.), false)
