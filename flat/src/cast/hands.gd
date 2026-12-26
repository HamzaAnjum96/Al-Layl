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
		Vector2(-1.2, -1.1), Vector2(1.9, -1.9), Vector2(4.6, -2.2), Vector2(7.3, -2.0), Vector2(7.1, -1.45), Vector2(8.7, -1.15), Vector2(8.0, -.55),
		Vector2(8.1, 0.), Vector2(5.4, .75), Vector2(4.3, .85), Vector2(6.0, 1.2), Vector2(5.5, 1.85), Vector2(2.1, 1.9), Vector2(-1.2, 1.1)
	]),
	# Closed round something: knuckles in front, the thumb across them.
	PackedVector2Array([
		Vector2(-1.2, -1.1), Vector2(1.7, -2.3), Vector2(4.0, -2.9), Vector2(5.3, -2.3), Vector2(5.1, -1.6), Vector2(5.9, -1.0), Vector2(5.5, -.3),
		Vector2(5.8, .5), Vector2(5.2, 1.2), Vector2(4.6, 1.5), Vector2(5.0, 2.1), Vector2(4.1, 2.8), Vector2(1.6, 2.2), Vector2(-1.2, 1.1)
	]),
	# Holding paper: the fingers behind it, the thumb out along the front.
	PackedVector2Array([
		Vector2(-1.2, -1.1), Vector2(1.7, -2.2), Vector2(4.1, -3.0), Vector2(5.3, -2.4), Vector2(5.3, -1.7), Vector2(6.0, -1.2), Vector2(5.6, -.5),
		Vector2(5.9, .1), Vector2(5.4, .7), Vector2(5.5, .95), Vector2(8.2, .85), Vector2(8.3, 1.55), Vector2(3.4, 2.5), Vector2(-1.2, 1.1)
	]),
	# Asking for something: palm up, fingers out, the thumb standing off.
	PackedVector2Array([
		Vector2(-1.2, -1.1), Vector2(2.2, -2.4), Vector2(5.0, -2.7), Vector2(8.4, -1.7), Vector2(7.9, -1.2), Vector2(9.7, -.75), Vector2(8.9, -.2),
		Vector2(9.2, .3), Vector2(6.0, .55), Vector2(3.9, 1.0), Vector2(6.2, 3.1), Vector2(5.8, 3.8), Vector2(2.2, 2.3), Vector2(-1.2, 1.1)
	]),
	# Flat against something.
	PackedVector2Array([
		Vector2(-1.2, -1.1), Vector2(2.0, -1.5), Vector2(4.9, -1.5), Vector2(7.7, -1.2), Vector2(7.6, -.8), Vector2(9.1, -.55), Vector2(8.6, -.1),
		Vector2(8.4, .3), Vector2(5.7, .55), Vector2(4.5, .6), Vector2(5.8, 1.1), Vector2(5.3, 1.6), Vector2(2.1, 1.6), Vector2(-1.2, 1.1)
	]),
	# Down in a pocket.
	PackedVector2Array([
		Vector2(-1.2, -1.1), Vector2(.2, -1.3), Vector2(.6, -1.2), Vector2(.9, -1.0), Vector2(1.0, -.7), Vector2(1.2, -.3), Vector2(1.2, 0.),
		Vector2(1.2, .4), Vector2(1.0, .7), Vector2(.9, .9), Vector2(.7, 1.1), Vector2(.5, 1.2), Vector2(.2, 1.3), Vector2(-1.2, 1.1)
	]),
]


static func shape(kind: int) -> PackedVector2Array:
	return _shapes[kind]
