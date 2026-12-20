extends RefCounted
## Shared HUD-local geometry for the pause sheet and its touch targets.
const OPEN := Rect2(1316, 616, 246, 105)
const BACK := Rect2(659, 732, 282, 102)
const LABEL := ["Trigger side", "Trigger size", "Scope sway", "Frame rate"]
const HELP := [
	"Move the trigger and lens together.",
	"A larger button also gives more room to tap.",
	"Hold Steady for up to three seconds when zoomed.",
	"Choose 30 fps to save battery."
]
const PAIRS := [["Right", "Left"], ["Standard", "Large"], ["Off", "On"], ["60 fps", "30 fps"]]


static func choice(row: int, column: int) -> Rect2:
	return Rect2(923 + column * 217, 220 + row * 123, 208, 104)


static func action(at: Vector2, options) -> String:
	if BACK.has_point(at):
		return "controls"
	for i in LABEL.size():
		for j in 2:
			if choice(i, j).has_point(at):
				return "set_%s_%d" % [options.KEYS[i], j]
	return ""


static func button(ui) -> void:
	var c := OPEN.get_center()
	var fill: Color = Color("383354") if ui.game.held == "controls" else ui.BLUE
	ui.plate(Rect2(c - Vector2(116, 35), Vector2(232, 70)), 14., ui.GOLD, fill)
	ui._pose(c - Vector2(76, 0))
	for i in 3:
		var y := float(i - 1) * 12.
		ui.l(ui.GOLD, [-16, y, 16, y], 2.)
		ui.dot(ui.GOLD, 6 if i == 1 else -6, y, 4.)
	ui._pose()
	ui.label("Controls", c + Vector2(22, 10), 27, ui.PALE, ui.FONT)


static func sheet(ui) -> void:
	var opt = ui.game.options
	ui.draw_rect(ui._screen, Color("03051acf"))
	ui._anchor(ui.middle)
	ui.plate(Rect2(179, 76, 1242, 652), 30, ui.GOLD, Color("070c22f7"))
	ui.crest(Vector2(281, 148), .93)
	ui.left("Controls", 343, 168, 53)
	ui.l("977955", [244, 203, 1356, 203], 2.)
	for i in LABEL.size():
		var y := choice(i, 0).get_center().y
		ui.left(LABEL[i], 256, y - 4, 34)
		ui._fitted(HELP[i], 256, y + 35, 26, ui.SKY, ui.FONT, 635.)
		if i > 0:
			ui.l("414059", [249, y - 62, 1350, y - 62], 1.4)
		for j in 2:
			var c := choice(i, j).get_center()
			var on := int(opt.get(opt.KEYS[i])) == j
			var press: bool = ui.game.held == action(c, opt)
			var fill: Color = ui.GOLD if on else Color("363955") if press else ui.BLUE
			var ink: Color = ui.INK if on else ui.SKY
			ui.plate(Rect2(c - Vector2(98, 38), Vector2(196, 76)), 14., ui.GOLD if on else ui.EDGE, fill)
			if on:
				ui._pose(c - Vector2(67, 0))
				ui.l(ink, [-10, 0, -3, 8, 11, -9], 4.)
				ui._pose()
			ui.label(PAIRS[i][j], c + Vector2(13 if on else 0, 10), 28, ink, ui.FONT)
	ui._secondary(Rect2(665, 747, 270, 77), "Done", "controls")


static func steady(ui, at: Vector2) -> void:
	var opt = ui.game.options
	var held: bool = opt.finger != -1
	var tint: Color = ui.SKY if opt.recovering else ui.GOLD
	ui._pose(at)
	ui.socket(Vector2.ZERO, 54., tint, held)
	# Keep the ring outside the thumb. A clock hand and pulse mark distinguish
	# recovery and active hold even when the player cannot see the colour.
	ui._ring(60., Color(ui.INK, .89), 9.)
	if opt.charge > 0.:
		ui.draw_arc(Vector2.ZERO, 60., -PI * .5, TAU * opt.charge - PI * .5, 64, tint, 4., true)
	if opt.recovering:
		ui._ring(14., tint, 2.)
		ui.l(tint, [0, -10, 0, 0, 7, 6], 3.)
	else:
		ui.l(tint, [-29, 0, -14, 0, -7, -15, 2, 17, 9, -6, 14, 0, 29, 0], 3.5)
	ui.label("Rest" if opt.recovering else "Steady", Vector2(0, -75), 26, tint, ui.FONT, true)
	ui._pose()
