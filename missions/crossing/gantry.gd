extends "res://src/batch/plane.gd"
## Cached until the player marks this particular beam.
const BRASS := "e39759"
const GOLD := "ffd883"
const NAVY := "241638"
const DARK := "140f29"
var deck: float
var side: int
var marks: Array[Vector2] = []


func _paint_plane() -> void:
	place(Vector2.ZERO, 0., V(side, 1.))
	var y := deck
	# Both uprights project away from the sun onto the bridge.
	g("211332dc", "32163757", [117, y - 2, 176, y - 3, 406, y + 49, 374, y + 50])
	p("27133ac6", [141., y - 1., 159., y - 1., 321., y + 45., 298., y + 45.])
	glow(V(147., y - 1.), 75., "221034d2", .159)
	# Sunlit rims point in towards the gap between the towers.
	p(DARK, [133, -162, 163, -162, 163, y, 133, y])
	box("502443", 133, -133, 7, y + 134)
	box(BRASS, 133, -107, 2, y + 102)
	p(NAVY, [120, y, 120, y - 44, 128, y - 56, 168, y - 56, 176, y - 44, 176, y])
	box("7d3846", 120, y - 47, 56, 4)
	box("ffb169", 120, y - 47, 21, 2)
	box("ac4b43", 120, y - 43, 6, 42)
	box("ffdc84", 120, y - 43, 2, 42)
	box("642c46", 126, y - 35, 3, 25)
	box("190f29", 129, y - 7, 47, 6)
	box("834343", 129, y - 7, 47, 1.7)
	star("db7742", 148, y - 24, 15.)
	star("fff098", 148, y - 24, 12.)
	star("6b3346", 148, y - 24, 9.)
	star("e3a14f", 148, y - 24, 4.)
	for z in [132., 164.]:
		p(BRASS, [z - 2, y - 23, z, y - 27, z + 2, y - 23, z, y - 19])
	g("58203a", DARK, [-24, -158, 180, -158, 180, -129, -24, -129])
	box(BRASS, -24, -158, 180, 2)
	box(DARK, -24, -137, 202, 8)
	p(DARK, [36, -129, 62, -129, 145, -47, 145, -20])
	p("632a42", [38, -128, 47, -128, 139, -35, 139, -27])
	for i in [0, 148]:
		box(DARK, i - 13, -165, 26, 43)
		box("69304b", i - 13, -165, 8, 43)
		dot(BRASS, i, -144, 4.)
	p(NAVY, [130, -165, 130, -176, 148, -202, 166, -176, 166, -165])
	p(BRASS, [130, -176, 148, -202, 137, -175])
	dot(GOLD, 148, -201, 3.5)
	for i in 3:
		var a := 7. + i * 13.
		box(DARK, 126, a - 90., 44., 8.)
		box(BRASS, 126, a - 90., 10., 1.4)
	place(Vector2.ZERO)
	for at in marks:
		dot("ab5345", at.x, at.y, 5.)
		dot(DARK, at.x + 1, at.y - 1, 4.)
