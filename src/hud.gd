extends "res://src/ink.gd"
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
const RESUME := Rect2(1260, 758, 274, 89)
const AGAIN := Rect2(1030, 753, 200, 99)
const MUTE := Rect2(1156, 11, 293, 98)
const RESTART := Rect2(1030, 749, 218, 111)
const CONTINUE := Rect2(663, 758, 274, 89)
const LEAVE := Rect2(353, 749, 218, 111)
const ACCEPT := Rect2(70, 766, 260, 81)
const NEXT := Rect2(1457, 20, 109, 100)
const PREV := Rect2(1186, 20, 116, 100)
const LIBRARY := Rect2(33, 20, 311, 100)
var game


func button_at(at: Vector2) -> String:
	if game.readying:
		if not game.preview and game.catalog.size() > 1:
			if NEXT.has_point(at):
				return "next"
			if PREV.has_point(at):
				return "prev"
		return "start"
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


func _menu_action(at: Vector2) -> String:
	if game.finish < game.RESULTS_AT:
		return ""
	if RESUME.has_point(at):
		return "replay"
	if AGAIN.has_point(at) and not game.preview and game.catalog.size() > 1:
		return "next"
	return "brief" if LIBRARY.has_point(at) else ""


func _play_action(at: Vector2) -> String:
	if at.distance_to(PAUSE) < 59. or Rect2(0, 0, 440, 100).has_point(at):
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
			draw_line(a, b, Color(1., .96, .8, 1. - z), 2.6, true)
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


func intro() -> void:
	shade(true, .64)
	shade(false, .97)
	crest(V(85, 73), 1.04)
	left("Al Layl", 146, 88, 46)
	if game.catalog.size() > 1 and not game.preview:
		chevron(PREV.get_center(), -1., GOLD)
		chevron(NEXT.get_center(), 1., GOLD)
		label(
			"%02d   /   %02d" % [game.selection + 1, game.catalog.size()],
			V(1378, 79),
			27,
			PALE,
			FONT
		)
	left(game.contract.title, 62, 798, 55)
	left(game.contract.brief, 65, 851, 26, Color("e5e5ff"), FONT, 1170.)
	if game.solutions.size() > 0:
		diamond(V(1190, 802), 16., GOLD)
	primary("Begin", "start")


func aim_buttons() -> void:
	var hold: bool = game.held == "fire"
	dot("070922c2", FIRE.x, FIRE.y, 62.)
	circle(FIRE, 61., PALE, 2.25)
	var gold := GOLD if not hold else Color("ff985b")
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


func status() -> void:
	var headline: String = game.contract.objective
	if game.session.hint:
		headline = game.session.hint.title
	var width := HEAD.get_string_size(headline, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 109.
	panel(Rect2(34, 27, width, 64), 15., Color("070a24ec"), Color(GOLD, .86), 1.8)
	diamond(V(72, 59), 17., GOLD)
	left(headline, 108, 70, 32)
	var fraction := clampf(1. - float(game.session.elapsed) / game.contract.deadline, 0., 1.)
	var warning := GOLD if fraction > .26 else RED
	var x := 47.
	var length := width - 26.
	draw_line(V(x, 97), V(x + length, 97), Color("19112c"), 4.)
	draw_line(V(x, 97), V(x + length * fraction, 97), warning, 3.)
	for i in game.contract.rounds:
		var xx: float = 60. + i * 26.
		var c := GOLD if i < game.rounds else Color("685978")
		p(c, [xx - 5, 824, xx - 4, 814, xx, 805, xx + 4, 814, xx + 5, 824])
		p(c, [xx - 6, 856, xx - 5, 825, xx + 5, 825, xx + 6, 856])
		box(c, xx - 7, 859, 14, 3)
	if game.message_time > .0 and not game.message.is_empty():
		label(
			game.message, V(800, 844), 26, Color(PALE, minf(game.message_time * 4., 1.)), FONT, true
		)
	elif (
		game.rounds == game.contract.rounds
		and game.power == 1
		and .55 < game.time
		and game.time < 4.6
	):
		label("Tap to aim     ·     1× to zoom", V(825, 842), 23, PALE, FONT, true)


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
		label("Missions", LEAVE.get_center() + V(0, 10), 28, PALE, FONT)
	var n: int = game.rounds
	var ammo := "1 round left" if n == 1 else "%d rounds left" % n
	label(ammo + "   ·   %d×" % game.power, V(833, 74), 24, Color("d8dcf6"), FONT)
	primary("Resume", "pause")


func summary_panel() -> void:
	shade(true, .68)
	shade(false, 1.)
	chevron(V(67, 70), -1., GOLD)
	left("Missions", 102, 80, 27, PALE, FONT)
	var outcome = game.session.outcome
	var tone := GOLD if outcome.success else Color("ffac81")
	left(outcome.title, 62, 793, 55, tone)
	left(outcome.description, 65, 844, 25, PALE, FONT, 960.)
	if not game.preview and game.catalog.size() > 1:
		label("Next mission", AGAIN.get_center() + V(0, 10), 27, GOLD)
	var n: int = game.contract.solution_count()
	if outcome.success and n > 1:
		var total := "%d / %d solutions" % [game.solutions.size(), n]
		label(total, V(1427, 77), 25, GOLD, FONT)
	primary("Replay", "replay")


func _draw() -> void:
	if not game or not game.session:
		return
	if not game.readying and not game.paused and game.result != "":
		modulate.a = smoothstep(.9, 1.24, game.finish)
	if game.readying:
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
