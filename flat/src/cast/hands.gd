extends RefCounted
## Hands, cut from fourteen corners: the heel, three fingertips with two nicks
## between them, and a thumb. The palm runs along x with the thumb on top.
## In order: wrist, heel, knuckles, tip, nick, longest tip, nick, tip, the first
## knuckle, the web, both corners of the thumb, its root, wrist.
const RELAX := 0
const GRIP := 1
const PINCH := 2
const OPEN := 3
const PALM := 4
const HIDDEN := 5
const SIZE := 14
const TIP := 5
const TRIS: Array[int] = [
	0, 1, 13, 1, 12, 13, 1, 2, 12, 2, 9, 12, 2, 8, 9, 2, 3, 8, 3, 4, 8, 4, 6, 8, 4, 5, 6, 6, 7, 8, 9, 10, 12, 10, 11, 12
]

static var _shapes: Array[PackedVector2Array] = [
	# Hanging: a long leaf, the thumb lying along it.
	PackedVector2Array([
		Vector2(-1.2, -1.0), Vector2(1.8, -1.6), Vector2(4.6, -1.8), Vector2(7.5, -1.35), Vector2(7.2, -1.0), Vector2(8.7, -.75), Vector2(8.2, -.35),
		Vector2(7.6, -.05), Vector2(5.5, .55), Vector2(4.4, .8), Vector2(6.0, 1.05), Vector2(5.6, 1.65), Vector2(2.0, 1.75), Vector2(-1.2, 1.0)
	]),
	# Closed round something: a block with the knuckles in front.
	PackedVector2Array([
		Vector2(-1.2, -1.0), Vector2(1.2, -1.9), Vector2(3.4, -2.6), Vector2(4.9, -2.1), Vector2(4.9, -1.3), Vector2(5.3, -.5), Vector2(5.1, .3),
		Vector2(4.9, 1.1), Vector2(4.5, 1.8), Vector2(4.0, 2.2), Vector2(3.5, 2.6), Vector2(2.6, 2.7), Vector2(1.1, 2.0), Vector2(-1.2, 1.0)
	]),
	# Holding paper by its edge: the thumb laid along the front of it.
	PackedVector2Array([
		Vector2(-1.2, -.85), Vector2(.7, -.85), Vector2(2.9, -1.6), Vector2(4.2, -1.2), Vector2(4.3, -.85), Vector2(4.8, -.45), Vector2(4.6, -.05),
		Vector2(4.7, .25), Vector2(4.4, .55), Vector2(4.2, .85), Vector2(7.0, .95), Vector2(7.1, 1.4), Vector2(2.7, 2.2), Vector2(-1.2, .9)
	]),
	# Asking for something: palm up, the fingers long and level, the thumb standing off.
	PackedVector2Array([
		Vector2(-1.2, -.85), Vector2(1.6, -1.15), Vector2(4.2, -1.8), Vector2(7.7, -1.0), Vector2(7.4, -.58), Vector2(8.9, -.34), Vector2(8.6, .02),
		Vector2(7.7, .16), Vector2(5.7, .2), Vector2(3.0, 1.45), Vector2(4.9, 2.75), Vector2(5.2, 3.4), Vector2(2.0, 2.5), Vector2(-1.2, .9)
	]),
	# Flat against something.
	PackedVector2Array([
		Vector2(-1.2, -1.0), Vector2(1.7, -1.3), Vector2(4.6, -1.25), Vector2(7.7, -.95), Vector2(7.5, -.65), Vector2(9.1, -.5), Vector2(8.6, -.15),
		Vector2(8.0, .1), Vector2(5.8, .5), Vector2(4.5, .65), Vector2(5.6, 1.05), Vector2(5.2, 1.5), Vector2(2.0, 1.5), Vector2(-1.2, 1.0)
	]),
	# Down in a pocket, where the sleeve covers what's left of it.
	PackedVector2Array([
		Vector2(-1.6, -.8), Vector2(-1.0, -.9), Vector2(-.6, -.9), Vector2(-.3, -.7), Vector2(-.2, -.5), Vector2(-.1, -.2), Vector2(-.1, 0.),
		Vector2(-.1, .2), Vector2(-.2, .5), Vector2(-.3, .7), Vector2(-.6, .8), Vector2(-.8, .9), Vector2(-1.0, .9), Vector2(-1.6, .8)
	]),
]


static func shape(kind: int) -> PackedVector2Array:
	return _shapes[kind]
