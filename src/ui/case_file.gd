extends "res://src/ui/drawing.gd"
## The hotel key rack and the illustrated case file share the HUD's safe
## anchors. The rack only knows a room's address, light and aiming position.
const PORTRAITS = preload("res://src/ui/plates/witnesses.svg")
const STEEL := Color("a3bcde")
const LACQUER := Color("070b22")
# The dossier uses stable room colours, even after a player cuts power.
const TOKYO_ROOMS := [Color("ffbc6a"), Color("ff528e"), Color("54e7ff")]
const SHELL := Rect2(75, 142, 1450, 461)


func _rack_wing(x: float, y: float, side: float) -> void:
	_pose(V(x, y), 0., V(side, 1.))
	p("ffd18b", [0, 0, 10, -4, 74, -4, 67, -1, 10, -1])
	p("c58458", [8, 3, 65, 3, 54, 6, 18, 6])
	p("986245", [23, 9, 50, 9, 43, 11, 28, 11])
	p(GOLD, [74, 4, 82, -4, 90, 4, 82, 12])
	p(LACQUER, [79, 4, 82, 1, 85, 4, 82, 7])
	_pose()


func _key_tile(
	at: Vector2, size: Vector2, number: int, lit: bool, focused: bool, held: bool
) -> void:
	_pose(at + Vector2.DOWN * float(held) * 2.)
	var w := size.x * .5 - 4.
	var h := size.y * .5 - 5.
	var rim := Color("996243") if lit else Color("465575")
	var ink := Color("ffe5ac") if lit else STEEL
	var high := Color("654332") if lit else Color("1e2947")
	var low := Color("30182a") if lit else Color("111a34")
	if focused or held:
		rim = CREAM
		ink = LACQUER
		high = Color("fff5d6") if lit else Color("e0f5ff")
		low = Color("ffae4c") if lit else Color("7eb6e6")
		if held:
			high = low
	box("020617", -w - 2, -h - 1, w * 2 + 4, h * 2 + 5)
	g(
		high,
		low,
		[-w + 5, -h, w - 5, -h, w, -h + 5, w, h - 5, w - 5, h, -w + 5, h, -w, h - 5, -w, -h + 5]
	)
	l(
		rim,
		[
			-w,
			h - 5,
			-w,
			-h + 5,
			-w + 5,
			-h,
			w - 5,
			-h,
			w,
			-h + 5,
			w,
			h - 5,
			w - 5,
			h,
			-w + 5,
			h,
			-w,
			h - 5
		],
		2.5 if focused else 1.5
	)
	if focused or held:
		# A notch at both ends remains visible without colour.
		for side in [-1., 1.]:
			var end: float = h * side
			p(CREAM, [-9, end + side * 3, 0, end + side * 7, 9, end + side * 3])
	elif lit:
		l("fff0b0", [-14, -h + 1, 14, -h + 1], 2.8)
		glow(V(0., -h), 27., "ffb0226a", .43)
		l("8c543f", [-w + 6, h - 2, w - 6, h - 2], 1.5)
	else:
		l("546187", [-w + 9, h - 3, w - 9, h - 3], 1.3)
	label(str(number), V(0, 10), 27, ink, FONT)
	_pose()


func room_directory(stage, aim: Vector2, bounds: Rect2, held: String) -> void:
	var at := bounds.get_center()
	var y := bounds.position.y
	var rim := bounds.grow_individual(11, 54, 11, 11)
	panel(rim.grow(3.), 20., LACQUER, Color("03031b80"), 5.)
	plate(rim, 17., Color("dba872"), Color("0b1026f6"))
	l("664858", [bounds.position.x, y - 3, bounds.end.x, y - 3], 1.4)
	var loc: String = stage.focus_label(aim)
	var suite = stage.suite_at(aim)
	label(loc, V(at.x, y - 15), 32, CREAM)
	for side in [-1., 1.]:
		_rack_wing(at.x + side * 116., y - 32, side)
	var cols: int = stage.COLUMNS
	var size := bounds.size / V(cols, 3)
	for i in stage.rooms.size():
		var room = stage.rooms[i]
		var row: int = i / cols
		var col: int = i % cols
		var id := 100 * (4 - row) + col + 1
		var center := bounds.position + V(col + .5, row + .5) * size
		var lit: bool = room.lit and room.level > .2
		_key_tile(center, size, id, lit, room == suite, held == "suite_%d" % i)


func _marquee() -> void:
	# Borrow the stepped fan motif engraved on the Marlowe canopy.
	for i in range(-3, 4):
		var u := Vector2.UP.rotated(i * .34)
		var n := u.orthogonal()
		var reach := 44. - absf(i) * 4.
		draw_colored_polygon(
			PackedVector2Array([u * 5., u * reach - n * 4., u * reach + n * 4.]),
			PALE if i % 2 == 0 else BRASS
		)
	l(BRASS, [-28, 0, 28, 0], 2.3)
	l(GOLD, [-19, 6, 19, 6], 2.6)


func _room_clues() -> void:
	# The green glass and the birdcage share one line in the notes.
	l("fbbb5b", [-24, 17, -24, -6], 4.)
	l("ffdb83", [-37, 16, -10, 16], 3.)
	glow(V(-24, -1), 41., "ffa33085")
	p("fff39d", [-39, -7, -9, -7, -17, -1, -31, -1])
	g("b7ffc6", "08a679", [-44, -7, -40, -19, -35, -22, -14, -22, -8, -19, -4, -7])
	l("f9fff1", [-38, -17, -34, -19, -23, -19], 1.8)
	l("f9cf75", [10, 17, 10, -9, 15, -17, 25, -21, 35, -17, 40, -9, 40, 17], 2.5)
	l(BRASS, [25, -26, 25, -21, 18, -8, 18, 17], 2.)
	l(BRASS, [25, -21, 32, -8, 32, 17], 2.)
	l(GOLD, [8, -7, 42, -7], 2.)
	box(BRASS, 6, 16, 38, 4)
	p(ACCENT, [16, 13, 24, 0, 27, -2, 30, -1, 34, 3, 30, 3, 27, 9, 22, 9])


func _transformers(powered: bool) -> void:
	for x in [-17., 17.]:
		var cap := ACCENT if powered else STEEL
		for u in [-6., 6.]:
			l(CREAM, [x + u, -15, x + u, -24], 3.)
			box(STEEL, x + u - 3, -21, 7, 2)
		box("324673", x - 12., -15, 24, 31)
		box(cap, x - 14., -16, 28, 3)
		box(cap, x - 14., 15, 28, 3)
		l(STEEL, [x - 12, -13, x - 12, 14], 1.8)
		p(cap, [x, -11, x - 8, 3, x, 3, x - 3, 12, x + 8, -2, x + 1, -2, x + 5, -11])
	l("746586", [-37, 22, 37, 22], 2.7)


# A sketch of Grey's desk set, drawn in the same ink as the witness notes.
func _desk_phone(connected: bool) -> void:
	var ink := BRASS if connected else STEEL
	p(ink, [-24, 15, -22, 8, -14, 1, -10, -6, 10, -6, 14, 1, 22, 8, 24, 15])
	box(ink, -26, 15, 52, 3)
	p(LACQUER, [-19, 14, -8, 2, -9, 14])
	dot(LACQUER, 0, 6, 10)
	dot(ink, 0, 6, 8)
	dot(LACQUER, 0, 6, 4)
	for i in 10:
		var point := Vector2.from_angle(i * .56 + 1.25) * 6.
		dot(LACQUER, point.x, 6. + point.y, 1.17)
	p(
		ink,
		[-28, -5, -26, -13, -15, -18, 15, -18, 26, -13, 28, -5, 16, -4, 13, -10, -13, -10, -16, -4]
	)
	l(CREAM, [-24, -13, -15, -17, 14, -17], 1.7)
	l(ink, [24, -5, 30, 0, 30, 12, 26, 12], 2.)


func _captions() -> void:
	var at := V(103., 170.)
	draw_texture_rect(PORTRAITS, Rect2(at, V(560, 342)), false)
	draw_rect(Rect2(at, V(560, 342)).grow(2), Color("c6a06e"), false, 2.)
	for x in [at.x, at.x + 560]:
		var sense := 1. if x == at.x else -1.
		for y in [at.y, at.y + 342]:
			var sign_y := 1. if y == at.y else -1.
			p(
				BRASS,
				[
					x - sense * 5,
					y + sign_y * 30,
					x - sense * 5,
					y - sign_y * 5,
					x + sense * 30,
					y - sign_y * 5
				]
			)
			l(CREAM, [x - sense * 5, y + sign_y * 26, x + sense * 26, y - sign_y * 5], 1.5)
	glow(V(221, 550), 132, "e25f203b", .34)
	label("Grey", V(224, 561), 42, PALE)
	diamond(V(126, 547), 10., ACCENT)
	diamond(V(323, 547), 10., ACCENT)
	label("Visitor", V(510, 561), 42, Color("d5e8fa"))
	diamond(V(381, 547), 10., STEEL)
	diamond(V(639, 547), 10., STEEL)


func case_notes(stage) -> void:
	plate(SHELL, 24., BRASS, Color("0a0d25"))
	panel(SHELL.grow(-10), 19., Color.TRANSPARENT, Color("77553d"), 1.5)
	_captions()
	_pose(V(740, 211))
	_marquee()
	_pose()
	left("The Marlowe", 792, 221, 53, PALE)
	filigree(1172, 202, 127.)
	filigree(1475, 202, -126.)
	diamond(V(1323, 202), 12, BRASS)
	_fitted("Grey wears a white shirt and dark suspenders.", 708, 273, 31, PALE, FONT, 778.)
	_fitted("Wait for smoke. Spare the man in the hat.", 708, 316, 31, SKY, FONT, 778.)
	l("634851", [708, 341, 1480, 341], 1.5)
	var powered: bool = stage.service.powered
	var connected: bool = stage.service.connected
	_pose(V(753, 380))
	_room_clues()
	_pose(V(753, 445))
	_transformers(powered)
	_pose(V(753, 510))
	_desk_phone(connected)
	_pose()
	var power := "Grey keeps matches for power cuts."
	var phone := "He always answers his room phone."
	if not powered:
		power = "Lights out. Watch for a match."
	if not connected:
		phone = "The phone line is down."
	_fitted("Look for a green lamp and a brass cage.", 826, 390, 31, PALE, FONT, 657.)
	_fitted(power, 826, 455, 31, GOLD if powered else SKY, FONT, 657.)
	_fitted(phone, 826, 520, 31, PALE if connected else SKY, FONT, 657.)
	l("634851", [708, 545, 1480, 545], 1.5)
	for i in 6:
		box(BRASS, 725 + (i % 3) * 11, 557 + floori(i / 3.) * 11, 8, 8)
	_fitted("Zoom in and tap a room number to aim.", 775, 578, 29, SKY, FONT, 706.)


func tokyo_notes(stage) -> void:
	var trail = stage.case
	plate(SHELL, 19., Color("c7a173"), Color("090d25fa"))
	var top := V(118, 199)
	_pose(top, 0., V(.71, .71))
	_emblem("tokyo")
	_pose()
	left("Tokyo", 175, 218, 45, PALE)
	left("CONTACT SHEET", 355, 209, 23, ACCENT, FONT)
	l("785657", [110, 246, 721, 246], 1.6)
	l("755263", [754, 177, 754, 566], 1.6)
	left("The red case", 800, 219, 46, PALE)
	left("01", 803, 303, 30, GOLD, FONT)
	left("Follow the scarf and the brass clasp.", 870, 303, 30, PALE, FONT)
	left("02", 803, 376, 30, GOLD, FONT)
	left("Aim at each greeting until the seal", 870, 376, 30, PALE, FONT)
	left("appears. Missed one? He circles back.", 870, 414, 30, PALE, FONT)
	left("03", 803, 487, 30, GOLD, FONT)
	left("Once both are known, take out all three.", 870, 487, 30, PALE, FONT)
	left("The next shot starts the escape.", 870, 525, 30, ACCENT, FONT)
	for i in 3:
		var id: int = 0 if i == 0 else (trail.known[i - 1] if i <= trail.known.size() else -1)
		var y := 309. + 107. * i
		var tint := Color("b7c1ea") if id < 0 else GOLD
		var down: bool = trail.kills.has(id)
		if down:
			tint = RED
		panel(Rect2(117, y - 38, 79, 76), 9, Color("191c36"), tint, 1.8)
		if id < 0:
			label("?", V(157, y + 15), 42, tint)
		elif id == 0:
			_pose(V(157, y), 0., V(.52, .52))
			_emblem("tokyo")
			_pose()
		else:
			var light: Color = TOKYO_ROOMS[trail.Journey.floor_of(id)]
			glow(V(157, y), 45, Color(light, .7))
			diamond(V(157, y), 23, tint)
		var name_tag: String = trail.Journey.PEOPLE[id] if id >= 0 else "Contact %d" % i
		var where := "Wait for the greeting"
		if id == 0:
			where = "Courier"
		elif id > 0:
			where = trail.Journey.ROOMS[trail.Journey.floor_of(id)]
		left(name_tag, 224, y + 11, 34, tint)
		_fitted("Down" if down else where, 469, y + 8, 25, SKY, FONT, 258.)
