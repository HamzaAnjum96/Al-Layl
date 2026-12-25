extends Node2D
## A ring of LEDs round the glass spire's crown. It changes colour slowly,
## holding each of its colours a few seconds and blending into the next, and
## a brighter patch runs round the ring: widest and brightest as it passes
## the front, narrowing to nothing as it turns away round the tower. The
## ring and its glow are painted once in white and tinted; the patch is a
## plane slid, squeezed and faded. Nothing in it flashes. It follows the
## stage clock.
## The middle of the ring's front, its half-width and its depth.
const AT := Vector2(222.5, 225.47)
const HALF := 9.5
const DEPTH := .94
## The colours it holds in turn, starting from the warm white-orange it
## shows at rest, how long it holds each and how long it takes to blend.
const COLOURS := [
	Color("ffa873"), Color("f4f6ff"), Color("6fc8ff"), Color("a77bff"), Color("ff7ab8"), Color("7dffb0")
]
const HOLD := 6.
const BLEND := 2.
## How long the patch takes to go once round the tower.
const ORBIT := 3.6
var ring := Ring.new()
var patch := Patch.new()


func _ready() -> void:
	ring.position = AT
	add_child(ring)
	add_child(patch)


## The ring's colour at a time.
static func colour(t: float) -> Color:
	var step := HOLD + BLEND
	var u := fposmod(t, step * COLOURS.size())
	var k := floori(u / step)
	var mix := smoothstep(HOLD, step, u - k * step)
	return COLOURS[k].lerp(COLOURS[(k + 1) % COLOURS.size()], mix)


## How far round the tower the patch is at a time, in radians from the
## front, between -PI and PI.
static func orbit(t: float) -> float:
	return TAU * fposmod(t / ORBIT, 1.) - PI


func present(t: float) -> void:
	var tint := colour(t)
	ring.modulate = tint
	var a := orbit(t)
	var facing := cos(a)
	patch.visible = facing > .02
	if patch.visible:
		patch.position = AT + Vector2(HALF * sin(a), 0.)
		patch.scale = Vector2(facing, 1.)
		patch.modulate = Color(tint.lightened(.55), facing)


## The ring, in white, with the light it throws on the crown round it.
class Ring:
	extends "res://missions/tokyo/batch.gd"

	func _paint_plane() -> void:
		glow(V(.5, .53), 17., Color(1., 1., 1., .55), .34)
		glow(V(.5, 0.), 11., Color(1., 1., 1., .35), .2)
		box(Color(1., 1., 1., .92), -HALF, -DEPTH * .5, HALF * 2., DEPTH)
		# The LEDs along it, each a little brighter than the strip.
		for i in 19:
			dot(Color(1., 1., 1., .95), -HALF + .5 + i, 0., .2)


## The brighter patch, painted at its widest, facing.
class Patch:
	extends "res://missions/tokyo/batch.gd"

	func _paint_plane() -> void:
		glow(V(0., 0.), 3.4, Color(1., 1., 1., .5), .55)
		box(Color(1., 1., 1., .95), -1., -DEPTH * .5, 2., DEPTH)
