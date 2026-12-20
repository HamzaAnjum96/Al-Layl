extends RefCounted
## The artwork is laid out by stable keys, never by discovery order.
const PRINT := preload("res://src/ui/plates/solutions.svg")
const ORDER := {
	"last_ferry": ["spill", "paper", "trapped"],
	"crossing": ["watch", "ghost", "safe"],
	"new_york": ["match", "phone", "smoke"],
	"tokyo": ["lead", "middle", "tail"],
}
const SOURCE := Vector2(320., 400.)
const TILE_WIDTH := 352.
const PRINT_ROW := 417.
const NIGHT := Color("090b21")
const BRASS := Color("edba6b")
const CREAM := Color("fff1c7")
const MUTED := Color("b9bdd8")
const SEAL := Color("ff7656")


static func draw(canvas: CanvasItem, bounds: Rect2, contract: String, ending: String) -> void:
	var column := ORDER.keys().find(contract)
	var row: int = ORDER.get(contract, []).find(ending)
	if row < 0 or column < 0:
		# Blank mounts share the same four brass corner tabs. No hidden
		# silhouette, colour or arrangement gives away the illustration.
		canvas.draw_rect(bounds, Color("090b21"))
		canvas.draw_rect(bounds.grow(-3.), Color("161834"))
		canvas.draw_rect(bounds.grow(-2.), Color("544863"), false, 2.)
		for edge in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var corner: Vector2 = bounds.get_center() + edge * bounds.size * .5
			canvas.draw_colored_polygon(PackedVector2Array([
				corner, corner - Vector2(edge.x * 14., 0.), corner - Vector2(0., edge.y * 14.)
			]), Color("b39560"))
		return
	var origin := Vector2(column, row) * SOURCE
	canvas.draw_texture_rect_region(PRINT, bounds, Rect2(origin, SOURCE).grow(-1.))


static func place(top: Vector2, count: int, index: int) -> Rect2:
	var cell := TILE_WIDTH / count
	var width := minf(96., cell - 15.)
	var x := (index + .5) * cell - width * .5
	return Rect2(top + Vector2(x, 490. - width * .625), Vector2(width, width * 1.25))


# The entire lower strip is divided on the midpoints between illustrations.
# Quantise once so rounding cannot leave a one-pixel launch strip between them.
static func slot_at(local: Vector2, count: int) -> int:
	if local.y < PRINT_ROW:
		return -1
	return clampi(floori(local.x * count / TILE_WIDTH), 0, count - 1)


static func clock(ms: int) -> String:
	return "%d.%02d s" % [ms / 1000, ms % 1000 / 10]


static func target(count: int, par: int) -> String:
	if count <= par:
		return "Target met"
	return "S rank in 1 shot" if par == 1 else "S rank in %d shots" % par


static func _stamp(ui, at: Vector2, size: float, grade: String) -> void:
	ui._pose(at, -.16, Vector2.ONE * size)
	ui._ring(66., SEAL, 4.1)
	ui._ring(57., SEAL, 1.6)
	for i in 16:
		var ray := Vector2.from_angle(i * PI / 8.)
		ui.draw_line(ray * 59., ray * 64., SEAL, 1.5, true)
	ui.label(grade, Vector2(0, 31), 90, SEAL)
	for edge in [-1., 1.]:
		ui.star(SEAL, edge * 42., 0., 6.)
	ui._pose()


# Shared by the result and the enlarged record in the contract book.
static func sheet(ui, mission, rule, award: Dictionary, archived: bool) -> void:
	var game = ui.game
	var age: float = 1. if archived else smoothstep(1., 1.28, game.finish)
	ui._anchor(ui.middle + Vector2(0, 25. * (1. - age)))
	ui.glow(Vector2(802, 419), 825., "071030aa", .53)
	const PAPER := Rect2(323, 193, 954, 444)
	ui.plate(PAPER.grow(6.), 23., Color("d9a75d"), NIGHT)
	ui.panel(PAPER, 20., Color("12142e"), Color("705344"), 1.4)
	ui.g("29294a", "12142e", [354,195, 1247,195, 1275,222, 1275,570, 354,570])
	ui.glow(Vector2(523, 393), 325., "cd664938")
	var print_rect := Rect2(358, 220, 312, 390)
	ui._pose(print_rect.get_center(), -.04)
	ui.draw_rect(Rect2(-154, -189, 315, 396), Color("000214ce"))
	draw(ui, Rect2(-156, -195, 312, 390), mission.id, rule.id)
	ui._pose()
	ui._fitted(mission.title.to_upper(), 712, 281, 28, BRASS, ui.FONT, 337.)
	var width := 515. if award.is_empty() else 348.
	ui._fitted(rule.title if archived else "Case closed", 710, 356, 54, CREAM, ui.HEAD, width)
	ui.l(BRASS, [712, 393, 1228, 393], 1.5)
	if not award.is_empty():
		_stamp(ui, Vector2(1151, 307), 1.35 - .30 * age, award.grade)
		if not archived:
			# Always show the actual count beside the target, including
			# runs with feats. The stamp is independent of the stopwatch.
			ui.left("Time", 712, 435, 27, MUTED, ui.FONT)
			ui.left(clock(award.time_ms), 712, 484, 44, CREAM)
			ui.left("Best", 980, 435, 27, MUTED, ui.FONT)
			ui.left(clock(award.best_ms), 980, 484, 44, CREAM)
			var count: int = game.session.shots.size()
			var feats: PackedStringArray = award.feats.duplicate()
			# The archive retains this feat. The live count already conveys it.
			feats.erase("One round")
			var row := 538 if not feats.is_empty() else 563
			ui.left("1 shot fired" if count == 1 else "%d shots fired" % count, 712, row, 29, CREAM, ui.FONT)
			ui.left(target(count, award.par), 980, row, 29, CREAM, ui.FONT)
			if not feats.is_empty():
				ui.l(Color(BRASS, .38), [712, 557, 1228, 557], 1.5)
				ui._fitted("  ·  ".join(feats), 712, 601, 31, BRASS, ui.FONT, 517.)
		else:
			ui.left("Best time", 712, 458, 31, MUTED, ui.FONT)
			ui.left(clock(award.best_ms), 945, 459, 44, CREAM)
			ui.draw_multiline_string(ui.FONT, Vector2(712, 531),
				"   ·   ".join(award.feats), HORIZONTAL_ALIGNMENT_LEFT, 515., 29, 2, BRASS)
	else:
		# The old save only contains discovery flags. Never invent a grade.
		ui.draw_multiline_string(ui.FONT, Vector2(712, 459), rule.description,
			HORIZONTAL_ALIGNMENT_LEFT, 515., 31, 3, CREAM)
	ui._anchor(Vector2.ZERO)
