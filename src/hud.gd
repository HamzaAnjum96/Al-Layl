extends "res://src/ui/heraldry.gd"
## The dial and buttons stay outside the magnified world.
const HEAD = preload("res://art/Head.ttf")
const FONT = preload("res://art/Text.ttf")
const GOLD := Color("ffe2a2")
const PALE := Color("ffedc6")
const BLUE := Color("100e29f5")
const RED := Color("ff5141")
const FIRE := Vector2(1512, 813)
const SCOPE := Vector2(1369, 825)
const PAUSE := Vector2(1541, 54)
const RESUME := Rect2(1248, 756, 294, 98)
const AGAIN := Rect2(1030, 753, 200, 99)
const MUTE := Rect2(1156, 11, 293, 98)
const RESTART := Rect2(1030, 749, 218, 111)
const CONTINUE := Rect2(663, 758, 274, 89)
const LEAVE := Rect2(353, 749, 218, 111)
const ACCEPT := Rect2(70, 766, 260, 81)
const NEXT := Rect2(1457, 20, 109, 100)
const PREV := Rect2(1186, 20, 116, 100)
const LIBRARY := Rect2(33, 20, 311, 100)
const OPEN_BOOK := Rect2(908, 19, 260, 101)
const SKIP := Rect2(30, 127, 260, 82)
const SOUND := Rect2(788, 19, 106, 101)
const RETURN := Rect2(45, 23, 322, 100)
const ACCENT := Color("ffbc57")
var game


func tile_rect(i: int) -> Rect2:
	return Rect2(84 + 492 * i, 191, 448, 590)


func _brief_action(at: Vector2) -> String:
	if game.ledger_open:
		if RETURN.has_point(at):
			return "book"
		for i in 3:
			var index: int = game.page * 3 + i
			if index < game.catalog.size() and tile_rect(i).has_point(at):
				return "pick_%d" % index
		if game.catalog.size() <= 3:
			return ""
	else:
		if RESUME.has_point(at):
			return "start"
		if SOUND.has_point(at):
			return "mute"
		if OPEN_BOOK.has_point(at) and not game.preview:
			return "book"
	if not game.preview and game.catalog.size() > 1:
		if NEXT.has_point(at):
			return "next"
		if PREV.has_point(at):
			return "prev"
	return ""


func button_at(at: Vector2) -> String:
	if game.readying:
		return _brief_action(at)
	if game.paused:
		return _pause_action(at)
	if game.result != "":
		return _menu_action(at)
	return _play_action(at)


func _pause_action(at: Vector2) -> String:
	if at.distance_to(PAUSE) < 59. or CONTINUE.has_point(at):
		return "pause" if game.pending_action == "" else "cancel"
	if game.pending_action != "":
		return "confirm" if ACCEPT.has_point(at) else ""
	if RESTART.has_point(at):
		return "replay"
	if LEAVE.has_point(at) and not game.preview:
		return "brief"
	if MUTE.has_point(at):
		return "mute"
	return ""


func primary_action() -> String:
	if not game.won() or game.preview:
		return "replay"
	return "next" if game.selection + 1 < game.catalog.size() else "book"


func _menu_action(at: Vector2) -> String:
	if game.finish < game.RESULTS_AT:
		return ""
	if RESUME.has_point(at):
		return primary_action()
	if game.preview:
		return ""
	if AGAIN.has_point(at):
		return "replay" if game.won() else "briefing"
	return "book" if LIBRARY.has_point(at) else ""


func _play_action(at: Vector2) -> String:
	if game.can_skip() and SKIP.has_point(at):
		return "skip"
	if at.distance_to(PAUSE) < 59. or _objective().grow(8.).has_point(at):
		return "pause"
	if at.distance_to(FIRE) < 80.:
		return "fire"
	if at.distance_to(SCOPE) < 70.:
		return "zoom"
	return "aim"


func label(
	msg: String, at: Vector2, size: int, c: Color = PALE, font: Font = HEAD, shadow := false
) -> void:
	var where := at - V(font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * .5, 0)
	if shadow:
		draw_string_outline(
			font, where, msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color("140e26ad")
		)
	draw_string(font, where, msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size, c)


func panel(bounds: Rect2, cut: float, fill: Color, stroke: Color, w := 2.) -> void:
	var a := bounds.position.x
	var b := bounds.position.y
	var x := bounds.end.x
	var y := bounds.end.y
	var line := pts(
		[
			a + cut,
			b,
			x - cut,
			b,
			x,
			b + cut,
			x,
			y - cut,
			x - cut,
			y,
			a + cut,
			y,
			a,
			y - cut,
			a,
			b + cut
		]
	)
	draw_colored_polygon(line, fill)
	line.append(line[0])
	draw_polyline(line, stroke, w, true)


func circle(at: Vector2, r: float, c: Color, w: float = 2.) -> void:
	draw_arc(at, r, 0., TAU, 160, c, w, true)


func diamond(at: Vector2, s: float, c: Color) -> void:
	var a := at.x
	var b := at.y
	l(c, [a - s, b, a, b - s, a + s, b, a, b + s, a - s, b], 1.8)
	star(c, a, b, s * .56)


func reticle() -> void:
	var at: Vector2 = game.screen(game.aim)
	var z: float = smoothstep(1.05, 1.58, game.zoom)
	var blocked: bool = game.sight == "body"
	var operator: bool = game.sight == "operator"
	var bright: bool = operator or game.sight in ["paper", "lens"]
	var line_color := Color("ff5740") if blocked else GOLD if bright else Color("fff7ce")
	if blocked and not game.paused:
		var w := 16. + 5. * z
		for sign_x in [-1., 1.]:
			var axis := Vector2(sign_x, 1) * w
			draw_line(at - axis, at + axis, INK, 6., true)
			draw_line(at - axis, at + axis, RED, 3.3, true)
		if z > .7:
			var spot: Vector2 = (at + V(0., -99.)).clamp(V(115., 134.), V(1485., 774.))
			panel(Rect2(spot - V(99, 22), V(198, 44)), 10., Color("210b1ae6"), RED, 1.6)
			label("HOLD FIRE", spot + V(0, 9), 23, Color("ffb785"), FONT)
	if operator and not game.paused:
		# Open gold corners distinguish the watch from protected figures,
		# even where the beam is bright enough to wash out the crosshair.
		for dx in [-1., 1.]:
			for dy in [-1., 1.]:
				var corner := at + V(dx, dy) * (19. + 11. * z)
				var marks := PackedVector2Array(
					[corner - V(12. * dx, 0.), corner, corner - V(0., 12. * dy)]
				)
				draw_polyline(marks, INK, 5., true)
				draw_polyline(marks, GOLD, 2.5, true)
	elif bright and not game.paused:
		for j in 4:
			draw_arc(at, 26. + z * 12., j * PI * .5 + .32, j * PI * .5 + 1.22, 12, CREAM, 2.2, true)
	if game.flash_left > 0. and game.last_kind != "air":
		var u: float = 1. - game.flash_left / .32
		var pos: Vector2 = game.screen(game.last_impact)
		for j in 4:
			var dir := Vector2.ONE.rotated(j * PI / 2.)
			draw_line(
				pos + dir * (12. + 11. * u),
				pos + dir * (22. + 17. * u),
				Color(CREAM, 1. - u),
				3.,
				true
			)
	if z > .001:
		var ink := Color(.03, .019, .069, z)
		for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(at + dir * 11., at + dir * 541., ink, 2.45, true)
			var normal: Vector2 = dir.orthogonal()
			for i in range(1, 10):
				var mark: Vector2 = at + dir * 56. * i
				var span := 10. if i % 2 == 0 else 6.
				draw_line(mark + normal * span, mark - normal * span, ink, 2., true)
		draw_circle(at, 7.7, Color(.18, .02, .06, z), true, -1, true)
		draw_circle(at, 5.8, Color(1., .06, .053, z), true, -1, true)
	if z < 1.:
		for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var a: Vector2 = at + dir * (9. + game.shake * 16.)
			var b: Vector2 = a + dir * 14.
			draw_line(a, b, Color(.12, .033, .091, .53 * (1 - z)), 5.1, true)
			draw_line(a, b, Color(line_color, 1. - z), 2.6, true)
		draw_circle(at, 1.75, Color(1., .91, .71, 1. - z), true, -1, true)


func left(
	msg: String, x: float, y: float, size: int, color: Color = PALE, font: Font = HEAD, width := -1.
) -> void:
	draw_string(font, V(x, y), msg, HORIZONTAL_ALIGNMENT_LEFT, width, size, color)


func shade(top: bool, strength := 1.) -> void:
	var y := 0. if top else 900.
	var edge := 206. if top else 590.
	var middle := 70. if top else 750.
	var solid := Color("060922")
	var a := Color(solid, strength)
	var b := Color(solid, strength * .84)
	var c := Color(solid, 0.)
	if top:
		g(a, b, [0, y, 1600, y, 1600, middle, 0, middle])
	else:
		g(b, a, [0, middle, 1600, middle, 1600, y, 0, y])
	if top:
		g(b, c, [0, middle, 1600, middle, 1600, edge, 0, edge])
	else:
		g(c, b, [0, edge, 1600, edge, 1600, middle, 0, middle])


func crest(at: Vector2, size: float) -> void:
	for i in 2:
		draw_set_transform(at, i * PI / 4., Vector2.ONE * size)
		l(GOLD, [-28, -28, 28, -28, 28, 28, -28, 28, -28, -28], 1.8)
	draw_set_transform(at, 0., Vector2.ONE * size)
	var outer := PackedVector2Array()
	for i in 37:
		outer.append(Vector2.from_angle(lerpf(-1.83, .31, i / 36.) - TAU * i / 36.) * 20.)
	var a := outer[0]
	var b := outer[-1]
	for i in range(1, 24):
		var u := i / 24.
		outer.append(b.lerp(a, u) + V(-7., 7.) * (4. * u * (1. - u)))
	draw_colored_polygon(outer, GOLD)
	star(GOLD, 9, -10, 6.)
	draw_set_transform(Vector2.ZERO)


func chevron(at: Vector2, s: float, color: Color) -> void:
	draw_polyline(
		PackedVector2Array([at + V(-6 * s, -12), at + V(6 * s, 0), at + V(-6 * s, 12)]),
		color,
		3.,
		true
	)


func primary(text: String, action: String) -> void:
	var r := CONTINUE if game.paused else RESUME
	var held: bool = game.held == action
	var tint := Color("edac54") if held else GOLD
	panel(r, 18., tint, PALE, 2.)
	panel(r.grow(-7.), 14., Color.TRANSPARENT, Color("a45f33a3"), 1.5)
	label(text, r.get_center() + V(-11., 11.), 31, BLUE)
	chevron(r.end - V(37, 44), 1., BLUE)


func _fitted(msg: String, x: float, y: float, size: int, c: Color, font: Font, w: float) -> void:
	var pixels := font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	left(msg, x, y, mini(size, floori(w * size / maxf(1., pixels))), c, font, w)


func _band() -> void:
	shade(false, 1.)
	g("0c0c2d4a", "07071af9", [0, 720, 1130, 708, 1600, 685, 1600, 900, 0, 900])
	l("ebbf735c", [0, 735, 141, 735, 169, 711, 1077, 711, 1112, 732, 1600, 732], 1.7)
	g("d9b76b88", "d9b76b00", [187, 710, 1100, 710, 1100, 712, 187, 712], 0)


func _arrows(n: int, total: int) -> void:
	chevron(PREV.get_center(), -1., GOLD)
	chevron(NEXT.get_center(), 1., GOLD)
	label("%02d  /  %02d" % [n, total], V(1376, 80), 28, PALE, FONT)


func _sound_icon() -> void:
	var c := SOUND.get_center()
	draw_set_transform(c)
	p(GOLD, [-22, -6, -13, -6, -2, -16, -2, 16, -13, 6, -22, 6])
	if game.muted:
		l(GOLD, [6, -7, 20, 7], 3.)
		l(GOLD, [6, 7, 20, -7], 3.)
	else:
		for r in [12., 21.]:
			draw_arc(V(-1, 0), r, -.82, .82, 17, GOLD, 2.8, true)
	draw_set_transform(Vector2.ZERO)


func _book_icon() -> void:
	var c := OPEN_BOOK.get_center()
	for i in [-1., 1.]:
		draw_set_transform(c + V(-83., 0.), 0., V(i, 1))
		l(GOLD, [0, 16, 0, -12, 7, -15, 20, -15, 20, 12, 8, 12, 0, 16], 2.4)
	draw_set_transform(Vector2.ZERO)
	label("Contracts", c + V(28, 10), 29, GOLD, FONT)


func intro() -> void:
	shade(true, .83)
	crest(V(84, 75), 1.1)
	left("Al Layl", 145, 94, 56)
	_sound_icon()
	if not game.preview:
		_book_icon()
		if game.catalog.size() > 1:
			_arrows(game.selection + 1, game.catalog.size())
	_band()
	var slide := 1. - smoothstep(0., .39, game.brief_time)
	insignia(V(109, 802), .92 - .18 * slide, game.contract.motif, game.brief_time)
	_fitted(game.contract.title, 217 + 48. * slide, 792, 65, PALE, HEAD, 718.)
	_fitted(game.contract.brief, 219, 849 + 19. * slide, 29, Color("f6f0eb"), FONT, 994.)
	var n: int = game.contract.solution_count()
	for i in mini(n, 6):
		tick_mark(V(1184. - (mini(n, 6) - 1 - i) * 39., 773), i < game.solutions.size())
	primary("Begin", "start")


func _caption(mission, found: Dictionary) -> String:
	if not found.is_empty():
		for rule in mission.endings:
			if rule.success and not found.has(rule.id) and rule.clue != "":
				return rule.clue
		if found.size() == mission.solution_count():
			return "All solutions found"
	return mission.objective


func _book_entry(index: int, found: Dictionary) -> void:
	var bounds := tile_rect(index % 3)
	var delay: float = (index % 3) * .04
	bounds.position.y += 34. * (1. - smoothstep(delay, delay + .29, game.book_age))
	var top := bounds.position
	var mission = game.catalog[index]
	var chosen: bool = game.held == "pick_%d" % index
	var border := GOLD if chosen or index == game.selection else Color("9c896b")
	panel(bounds.grow(5.), 13., Color("24204b") if chosen else Color("0b0c28"), border, 2.)
	panorama(top, mission.motif)
	box(border, top.x, top.y + 233, 448, 2)
	insignia(top + V(224, 233), .71, mission.motif, game.brief_time)
	var center := top + V(224, 0)
	var state := (
		"MASTERED"
		if found.size() == mission.solution_count()
		else "CLEARED" if not found.is_empty() else "CONTRACT"
	)
	label("%s   %02d" % [state, index + 1], center + V(0, 338), 24, ACCENT, FONT)
	var w := HEAD.get_string_size(mission.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 49).x
	label(mission.title, center + V(0, 405), mini(49, floori(410. * 49. / maxf(w, 1.))))
	var n: int = mission.solution_count()
	if n <= 8:
		for j in n:
			tick_mark(center + V((j - (n - 1) * .5) * 47., 454), j < found.size(), 1.19)
	else:
		label("%d / %d" % [found.size(), n], center + V(0, 462), 26, GOLD, FONT)
	var caption := _caption(mission, found)
	draw_multiline_string(
		FONT, top + V(27, 522), caption, HORIZONTAL_ALIGNMENT_CENTER, 394., 25, 2, Color("e1d9cf")
	)


func ledger() -> void:
	box("060720eb", 0, 0, 1600, 900)
	chevron(V(60, 70), -1., GOLD)
	left("Back", 87, 81, 30, GOLD, FONT)
	label("Contracts", V(800, 116), 64)
	diamond(V(592, 94), 15., GOLD)
	diamond(V(1008, 94), 15., GOLD)
	var total := 0
	var cleared := 0
	var discoveries := 0
	for i in game.catalog.size():
		var mission = game.catalog[i]
		var found: Dictionary = game.record.get(mission.id, {})
		total += mission.solution_count()
		discoveries += found.size()
		if not found.is_empty():
			cleared += 1
		if i >= 3 * game.page and i < 3 * (game.page + 1):
			_book_entry(i, found)
	if game.catalog.size() > 3:
		_arrows(game.page + 1, ceili(game.catalog.size() / 3.))
	var tally := (
		"%d / %d contracts cleared       ·       %d / %d solutions found"
		% [cleared, game.catalog.size(), discoveries, total]
	)
	if discoveries == total:
		tally = "Every solution found    ·    %d / %d" % [discoveries, total]
		for x in [525., 1075.]:
			star(ACCENT, x, 849, 16)
			glow(V(x, 849), 46., "ff791540")
	elif cleared == game.catalog.size():
		tally = "All contracts cleared       ·       %d / %d solutions found" % [discoveries, total]
	label(tally, V(800, 859), 28, GOLD, FONT)


func aim_buttons() -> void:
	var hold: bool = game.held == "fire"
	dot("070922c2", FIRE.x, FIRE.y, 62.)
	circle(FIRE, 61., PALE, 2.25)
	var gold := (
		Color("ff734a")
		if game.resisted > 0.
		else (
			Color("ada6a5")
			if game.cooldown > 0. or game.rounds == 0
			else GOLD if not hold else Color("ff985b")
		)
	)
	circle(FIRE, 51., Color(gold, .57), 1.5)
	circle(FIRE, 24., gold, 1.8)
	for dir in [Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2.RIGHT]:
		draw_line(FIRE + dir * 10, FIRE + dir * 35, gold, 2.8, true)
	draw_circle(FIRE, 3., gold)
	if game.cooldown > 0:
		draw_arc(
			FIRE,
			56.,
			-PI / 2,
			TAU * (1. - game.cooldown / game.contract.recovery) - PI / 2,
			72,
			RED,
			4.,
			true
		)
	dot("060822d2", SCOPE.x, SCOPE.y, 45.)
	circle(SCOPE, 45., GOLD)
	label("%d×" % game.power, SCOPE + V(0, 10.), 31, GOLD)
	dot("070821aa", PAUSE.x, PAUSE.y, 29.)
	circle(PAUSE, 29., GOLD)
	for x in [-6, 6]:
		box(GOLD, PAUSE.x + x - 2.5, PAUSE.y - 11, 5, 22)


func _headline() -> String:
	return game.session.hint.title if game.session.hint else game.contract.objective


func _objective() -> Rect2:
	var width := HEAD.get_string_size(_headline(), HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x + 107.
	return Rect2(34, 27, width, 68)


func status() -> void:
	var bounds := _objective()
	var c := GOLD.lerp(
		Color("ff931d"), (.5 - .5 * cos(game.highlight * 11.)) * smoothstep(0., .35, game.highlight)
	)
	panel(bounds, 15., Color("070a24ec"), c, 1.8)
	diamond(V(72, 61), 17., c)
	left(_headline(), 108, 73, 34)
	var remain: float = maxf(0., game.limit - game.session.elapsed)
	if game.session.facts.get("alarm", false):
		remain = maxf(0., game.contract.deadline - game.session.elapsed)
	# Once the chase starts the carrier may leave before the hard limit.
	if (not game.session.facts.get("alarm", false) or remain < 5.) and game.exposure() <= .001:
		var tint := Color("ff8a66") if remain <= 5. else CREAM
		var at := V(bounds.end.x + 54., 61.)
		panel(Rect2(at - V(42, 29), V(84, 58)), 13., Color("080923e9"), Color("b8996c"), 1.4)
		label("%ds" % ceili(remain), at + V(0, 10), 28, tint, FONT)
	if game.can_skip():
		var fill := Color("443054") if game.held == "skip" else Color("090d29d9")
		panel(SKIP, 15., fill, Color("e4c584bb"))
		chevron(V(60, 168), 1., GOLD)
		chevron(V(74, 168), 1., GOLD)
		_fitted(game.contract.skip_label, 99, 179, 30, PALE, FONT, 178.)
	var danger: float = game.exposure()
	if danger > .001:
		var warn := Color("ffbf52").lerp(RED, danger)
		panel(Rect2(598, 30, 404, 80), 15., Color("160a23ed"), warn)
		label("IN THE LIGHT", V(800, 69), 26, CREAM, FONT)
		box("53333d", 622, 84, 356, 9)
		box(warn, 622, 84, 356. * danger, 9)
	for i in game.contract.rounds:
		var xx: float = 60. + i * 26.
		var brass := GOLD if i < game.rounds else Color("685978")
		p(brass, [xx - 5, 824, xx - 4, 814, xx, 805, xx + 4, 814, xx + 5, 824])
		p(brass, [xx - 6, 856, xx - 5, 825, xx + 5, 825, xx + 6, 856])
		box(brass, xx - 7, 859, 14, 3)
	if game.resisted > 0.:
		label("Cycling", V(1512, 715), 26, GOLD, FONT, true)
	if game.message_time > .0 and not game.message.is_empty():
		label(
			game.message, V(800, 844), 26, Color(PALE, minf(game.message_time * 4., 1.)), FONT, true
		)
	elif (
		game.rounds == game.contract.rounds
		and danger <= .001
		and game.power == 1
		and game.solutions.is_empty()
		and .55 < game.session.elapsed
		and game.session.elapsed < 4.6
	):
		var mobile := OS.has_feature("mobile") or OS.has_feature("web")
		var guide := (
			"Tap to aim      ·      Pinch to zoom      ·      Tap the trigger to fire"
			if mobile
			else "Click to aim      ·      Z to zoom      ·      Space to fire"
		)
		label(guide, V(814, 842), 26, PALE, FONT, true)


func pause_panel() -> void:
	# Keep the last scoped frame and sight position visible behind the menu.
	if game.zoom > 1.01:
		reticle()
	shade(true, .82)
	shade(false, .97)
	if game.pending_action != "":
		var replay: bool = game.pending_action == "replay"
		left("Restart this attempt?" if replay else "Leave this attempt?", 61, 86, 44)
		left("This will discard the current round.", 605, 80, 25, PALE, FONT)
		panel(ACCEPT, 14., BLUE, Color("ffb083"))
		label("Restart" if replay else "Leave", ACCEPT.get_center() + V(0, 10), 28, PALE)
		primary("Cancel", "cancel")
		return
	dot("080b28ec", PAUSE.x, PAUSE.y, 32.)
	circle(PAUSE, 32., GOLD, 2.)
	p(GOLD, [1533, 40, 1555, 54, 1533, 68])
	label("Unmute" if game.muted else "Mute", MUTE.get_center() + V(0, 9), 26, GOLD, FONT)
	left("Paused", 56, 83, 45)
	left(game.contract.title, 259, 80, 29, Color("c5cbe3"), FONT, 410.)
	label("Restart", RESTART.get_center() + V(0, 10), 28, PALE, FONT)
	if not game.preview:
		label("Contracts", LEAVE.get_center() + V(0, 10), 28, PALE, FONT)
	var n: int = game.rounds
	var ammo := "1 round left" if n == 1 else "%d rounds left" % n
	label(ammo + "   ·   %d×" % game.power, V(833, 74), 24, Color("d8dcf6"), FONT)
	primary("Resume", "pause")


func summary_panel() -> void:
	shade(true, .79)
	_band()
	if not game.preview:
		chevron(V(67, 70), -1., GOLD)
		left("Contracts", 103, 81, 29, PALE, FONT)
	var outcome = game.session.outcome
	var tone := GOLD if outcome.success else Color("ff9c75")
	var u := smoothstep(.93, 1.22, game.finish)
	var scale_in := 1.27 - .36 * u + .05 * sin(PI * u)
	insignia(V(108, 802), scale_in, "won" if outcome.success else "miss", game.time)
	_fitted(outcome.title, 214, 790, 56, tone, HEAD, 747.)
	_fitted(outcome.description, 217, 849, 27, PALE, FONT, 775.)
	var top_line := (
		"NEW SOLUTION" if game.discovered else "CLEARED" if outcome.success else "ATTEMPT FAILED"
	)
	label(top_line, V(1374, 65), 27, tone, FONT)
	var count: int = game.contract.solution_count()
	var stat: String = (
		"%d / %d solutions" % [game.solutions.size(), count]
		if outcome.success
		else game.contract.title
	)
	label(stat, V(1374, 104), 25, PALE, FONT)
	if not game.preview:
		label(
			"Replay" if outcome.success else "Briefing",
			AGAIN.get_center() + V(0, 10),
			29,
			GOLD,
			FONT
		)
	var act := primary_action()
	var title := "Next" if act == "next" else "Finish" if act == "book" else "Retry"
	primary(title, act)


func _draw() -> void:
	if not game or not game.session:
		return
	if not game.readying and not game.paused and game.result != "":
		modulate.a = smoothstep(.9, 1.24, game.finish)
	if game.ledger_open:
		ledger()
	elif game.readying:
		intro()
	elif game.paused:
		pause_panel()
	elif game.finish >= game.RESULTS_AT - .24:
		var appear := smoothstep(game.RESULTS_AT - .24, game.RESULTS_AT + .18, game.finish)
		draw_set_transform(V(0., 36. * (1. - appear)))
		summary_panel()
	elif game.result == "":
		reticle()
		status()
		aim_buttons()
