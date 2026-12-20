extends "res://src/ui/case_file.gd"
## The dial and buttons stay outside the magnified world.
const BOOK_SIZE := 4
const Plates := preload("res://src/ui/solution_plates.gd")
const DAILY := Rect2(1325, 52, 228, 86)
const CARD := Vector2(Plates.TILE_WIDTH, 590)
const PRINT := Vector2(352, 185)
const FIRE := Vector2(1512, 813)
const SCOPE := Vector2(1369, 825)
const ControlsPlate := preload("res://src/ui/control_plate.gd")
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
const CASE_FILE := Rect2(31, 113, 214, 65)
const DIRECTORY := Rect2(1157, 165, 408, 177)
const SKIP := Rect2(30, 127, 260, 82)
const FLASHES := Rect2(395, 19, 366, 101)
const HAPTICS := Rect2(305, 616, 261, 105)
const PHOTO := Rect2(1034, 616, 261, 105)
const PAUSE_FLASHES := Rect2(607, 616, 386, 105)
const SOUND := Rect2(788, 19, 106, 101)
const RETURN := Rect2(45, 23, 322, 100)
var game

# Controls keep their original hit shapes. At wider aspects each cluster
# moves rigidly towards its safe edge while the aim stays in canvas space.
var top_right := Vector2.ZERO
var bottom_left := Vector2.ZERO
var bottom_right := Vector2.ZERO
var bottom_center := Vector2.ZERO
var top_center := Vector2.ZERO
var middle := Vector2.ZERO
var _screen := Rect2()


func layout(canvas: Vector2, safe: Rect2) -> void:
	var fit := minf(1., minf(safe.size.x / game.SIZE.x, safe.size.y / game.SIZE.y))
	position = safe.position
	scale = Vector2.ONE * fit
	var extra: Vector2 = safe.size / fit - game.SIZE
	top_right = V(extra.x, 0.)
	bottom_left = V(0., extra.y)
	bottom_right = extra
	bottom_center = V(extra.x * .5, extra.y)
	top_center = top_right * .5
	middle = extra * .5
	_screen = transform.affine_inverse() * Rect2(Vector2.ZERO, canvas)
	queue_redraw()


func tile_rect(i: int) -> Rect2:
	return Rect2(middle + V(42 + 388 * i, 191), CARD)


func _brief_action(at: Vector2) -> String:
	if game.ledger_open:
		if game.exhibit.x >= 0:
			return "close_print"
		if _has_daily() and DAILY.has_point(at - top_right):
			return "daily"
		if RETURN.has_point(at):
			return "book"
		for i in BOOK_SIZE:
			var index: int = game.page * BOOK_SIZE + i
			var tile := _moving_tile(index)
			if index >= game.catalog.size() or not tile.has_point(at):
				continue
			return _tile_action(index, at - tile.position)
		if game.catalog.size() <= BOOK_SIZE:
			return ""
	else:
		if RESUME.has_point(at - bottom_right):
			return "start"
		if FLASHES.has_point(at):
			return "flashes"
		if SOUND.has_point(at - top_right):
			return "mute"
		if OPEN_BOOK.has_point(at - top_right) and not game.preview:
			return "book"
	if not game.preview and game.catalog.size() > 1:
		if NEXT.has_point(at - top_right):
			return "next"
		if PREV.has_point(at - top_right):
			return "prev"
	return ""


func button_at(pixel: Vector2) -> String:
	var at := transform.affine_inverse() * pixel
	var opening_action: String = game.opening.button(self, at)
	if opening_action != "":
		return opening_action
	if game.readying:
		return _brief_action(at)
	if game.paused:
		return _pause_action(at)
	if game.impact.active:
		return "pause" if at.distance_to(top_right + PAUSE) < 59. else "skip_impact"
	if game.result != "":
		return _menu_action(at)
	return _play_action(at)


func _pause_action(at: Vector2) -> String:
	if game.options.opened:
		return ControlsPlate.action(at - middle, game.options)
	if at.distance_to(top_right + PAUSE) < 59. or CONTINUE.has_point(at - bottom_center):
		return "pause" if game.pending_action == "" else "cancel"
	if game.pending_action != "":
		return "confirm" if ACCEPT.has_point(at - bottom_left) else ""
	if game.haptics.available and HAPTICS.has_point(at - bottom_center):
		return "haptics"
	if PHOTO.has_point(at - bottom_center):
		return "photo"
	if ControlsPlate.OPEN.has_point(at - bottom_center):
		return "controls"
	if PAUSE_FLASHES.has_point(at - bottom_center):
		return "flashes"
	if RESTART.has_point(at - bottom_center):
		return "replay"
	if LEAVE.has_point(at - bottom_center) and not game.preview:
		return "brief"
	if MUTE.has_point(at - top_right):
		return "mute"
	return ""


func primary_action() -> String:
	if game.contract == game.opening.PRACTICE:
		return "skip_training" if game.won() else "replay"
	if not game.won() or game.preview:
		return "replay"
	if game.daily.active:
		return "book"
	return "next" if game.selection + 1 < game.catalog.size() else "book"


func _menu_action(at: Vector2) -> String:
	if game.finish < game.RESULTS_AT:
		return ""
	if game.can_print() and game.SharePrint.BUTTON.has_point(at - top_right):
		return "share"
	if RESUME.has_point(at - bottom_right):
		return primary_action()
	if game.preview:
		return ""
	if AGAIN.has_point(at - bottom_right):
		return "replay" if game.won() else "briefing"
	return "book" if LIBRARY.has_point(at) else ""


func _play_action(at: Vector2) -> String:
	if game.contract == game.opening.PRACTICE:
		return "pause" if at.distance_to(top_right + PAUSE) < 59. else play_button(at)
	if game.contract.motif in ["city", "tokyo"]:
		if CASE_FILE.grow(6.).has_point(at):
			return "pause"
		if (
			game.contract.motif == "city"
			and game.zoom > 1.8
			and DIRECTORY.has_point(at - top_right)
		):
			var grid: Vector2 = (at - top_right - DIRECTORY.position) / DIRECTORY.size
			var cols: int = game.stage.COLUMNS
			return "suite_%d" % (floori(grid.y * 3) * cols + floori(grid.x * cols))
	if game.can_skip() and SKIP.has_point(at):
		return "skip"
	var objective := _objective()
	if at.distance_to(top_right + PAUSE) < 59. or objective.grow(8.).has_point(at):
		return "pause"
	if _timer_visible() and at.distance_to(_timer_position(objective)) < 40.:
		return "pause"
	return play_button(at)


func _trigger_side(at: Vector2) -> Vector2:
	if game.options.left:
		return bottom_left + V(1600. - at.x, at.y)
	return bottom_right + at


func fire_at() -> Vector2:
	return _trigger_side(V(1486, 790) if game.options.large else FIRE)


func fire_radius() -> float:
	return 89. if game.options.large else 66.


func lens_at() -> Vector2:
	return _trigger_side(V(1314, 821) if game.options.large else SCOPE)


func steady_at() -> Vector2:
	return bottom_right + V(1500, 676) if game.options.left else bottom_left + V(100, 676)


func can_steady() -> bool:
	return (
		game.options.sway and not game.benchmark and game.zoom > 1.35 and game.power > 1 and game.result == ""
		and not game.paused and not game.readying and not game.impact.active
	)


func play_button(at: Vector2) -> String:
	# A tap in the narrow overlap between touch margins must never fire.
	if at.distance_to(lens_at()) < 70.:
		return "zoom"
	if at.distance_to(fire_at()) < fire_radius() + 14.:
		return "fire"
	if can_steady() and at.distance_to(steady_at()) < 74.:
		return "steady"
	return "aim"


func reticle() -> void:
	# Do not let display insets shift or scale the reticle off the optical axis.
	draw_set_transform_matrix(transform.affine_inverse())
	var at: Vector2 = game.screen(game.sight_point())
	var z: float = smoothstep(1.05, 1.58, game.zoom)
	# A short kick opens the sight. The marks ease home on the same
	# clock as the physical bolt, leaving the true aim point stationary.
	var cycle := minf(1., game.cycle_age / maxf(.001, game.contract.recovery))
	var spread := smoothstep(0., .09, cycle) * (1. - smoothstep(.12, 1., cycle))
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
			var spot: Vector2 = (at + V(0., -99.)).clamp(
				transform * V(115., 134.), transform * (bottom_right + V(1485., 774.))
			)
			panel(Rect2(spot - V(99, 22), V(198, 44)), 10., Color("210b1ae6"), RED, 1.6)
			label("HOLD FIRE", spot + V(0, 9), 24, CREAM, FONT)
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
		var ink := Color(.018, .018, .061, .94 * z)
		var hint := Color(.91, .82, .61, .53 * z)
		var radius := 1.20 if game.contract.motif in ["city", "tokyo"] else 1.
		var inner: float = 15. + spread * 22.
		for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var n: Vector2 = dir.orthogonal()
			var tip: Vector2 = at + dir * inner
			draw_line(tip + n * 1.22, at + dir * radius * 516. + n * 1.2, hint, 1., true)
			draw_line(tip, at + dir * radius * 530., ink, 2., true)
			for i in range(1, 10):
				var shift := 16. * spread * (1. - smoothstep(0., 5., i))
				var mark: Vector2 = at + dir * (radius * 52. * i + shift)
				var span := 9. if i % 2 == 0 else 5.
				draw_line(mark + n * span, mark - n * span, ink, 2., true)
			var bar: Vector2 = at + dir * radius * 508.
			draw_colored_polygon(
				PackedVector2Array([bar - dir * 123., bar + n * 4., bar - n * 4.]), ink
			)
			for k in [-1., 1.]:
				draw_line(bar + dir * 18. + n * k * 7., bar + n * k * 7., hint, 1.5, true)
		draw_circle(at, 6.3, ink, true, -1, true)
		draw_circle(at, 4.6, Color(1., .10, .06, z), true, -1, true)
		draw_circle(at - V(.8, 1.), 1.55, Color(1., .87, .48, z), true, -1, true)
	if z < 1.:
		for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var a: Vector2 = at + dir * (9. + spread * 15.)
			var b: Vector2 = a + dir * 14.
			draw_line(a, b, Color(.12, .033, .091, .53 * (1 - z)), 5.1, true)
			draw_line(a, b, Color(line_color, 1. - z), 2.6, true)
		draw_circle(at, 1.75, Color(1., .91, .71, 1. - z), true, -1, true)
	if game.contract.motif == "tokyo" and game.stage.case.evidence > 0.:
		var end := TAU * float(game.stage.case.evidence) - PI * .5
		draw_arc(at, 33., -PI * .5, end, 45, INK, 7., true)
		draw_arc(at, 33., -PI * .5, end, 45, GOLD, 3.5, true)
	_anchor(Vector2.ZERO)


func primary(text: String, action: String) -> void:
	var r := CONTINUE if game.paused else RESUME
	var held: bool = game.held == action
	var t: float = game.brief_time if game.readying else game.finish
	var center := r.get_center()
	glow(center, r.size.x * .95, "ffb22f25", .37)
	panel(Rect2(r.position + V(0, 5), r.size), 19., Color("6f331d"), Color("070819ef"), 4.)
	if held:
		r.position.y += 4.
	var x := r.position.x
	var y := r.position.y
	var b := r.end
	plate(r, 19., CREAM, Color("eba353") if held else Color("ffc367"), false)
	g(
		"fff4c6",
		"ffd98d12",
		[
			x + 1,
			y + 19,
			x + 19,
			y + 1,
			b.x - 19,
			y + 1,
			b.x - 1,
			y + 19,
			b.x - 1,
			b.y - 19,
			b.x - 19,
			b.y - 1,
			x + 19,
			b.y - 1,
			x + 1,
			b.y - 19
		]
	)
	panel(r.grow(-7.), 15., Color.TRANSPARENT, Color("98532db0"), 1.7)
	if not held:
		var q := V(x + 22. + (r.size.x - 44.) * (.5 + .5 * sin(t * 1.15 - 1.1)), y + 1.)
		glow(q, 43., "fff7c592", .44)
		star(Color("fffade"), q.x, q.y, 7.)
	label(text, r.get_center() + V(-11., 12.), 36, DARK)
	chevron(V(b.x - 37, r.get_center().y), 1., BLUE)


func _secondary(rect: Rect2, title: String, action: String, tint := GOLD, back := false) -> void:
	var focus: bool = game.held == action
	plate(rect, 15., tint if focus else Color(tint, .68), Color("353051") if focus else BLUE)
	var c := rect.get_center()
	if back:
		chevron(V(rect.position.x + 29., c.y), -1., tint)
	label(title, c + V(14. if back else 0., 10.), 28, tint, FONT)


func _band(slide := Vector2.ZERO) -> void:
	_anchor(bottom_left + slide)
	var full := Rect2(_screen.position - bottom_left, _screen.size)
	var x := full.position.x
	var end := full.end.x
	var y := full.end.y
	shade(false, .89, full)
	g("0e14386b", "060821fc", [x, 718, 147, 718, 169, 702, end, 702, end, y, x, y])
	l("e5b76d88", [x, 718, 147, 718, 169, 702, end, 702], 1.7)
	filigree(184., 702., 470.)
	filigree(1530. + top_right.x, 702., -271.)
	glow(V(110, 805), 195., "3453bd40", .56)


func _arrows(n: int, total: int) -> void:
	_anchor(top_right)
	socket(PREV.get_center(), 35., GOLD, game.held == "prev")
	socket(NEXT.get_center(), 35., GOLD, game.held == "next")
	chevron(PREV.get_center(), -1., GOLD)
	chevron(NEXT.get_center(), 1., GOLD)
	label("%02d  /  %02d" % [n, total], V(1376, 80), 28, PALE, FONT)


func _sound_icon(c: Vector2) -> void:
	_pose(c)
	p(GOLD, [-22, -6, -13, -6, -2, -16, -2, 16, -13, 6, -22, 6])
	if game.muted:
		l(GOLD, [6, -7, 20, 7], 3.)
		l(GOLD, [6, 7, 20, -7], 3.)
	else:
		for r in [12., 21.]:
			draw_arc(V(-1, 0), r, -.82, .82, 17, GOLD, 2.8, true)
	_pose(Vector2.ZERO)


func _book_icon() -> void:
	var c := OPEN_BOOK.get_center()
	plate(
		Rect2(c - V(128, 35), V(256, 70)),
		14.,
		GOLD,
		Color("373558") if game.held == "book" else BLUE
	)
	for i in [-1., 1.]:
		_pose(c + V(-83., 0.), 0., V(i, 1))
		l(GOLD, [0, 16, 0, -12, 7, -15, 20, -15, 20, 12, 8, 12, 0, 16], 2.4)
	_pose(Vector2.ZERO)
	label("Contracts", c + V(28, 10), 29, GOLD, FONT)


func _toggle(at: Vector2, width: float, action: String, title: String, enabled: bool) -> void:
	var color := GOLD if enabled else SKY
	var fill := Color("383354") if game.held == action else BLUE
	plate(Rect2(at - V(width * .5, 35), V(width, 70)), 14., color, fill)
	var mark := at - V(width * .5 - 44., 0)
	panel(Rect2(mark - V(16, 16), V(32, 32)), 4., ACCENT if enabled else INK, color, 2.)
	if enabled:
		draw_polyline(
			PackedVector2Array([mark + V(-9, 0), mark + V(-2, 7), mark + V(10, -8)]),
			DARK,
			3.8,
			true
		)
	label(title, at + V(24, 10), 27, PALE, FONT)


func _flash_setting(at: Vector2) -> void:
	_toggle(at, 358., "flashes", "Reduce flashes", game.impact.reduced)


func intro() -> void:
	shade(true, .74, _screen)
	crest(V(82, 74), 1.1)
	left("Al Layl", 146, 94, 58)
	_flash_setting(FLASHES.get_center())
	_anchor(top_right)
	socket(SOUND.get_center(), 35., GOLD, game.held == "mute")
	_sound_icon(SOUND.get_center())
	if not game.preview:
		_book_icon()
		if game.catalog.size() > 1:
			_arrows(game.selection + 1, game.catalog.size())
	_band()
	if game.daily.active:
		plate(Rect2(45, 571, 486, 112), 16., GOLD, Color("080e28ed"))
		star(ACCENT, 84, 607, 13.)
		label("DAILY    ·    " + game.daily.stamp + " UTC", V(297, 616), 25, GOLD, FONT)
		_fitted(game.daily.description(), 72, 661, 34, PALE, HEAD, 431.)
	var slide := 1. - smoothstep(0., .39, game.brief_time)
	insignia(V(110, 801), .98 - .19 * slide, game.contract.motif, game.brief_time)
	_fitted(game.contract.title, 216 + 48. * slide, 793, 64, PALE, HEAD, 737.)
	_fitted(game.contract.brief, 218, 849 + 19. * slide, 30, Color("fcf1de"), FONT, 997.)
	_anchor(bottom_right)
	var n: int = mini(game.contract.solution_count(), 6)
	for i in n:
		tick_mark(V(1181. - (n - 1 - i) * 44., 772), i < game.solutions.size(), 1.14)
	primary("Begin", "start")


func _tile_action(index: int, local: Vector2) -> String:
	var mission = game.catalog[index]
	var found: Dictionary = game.record.get(mission.id, {})
	var slot := Plates.slot_at(local, mission.solution_count())
	if slot < 0 or found.is_empty():
		return "pick_%d" % index
	# As soon as a print is earned the mounts form their own row. A
	# neighbouring blank should never dump the player into the briefing.
	for n in mission.endings.size():
		var rule = mission.endings[n]
		if not rule.success:
			continue
		if slot == 0:
			return "print_%d_%d" % [index, n] if found.has(rule.id) else ""
		slot -= 1
	return ""


func _prints(index: int, top: Vector2, found: Dictionary) -> void:
	var mission = game.catalog[index]
	var count: int = mission.solution_count()
	if not found.is_empty():
		var y := top.y + Plates.PRINT_ROW
		box("826b51", top.x + 12., y, CARD.x - 24., 1.6)
	var slot := 0
	for n in mission.endings.size():
		var rule = mission.endings[n]
		if not rule.success:
			continue
		var bounds := Plates.place(top, count, slot)
		slot += 1
		var unlocked := found.has(rule.id)
		if unlocked and game.held == "print_%d_%d" % [index, n]:
			glow(bounds.get_center(), 109., "ffa83f88")
			draw_rect(bounds.grow(5.), PALE, false, 3.)
		Plates.draw(self, bounds, mission.id, rule.id if unlocked else "")


# Tiny weather loops over each print are tied to book time only.
func _print_weather(top: Vector2, motif: String) -> void:
	var t: float = game.book_age
	_pose(top, 0., PRINT / V(448, 235))
	if motif in ["watch", "city"]:
		for i in 11:
			var at := V(73 + posmod(i * 131, 315), 18 + posmod(i * 97, 67))
			var value := .5 + .5 * sin(2.6 * t + i * 1.7)
			star(Color(CREAM, .25 + value * .62), at.x, at.y, 1.3 + value * 4.2)
	else:
		for i in 26:
			var f := fposmod(t * 1.17 * (1. + i % 4 * .19) + i * .756, 1.)
			var start := V(14. + fposmod(415. * i * .618 - 212. * f * .26, 415.), 4. + f * 205.)
			var a := (.21 + .28 * (i % 3) * .5) * sin(PI * f)
			draw_line(start, start + V(-4., 16.), Color(.76, .9, 1., a), 1.55, true)
	if motif == "tokyo":
		var glow_t := .5 + .5 * sin(2.8 * t)
		glow(V(212, 71), 98., Color(1., .32, .49, .18 * glow_t), .61)
		star(Color(1., .95, .76, .68), 287., 33., 4. + 5. * glow_t)
		glow(V(354, 209), 69., Color(.45, .98, 1., .3 - .18 * glow_t), .19)
	_pose()


func _moving_tile(index: int) -> Rect2:
	var bounds := tile_rect(index % BOOK_SIZE)
	var delay: float = (index % BOOK_SIZE) * .04
	# The first card must clear Training, even on the first frame. Keep
	# room for the six-unit brass border and a visible gap below it.
	# Even on a tall tablet the bottom of a print stays inside its cell
	# through a full press and release while the cards are rising.
	var travel := minf(19., game.opening.TRAIN.position.y + bottom_left.y - bounds.end.y - 14.)
	bounds.position.y += travel * (1. - smoothstep(delay, delay + .29, game.book_age))
	return bounds


func _book_entry(index: int, found: Dictionary) -> void:
	var bounds := _moving_tile(index)
	var top := bounds.position
	var mission = game.catalog[index]
	var chosen: bool = game.held == "pick_%d" % index
	var border := GOLD if chosen or index == game.selection else Color("9c896b")
	var center := top + V(CARD.x * .5, 0.)
	if index == game.selection:
		glow(center + V(0, 200), 359., "5573ea5a")
	plate(bounds.grow(6.), 14., border, Color("24204b") if chosen else Color("090c26"), false)
	g(
		"232851",
		"14103200",
		[
			top.x,
			top.y + PRINT.y,
			bounds.end.x,
			top.y + PRINT.y,
			bounds.end.x,
			top.y + 570,
			top.x,
			top.y + 570
		]
	)
	filigree(center.x - 30., top.y + 565, -102., Color(border, .7))
	filigree(center.x + 30., top.y + 565, 102., Color(border, .7))
	star(border, center.x, top.y + 565, 9.)
	panorama(Rect2(top, PRINT), mission.motif)
	_print_weather(top, mission.motif)
	glow(center + V(0, PRINT.y), 144., "ff872830")
	box(border, top.x, top.y + PRINT.y - 2., CARD.x, 2)
	insignia(center + V(0, PRINT.y), .71, mission.motif, game.book_age)

	var state := (
		"MASTERED"
		if found.size() == mission.solution_count()
		else "CLEARED" if not found.is_empty() else "CONTRACT"
	)
	label("%s   %02d" % [state, index + 1], center + V(0, 280), 25, ACCENT, FONT)
	var width := CARD.x - 26.
	var w := HEAD.get_string_size(mission.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 43).x
	if w <= width:
		label(mission.title, center + V(0, 342), 43)
	else:
		draw_multiline_string(
			HEAD, top + V(13., 316), mission.title, HORIZONTAL_ALIGNMENT_CENTER, width, 37, 2, PALE
		)
	label(mission.objective, center + V(0, 404), 25, SKY, FONT)
	_prints(index, top, found)


func _has_daily() -> bool:
	return game.catalog.size() == BOOK_SIZE and game.Daily.index_for(
		game.catalog, Time.get_date_string_from_system(true)
	) >= 0


func ledger() -> void:
	draw_rect(_screen, Color("060720f0"))
	glow(top_center + V(800, 30), 735., "524bb644", .47)
	_secondary(Rect2(46, 39, 176, 68), "Back", "book", GOLD, true)
	_anchor(top_center)
	filigree(563, 94, -276.)
	filigree(1037, 94, 276.)
	label("Contracts", V(800, 116), 64)
	diamond(V(592, 94), 15., GOLD)
	diamond(V(1008, 94), 15., GOLD)
	if _has_daily():
		_anchor(top_right)
		_secondary(DAILY, "Daily", "daily")
		if game.daily.cleared_today():
			tick_mark(DAILY.get_center() - V(75., 0.), true, 1.31)
		else:
			star(ACCENT, DAILY.position.x + 39., DAILY.get_center().y, 13.)
	_anchor(Vector2.ZERO)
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
		if i >= BOOK_SIZE * game.page and i < BOOK_SIZE * (game.page + 1):
			_book_entry(i, found)
	if game.catalog.size() > BOOK_SIZE:
		_arrows(game.page + 1, ceili(game.catalog.size() / float(BOOK_SIZE)))
	_anchor(bottom_center)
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
	_anchor(bottom_right)
	label("Tap an earned print" if discoveries else "Tap a contract", V(1411, 859), 25, SKY, FONT)
	_anchor(bottom_left)
	_secondary(game.opening.TRAIN, "Training", "train")
	if game.exhibit.x >= 0:
		_anchor(Vector2.ZERO)
		var mission = game.catalog[game.exhibit.x]
		var rule = mission.endings[game.exhibit.y]
		draw_rect(_screen, Color("05071adf"))
		Plates.sheet(self, mission, rule, game.profile.dossier(mission.id, rule.id), true)
		_secondary(Rect2(46, 39, 176, 68), "Back", "close_print", GOLD, true)
		# Keep the next lead separate from the undiscovered prints.
		for other in mission.endings:
			if other.success and other.clue != "" and not game.record[mission.id].has(other.id):
				_anchor(middle)
				label("ANOTHER LEAD", V(800, 707), 25, ACCENT, FONT)
				label(other.clue, V(800, 753), 34, PALE)
				break


func aim_buttons() -> void:
	_anchor(Vector2.ZERO)
	var trigger := fire_at()
	var lens := lens_at()
	var hold: bool = game.held == "fire"
	var cycling: bool = game.cooldown > 0.
	var empty: bool = game.rounds == 0
	var tint := Color("a59183") if empty else Color("fff3ca")
	if game.resisted > 0. or game.sight == "body":
		tint = Color("ff8364")
	var radius := fire_radius() - (5. if hold else 0.)
	var charge := clampf(1. - game.cooldown / maxf(.001, game.contract.recovery), 0., 1.)
	socket(trigger, radius, COPPER if cycling else tint, hold)
	_pose(trigger)
	_ring(radius - 10., Color("ab7b4b"), 1.5)
	if cycling:
		draw_arc(Vector2.ZERO, radius - 4., -PI * .5, TAU * charge - PI * .5, 66, ACCENT, 5.4, true)
	for i in 4:
		var angle := float(i) * PI * .5
		draw_arc(Vector2.ZERO, 25., angle + .24, angle + 1.33, 18, tint, 2., true)
		draw_arc(
			Vector2.ZERO, radius - 5., angle - .16, angle + .16, 12, Color(tint, .71), 2.1, true
		)
		var axis := Vector2.from_angle(angle)
		var n := axis.orthogonal()
		draw_colored_polygon(
			PackedVector2Array([axis * 11., axis * 39. - n * 2.6, axis * 39. + n * 2.6]), tint
		)
	if not empty:
		glow(Vector2.ZERO, 30., Color(1., .21, .08, .85 * charge))
		dot("ff7753", 0, 0, 4.5)
		dot(CREAM, -.7, -.8, 1.7)
	if game.sight == "body":
		for sign_x in [-1., 1.]:
			var axis := V(sign_x * 18, 18)
			draw_line(-axis, axis, INK, 9., true)
			draw_line(-axis, axis, CREAM, 4., true)
	_pose(Vector2.ZERO)
	socket(lens, 47., GOLD, game.held == "zoom")
	label("%d×" % game.power, lens + V(1., 9.), 32, CREAM)
	var powers = game.lens_stops()
	var stops: int = powers.size()
	for i in stops:
		var pos := lens + Vector2.DOWN.rotated(((stops - 1) * .5 - i) * .38) * 34.
		var active: bool = game.power == powers[i]
		if active:
			star(ACCENT, pos.x, pos.y, 6.)
		else:
			dot("958675", pos.x, pos.y, 2.25)
	if can_steady():
		ControlsPlate.steady(self, steady_at())
	_anchor(top_right)
	socket(PAUSE, 32., GOLD, game.held == "pause")
	for x in [-7, 7]:
		box(CREAM, PAUSE.x + x - 3., PAUSE.y - 11, 6, 22)


func _headline() -> String:
	if game.contract.motif == "tokyo":
		var trail = game.stage.case
		if trail.rush < INF:
			return "Targets   %d / 3" % trail.kills.size()
		if trail.trip.gesture > .12 and not trail.known.has(trail.trip.contact):
			return "Aim at the greeting"
	return game.session.hint.title if game.session.hint else game.contract.objective


func _objective() -> Rect2:
	var width := HEAD.get_string_size(_headline(), HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	return Rect2(27, 26, minf(557., width + 121.), 72)


func _limit() -> float:
	return game.contract.deadline if game.session.facts.get("alarm", false) else game.limit


func _timer_visible() -> bool:
	if game.contract.motif in ["city", "tokyo"]:
		return true
	if game.exposure() > .001:
		return false
	return not game.session.facts.get("alarm", false) or _limit() - game.session.elapsed < 5.


func _timer_position(objective: Rect2) -> Vector2:
	return V(objective.end.x + 51., 62.)


func _mission_plate() -> void:
	var r := _objective()
	var c := GOLD.lerp(
		ACCENT, (.5 - .5 * cos(game.highlight * 11.)) * smoothstep(0., .35, game.highlight)
	)
	plate(r, 16., c)
	var center := V(71, 62)
	_pose(center, 0., V(.52, .52))
	_emblem(game.contract.motif)
	_pose(Vector2.ZERO)
	l(Color(c, .58), [111, 40, 111, 84], 1.4)
	_fitted(_headline(), 129, 74, 34, PALE, HEAD, r.size.x - 117.)
	if _timer_visible():
		var deadline := _limit()
		var remain := maxf(0., deadline - game.session.elapsed)
		if game.contract.motif == "tokyo" and game.stage.case.rush < INF:
			deadline = game.stage.case.WINDOW
			remain = minf(remain, game.stage.case.seconds_left())
		var tint := Color("ff956a") if remain <= 5. else PALE
		var at := _timer_position(r)
		dot("090d29f5", at.x, at.y, 37.)
		circle(at, 35., Color("70627b"), 2.)
		if remain <= 5.:
			# Double rim when the countdown changes colour.
			circle(at, 30., CREAM, 2.)
		var ratio := clampf(remain / maxf(.01, deadline), 0., 1.)
		draw_arc(at, 35., -PI * .5, TAU * ratio - PI * .5, 78, tint, 3., true)
		label("%ds" % ceili(remain), at + V(0, 9.), 29 if remain <= 5. else 26, PALE, FONT)
	if game.can_skip():
		var fill := Color("443054") if game.held == "skip" else Color("090d29d9")
		plate(SKIP, 17., Color("e3c786bb"), fill)
		chevron(V(60, 168), 1., GOLD)
		chevron(V(74, 168), 1., GOLD)
		_fitted(game.contract.skip_label, 99, 179, 30, PALE, FONT, 178.)


func _warning(danger: float) -> void:
	var warn := Color("ffca6d").lerp(RED, danger)
	plate(Rect2(607, 27, 386, 74), 15., warn, Color("170c26ed"))
	label("IN THE LIGHT", V(800, 66), 26, CREAM, FONT)
	box("563545", 631, 80, 338, 7)
	box(warn, 631, 80, 338. * danger, 7)
	var head := V(631. + 338. * danger, 83.)
	glow(head, 38., Color(warn, .88), .51)
	star(PALE, head.x, head.y, 9.)


func status() -> void:
	_mission_plate()
	if game.contract.motif in ["city", "tokyo"]:
		_surveillance()
	var danger: float = game.exposure()
	if danger > .001:
		_anchor(top_center)
		_warning(danger)
	var end: float = 51. + 30. * game.contract.rounds
	_anchor(bottom_left)
	var x := _screen.position.x
	if game.options.left:
		_anchor(bottom_right)
		_pose(V(1600., 0.), 0., V(-1., 1.))
		x = 1600. + bottom_right.x - _screen.end.x
	var y := _screen.end.y - bottom_left.y
	g("08091b00", "070918ee", [x, 738, end + 12, 773, end + 76, y, x, y])
	l(Color(GOLD, .54), [40, 870, end - 16, 870], 1.4)
	for i in game.contract.rounds:
		var cartridge_x: float = 55. + i * 30.
		cartridge(1600. - cartridge_x if game.options.left else cartridge_x, 828., i < game.rounds)
	if game.resisted > 0.:
		_anchor(Vector2.ZERO)
		label("Cycling", fire_at() - V(0., fire_radius() + 32.), 26, GOLD, FONT, true)
	_anchor(bottom_center)
	if game.message_time > .0 and not game.message.is_empty():
		var alpha := minf(game.message_time * 4., 1.)
		var rise := 11. * smoothstep(.91, 1.15, game.message_time)
		glow(V(800, 831 + rise), 280., Color(INK, .91 * alpha), .22)
		label(game.message, V(800, 841 + rise), 29, Color(PALE, alpha), FONT, true)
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
			"Tap to aim    ·    Pinch to zoom    ·    Tap the trigger"
			if mobile
			else "Click to aim    ·    Z to zoom    ·    Space to fire"
		)
		if game.contract.motif == "city":
			guide = "Green lamp    ·    Brass cage    ·    Look for smoke"
		elif game.contract.motif == "tokyo":
			guide = "Hold aim on each greeting   ·   Wait for both gold seals"
		var alpha := (
			smoothstep(.55, .92, game.session.elapsed)
			* (1. - smoothstep(4., 4.6, game.session.elapsed))
		)
		glow(V(812, 831), 490., Color(INK, .79 * alpha), .14)
		label(guide, V(812, 844), 26, Color(PALE, alpha), FONT, true)


func pause_panel() -> void:
	if game.options.opened:
		ControlsPlate.sheet(self)
		return
	if game.zoom > 1.01:
		reticle()
	draw_rect(_screen, Color("05082252"))
	shade(true, .96, _screen)
	_anchor(bottom_left)
	shade(false, .99, Rect2(_screen.position - bottom_left, _screen.size))
	_anchor(Vector2.ZERO)
	var confirm: bool = game.pending_action != ""
	if confirm:
		var replay: bool = game.pending_action == "replay"
		left("Restart this attempt?" if replay else "Leave this attempt?", 60, 84, 47)
		_anchor(bottom_left)
		_secondary(ACCEPT, "Restart" if replay else "Leave", "confirm", Color("ffb692"))
		_anchor(bottom_center)
		label("This discards the current round.", V(800, 713), 29, PALE, FONT, true)
		primary("Cancel", "cancel")
		_anchor(top_right)
		socket(PAUSE, 32., GOLD)
		for s in [-1., 1.]:
			draw_line(PAUSE + V(-11, 11 * s), PAUSE + V(11, -11 * s), GOLD, 3., true)
		return
	_anchor(top_right)
	socket(PAUSE, 32., GOLD, game.held == "pause")
	p(GOLD, [1533, 40, 1555, 54, 1533, 68])
	plate(Rect2(1183, 22, 241, 70), 14., GOLD, Color("31345c") if game.held == "mute" else BLUE)
	_sound_icon(V(1226, 57))
	label("Unmute" if game.muted else "Mute", V(1328, 67), 27, PALE, FONT)
	_anchor(Vector2.ZERO)
	crest(V(77, 72), .98)
	left("Paused", 143, 92, 53)
	l("a28869", [355, 39, 355, 97], 1.7)
	_fitted(game.contract.title, 392, 62 if game.daily.active else 83, 33, PALE, FONT, 410.)
	if game.daily.active:
		_fitted("Daily   ·   " + game.daily.description(), 392, 101, 27, GOLD, FONT, 440.)
	var n: int = game.rounds
	var ammo := "1 round left" if n == 1 else "%d rounds left" % n
	label(ammo + "    ·    %d×" % game.power, V(969, 81), 26, SKY, FONT)
	_anchor(bottom_center)
	_secondary(Rect2(1028, 764, 218, 77), "Restart", "replay", PALE)
	if not game.preview:
		_secondary(Rect2(353, 764, 218, 77), "Contracts", "brief", PALE)
	if game.contract.motif == "city":
		_anchor(middle)
		case_notes(game.stage)
		_anchor(bottom_center)
	elif game.contract.motif == "tokyo":
		_anchor(middle)
		tokyo_notes(game.stage)
		_anchor(bottom_center)
	var c := PHOTO.get_center()
	plate(
		Rect2(c - V(125, 35), V(250, 70)),
		14.,
		GOLD,
		Color("383354") if game.held == "photo" else BLUE
	)
	var lens := c - V(86, 0)
	panel(Rect2(lens - V(20, 13), V(40, 27)), 4., BLUE, GOLD, 2.)
	box(GOLD, lens.x - 10, lens.y - 17, 20, 4)
	draw_arc(lens, 8., 0., TAU, 24, GOLD, 2., true)
	label("Photo mode", c + V(23, 10), 26, PALE, FONT)
	if game.haptics.available:
		_toggle(HAPTICS.get_center(), 250., "haptics", "Haptics", game.haptics.enabled)
	_flash_setting(PAUSE_FLASHES.get_center())
	ControlsPlate.button(self)
	primary("Resume", "pause")


func summary_panel(slide: Vector2) -> void:
	shade(true, .84, _screen)
	if not game.session.award.is_empty():
		Plates.sheet(self, game.contract, game.session.outcome, game.session.award, false)
	if not game.preview:
		_secondary(Rect2(40, 35, 252, 73), "Contracts", "book", GOLD, true)
	_band(slide)
	var outcome = game.session.outcome
	var tone := GOLD if outcome.success else Color("ff9c75")
	var u := smoothstep(.93, 1.30, game.finish)
	var scale_in := 1.27 - .31 * u + .05 * sin(PI * u)
	var seal := V(108, 801)
	if game.discovered and game.finish < 1.84:
		var t := smoothstep(.94, 1.84, game.finish)
		for i in 18:
			var dir := Vector2.from_angle(i * TAU / 18.)
			var at := seal + dir * (45. + t * (73. + i % 3 * 26.)) + V(0, 36. * t * t)
			star(Color(GOLD, 1. - t), at.x, at.y, lerpf(8., 1.7, t))
	insignia(seal, scale_in, "won" if outcome.success else "miss", game.time)
	_fitted(outcome.title, 214, 790, 56, tone, HEAD, 747.)
	_fitted(outcome.description, 217, 849, 28, PALE, FONT, 775.)
	var top_line := (
		"NEW SOLUTION" if game.discovered else "CLEARED" if outcome.success else "ATTEMPT FAILED"
	)
	_anchor(top_right)
	if game.can_print():
		var action := "Share" if OS.get_name() == "Android" else "Save card"
		_secondary(game.SharePrint.BUTTON, action if game.print_state.is_empty() else game.print_state, "share")
	if game.daily.active:
		top_line = "DAILY CLEARED" if outcome.success else "DAILY FAILED"

	plate(Rect2(1186, 25, 373, 108), 19., tone)
	label(top_line, V(1373, 67), 28, tone, FONT)
	var count: int = game.contract.solution_count()
	var stat: String = (
		("%d / %d solutions" % [game.solutions.size(), count])
		if outcome.success
		else game.contract.title
	)
	if game.daily.active and outcome.success:
		stat = "%d / %d   ·   Best %.2f s" % [game.solutions.size(), count, game.daily.best(outcome.id)]
	label(stat, V(1373, 108), 26, PALE, FONT)
	_anchor(bottom_right + slide)
	if not game.preview:
		_secondary(
			Rect2(1030, 764, 196, 80),
			"Replay" if outcome.success else "Briefing",
			"replay" if outcome.success else "briefing"
		)
	var act := primary_action()
	var title := "Next" if act == "next" else "Finish" if act == "book" else "Retry"
	primary(title, act)


func _draw() -> void:
	if not game or not game.session:
		return
	_anchor(Vector2.ZERO)
	if game.photo:
		var fade := smoothstep(0., .48, game.photo.tip)
		if fade > 0.:
			_anchor(bottom_center)
			var mobile := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
			var hint := (
				"Drag to frame   ·   Pinch to zoom   ·   Tap to return"
				if mobile
				else "Drag to frame   ·   Scroll to zoom   ·   Click to return"
			)
			panel(
				Rect2(406, 766, 788, 74), 16., Color(BLUE, .91 * fade), Color(GOLD, .72 * fade), 2.
			)
			label(hint, V(800, 813), 27, Color(PALE, fade), FONT)
		return
	if not game.readying and not game.paused and game.result != "" and not game.impact.active:
		modulate.a = smoothstep(.9, 1.24, game.finish)
	if game.opening.overlay(self):
		return
	if game.ledger_open:
		ledger()
	elif game.readying:
		intro()
	elif game.paused:
		pause_panel()
	elif game.impact.active:
		_anchor(top_right)
		socket(PAUSE, 32., GOLD, game.held == "pause")
		for x in [-7, 7]:
			box(CREAM, PAUSE.x + x - 3., PAUSE.y - 11, 6, 22)
	elif game.finish >= game.RESULTS_AT - .24:
		var appear := smoothstep(game.RESULTS_AT - .24, game.RESULTS_AT, game.finish)
		summary_panel(V(0., 36. * (1. - appear)))
	elif game.result == "":
		reticle()
		status()
		aim_buttons()


func _surveillance() -> void:
	var touch: bool = (
		game.held == "pause"
		and CASE_FILE.grow(6.).has_point(transform.affine_inverse() * game.controls.down)
	)
	plate(CASE_FILE, 12., GOLD if touch else Color("cca977"), Color("31345c") if touch else BLUE)
	_pose(V(70, 146))
	p("a96439", [-21, -15, -7, -15, -3, -11, 17, -11, 17, 12, -21, 12])
	p("fff1c9", [-17, -8, 12, -17, 16, 0, -12, 2])
	g("ffdd85", "ba723b", [-17, -6, 24, -6, 18, 14, -21, 14])
	l(CREAM, [-20, 13, -17, -6, 23, -6], 1.8)
	dot("9b3029", 3, 3, 6.6)
	star(GOLD, 3, 3, 4.)
	_pose()
	label("Case file", V(160, 156), 28, PALE, FONT)
	if game.contract.motif == "tokyo":
		for i in game.stage.case.known.size():
			tick_mark(V(266 + i * 29, 146), true, .72)
		return
	if game.zoom <= 1.8:
		return
	_anchor(top_right)
	room_directory(game.stage, game.sight_point(), DIRECTORY, game.held)
