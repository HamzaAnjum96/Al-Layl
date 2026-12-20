extends RefCounted
## Training lives outside the four-card ledger and never earns a dossier.
## Read dispatches go in the existing preferences file.
const PRACTICE = preload("res://src/perch/training.tres")
const Title = preload("res://src/perch/title.gd")
const TRAIN := Rect2(45, 801, 257, 81)
const SKIP := Rect2(1202, 22, 262, 83)
const LETTERS := {
	"last_ferry": ["The harbour", "A witness has named the men who own the quay.",
		"If that list leaves tonight, no witness will be safe."],
	"crossing": ["The old city", "Someone is waiting on the other side of the roofs.",
		"Bring our courier through to them alive."],
	"new_york": ["New York", "The man at the Marlowe has sold us out.",
		"The other guests know nothing. Keep it that way."],
	"tokyo": ["Tokyo", "Three people put a price on our courier’s head.",
		"If one gets away, the order stands."],
}
var letter := false
var _from_book := false
var _return_stamp := ""
var _letter_age := 0.


func initial(game) -> bool:
	if not game.persistent:
		return false
	# Older campaign saves have no opening marker. Only a fresh profile
	# starts unfinished, even if a pause preference saves it mid-lesson.
	# A valid backup may already be in memory while the disk is full.
	if game.profile.settings.get_sections().is_empty() and not FileAccess.file_exists(game.profile.path):
		game.profile.settings.set_value("opening", "finished", false)
	return game.profile.settings.get_value("opening", "finished", true) == false


func finish_training(game) -> void:
	if game.persistent and game.profile.settings.get_value("opening", "finished", true) == false:
		game.profile.settings.set_value("opening", "finished", true)
		game._save_progress()


func reset(game) -> void:
	letter = false
	if game.contract == PRACTICE:
		game.stage.prepare(not game.readying)


func before_start(game) -> bool:
	if game.contract == PRACTICE:
		game.stage.prepare(true)
		return false
	if not game.persistent or game.daily.active or game.contract.id not in LETTERS:
		return false
	if letter:
		game.profile.settings.set_value("dispatches", game.contract.id, true)
		letter = false
		game._save_progress()
	elif not game.profile.settings.get_value("dispatches", game.contract.id, false):
		letter = true
		_letter_age = game.brief_time
		game.sound.play("paper")
		game.controls.clear()
		game.hud.queue_redraw()
	return letter


func back(game) -> bool:
	if letter:
		letter = false
		game.controls.clear()
		game.hud.queue_redraw()
		return true
	if game.contract == PRACTICE and (game.readying or game.result != "") and not game.paused:
		_return_to_book(game, _from_book)
		return true
	return false


func command(game, cmd: String) -> bool:
	if cmd == "train" and game.ledger_open:
		_from_book = true
		# The practice scene has its own rules. Preserve the exact daily
		# briefing underneath the book, including across midnight UTC.
		_return_stamp = game.daily.stamp
		game.load_contract(PRACTICE, false)
		game.sound.play("cloth")
		return true
	if game.contract == PRACTICE:
		if cmd in ["skip_training", "brief", "book", "briefing"]:
			_return_to_book(game, _from_book or cmd in ["book","brief"])
			return true
		if cmd in ["prev","next"]:
			return true
	return false


func _return_to_book(game, ledger: bool) -> void:
	game.load_contract(game.catalog[game.selection], true, _return_stamp)
	_return_stamp = ""
	game.ledger_open = ledger
	game.page = floori(game.selection / float(game.hud.BOOK_SIZE))
	_from_book = false
	finish_training(game)
	game.sound.play("cloth")


func button(ui, point: Vector2) -> String:
	var game = ui.game
	if letter:
		return "start"
	if game.ledger_open and game.exhibit.x < 0 and TRAIN.has_point(point - ui.bottom_left):
		return "train"
	if game.contract != PRACTICE or game.paused:
		return ""
	if (game.readying or game.result == "") and not game.impact.active and SKIP.has_point(point - ui.top_right):
		return "skip_training"
	if game.readying:
		return "start"
	if game.result != "" and not game.impact.active:
		if game.finish >= game.RESULTS_AT:
			if ui.AGAIN.has_point(point - ui.bottom_right):
				return "replay"
			if ui.RESUME.has_point(point - ui.bottom_right):
				return "skip_training"
		return "wait"
	return ""


func overlay(ui) -> bool:
	var game = ui.game
	if letter:
		_dispatch(ui)
		return true
	if game.contract != PRACTICE or game.paused or game.impact.active:
		return false
	if game.readying:
		Title.paint(ui, game.brief_time)
	elif game.result != "":
		if game.finish >= game.RESULTS_AT - .24:
			_result(ui)
		return true
	else:
		ui.reticle()
		ui.aim_buttons()
		_prompt(ui)
	ui._anchor(ui.top_right)
	ui._secondary(SKIP, "Skip training", "skip_training", ui.PALE)
	return true


func _result(ui) -> void:
	var game = ui.game
	var won: bool = game.won()
	var outcome = game.session.outcome
	ui._band()
	ui.insignia(Vector2(113, 806), .92, "won" if won else "miss", game.finish)
	ui._fitted(outcome.title, 219, 795, 55, ui.PALE, ui.HEAD, 760.)
	ui._fitted(outcome.description, 219, 847, 29, ui.PALE, ui.FONT, 785.)
	ui._anchor(ui.bottom_right)
	ui._secondary(Rect2(1030, 764, 196, 80), "Replay" if won else "Retry", "replay")
	ui.primary("Contracts" if _from_book else "Continue", "skip_training")


func _prompt(ui) -> void:
	var game = ui.game
	var stage = game.stage
	var tip := "Tap the urn to aim. Drag to adjust."
	var title := "Break the blue urn"
	var mark: Vector2 = stage.pot.position - Vector2(0, 50)
	var z: float = game.zoom
	var focus: Vector2 = game.sight_point()
	var ring := Vector2.INF
	var held: bool = game.sight == "body"
	if stage.revealed < INF:
		title = "Ring the bell"
		tip = "Look for two ways to ring the bell."
		mark = stage.bell.PIVOT + Vector2(0, 100)
		if stage.clock - stage.revealed > 2.:
			tip = "Aim at the brass or knock the red hammer loose."
			if z > 2.4 and focus.distance_to(mark) > 130.:
				tip = "Tap 4× to see the whole tower again."
				ring = ui.lens_at()
	elif z < 1.65 and stage.inspected == INF:
		tip = "Tap 1× to zoom in. You can also pinch out."
		ring = ui.lens_at()
	if held or (stage.revealed == INF and absf(stage.porter.position.x - mark.x) < 45.):
		if z > 1.65 or stage.inspected < INF or held:
			tip = "Hold fire. Wait for the porter to pass."
	elif game.sight == "lens":
		tip = "Tap the trigger to fire."
		ring = ui.fire_at()
	elif game.rounds <= 1 and not game.sight:
		tip = "Last round. Take your time."
	ui._anchor(Vector2.ZERO)
	var line: float = ui.HEAD.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 33).x
	ui.plate(Rect2(32,30,121. + line,75.),14.,ui.GOLD)
	ui.crest(Vector2(78,67),.63)
	ui.left(title, 124,79,33)
	ui._anchor(ui.bottom_left if not game.options.left else ui.bottom_right)
	for i in game.contract.rounds:
		ui.cartridge((53. if not game.options.left else 1397.) + 30. * i, 826., i < game.rounds)
	ui._anchor(ui.bottom_center)
	var w := minf(895.,ui.FONT.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x+52.)
	ui.plate(Rect2(800.-w*.5,784.,w,74.),14.,ui.EDGE)
	ui._fitted(tip, 826.-w*.5, 832., 30, ui.GOLD if held else ui.PALE, ui.FONT, w-52.)
	ui._anchor(Vector2.ZERO)
	if ring.is_finite():
		var radius: float = 49. if ring == ui.lens_at() else ui.fire_radius()
		ui.circle(ring, radius+10.+3.*sin(game.time*4.),ui.GOLD,3.)


func _dispatch(ui) -> void:
	var game = ui.game
	var lines: Array = LETTERS[game.contract.id]
	var slip := 1.-smoothstep(0.,.24,game.brief_time-_letter_age)
	ui.draw_rect(ui._screen,Color("06061db0"))
	ui._anchor(ui.middle + Vector2(0,slip*42.))
	# Folded correspondence. A different impression seals each dispatch.
	ui.p("010421ab",[262,290,1380,259,1377,738,240,766])
	ui.g("8a4a26","361b25",[216,265,1360,246,1390,711,230,741])
	ui.g("fbdca1","e8bc78",[237,232,1356,232,1356,704,237,704])
	ui.g("fff1c7","f2d192",[237,232,795,232,795,704,237,704],0)
	ui.g("e6ba78","ffe9bf",[795,232,1356,232,1356,704,795,704],0)
	ui.box("fff7d180",795,232,2,472)
	ui.draw_rect(Rect2(256,250,1082,435),Color("85452585"),false,1.6)
	ui.insignia(Vector2(800,230),.82,game.contract.motif,game.brief_time)
	ui.label(lines[0].to_upper(),Vector2(800,337),25,Color("8d4422"),ui.FONT)
	ui.label(game.contract.title,Vector2(800,411),64,Color("28162d"))
	ui.l("b57841",[429,446,774,446],1.5)
	ui.l("b57841",[826,446,1171,446],1.5)
	ui.diamond(Vector2(800,446),12.,Color("974720"))
	for i in 2:
		ui.label(lines[i+1],Vector2(800,510+48*i),34,Color("301b2a"),ui.FONT)
	ui.label("Tap to begin",Vector2(800,645),28,Color("7e391f"),ui.FONT)
