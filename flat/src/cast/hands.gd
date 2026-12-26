extends RefCounted
## Mitten hands, cut from nine corners. The palm runs along x, the thumb is up.
const RELAX := 0
const GRIP := 1
const PINCH := 2
const OPEN := 3
const PALM := 4
const POINT := 5
const HIDDEN := 6
const SIZE := 9

static var _shapes: Array[PackedVector2Array] = [
	PackedVector2Array([Vector2(-.3, -1.5), Vector2(3.1, -2.1), Vector2(6.0, -1.8), Vector2(8.4, -1.), Vector2(6.3, .4), Vector2(4.0, .8), Vector2(5.3, 2.3), Vector2(1.9, 2.1), Vector2(-.3, 1.5)]),
	PackedVector2Array([Vector2(-.3, -1.5), Vector2(2.3, -2.5), Vector2(5.0, -2.4), Vector2(5.9, -.7), Vector2(5.7, 1.1), Vector2(4.7, 1.6), Vector2(4.3, 2.6), Vector2(1.7, 2.2), Vector2(-.3, 1.5)]),
	PackedVector2Array([Vector2(-.3, -1.5), Vector2(3.0, -1.9), Vector2(5.8, -1.1), Vector2(8.2, .4), Vector2(6.6, .9), Vector2(5.0, .9), Vector2(7.5, 1.7), Vector2(2.3, 2.3), Vector2(-.3, 1.5)]),
	PackedVector2Array([Vector2(-.3, -1.5), Vector2(2.8, -2.6), Vector2(6.7, -3.3), Vector2(9.0, -1.2), Vector2(6.7, .5), Vector2(3.9, .9), Vector2(5.2, 4.0), Vector2(1.8, 2.4), Vector2(-.3, 1.5)]),
	PackedVector2Array([Vector2(-.3, -1.4), Vector2(3.3, -1.8), Vector2(6.5, -1.3), Vector2(9.0, -.5), Vector2(6.5, .2), Vector2(4.1, .5), Vector2(4.9, 1.6), Vector2(1.8, 1.7), Vector2(-.3, 1.5)]),
	PackedVector2Array([Vector2(-.3, -1.5), Vector2(2.5, -2.4), Vector2(4.7, -1.9), Vector2(5.3, -.4), Vector2(9.4, .3), Vector2(9.3, 1.1), Vector2(4.6, 1.5), Vector2(1.9, 2.2), Vector2(-.3, 1.5)]),
	PackedVector2Array([Vector2(-.3, -1.4), Vector2(.4, -1.4), Vector2(.9, -1.2), Vector2(1.2, -.8), Vector2(1.3, 0.), Vector2(1.2, .8), Vector2(.9, 1.2), Vector2(.4, 1.4), Vector2(-.3, 1.4)]),
]


static func shape(kind: int) -> PackedVector2Array:
	return _shapes[kind]
