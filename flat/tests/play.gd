extends SceneTree
## Plays the whole app from a list of moves and saves pictures of it.
## out=prefix at=t1,t2,...           single pictures
## out=folder from= to= fps=         every frame, numbered
## to= with --write-movie            the sound, in step with those frames
## do=time:what[:args];...           start, zoom, fire, pause, again, title,
##    aim:x:y, aim:letter, track:letter (follows a thing), free
const Aim := preload("res://tests/aim.gd")
const Game := preload("res://src/game.gd")
const DT := 1. / 60.

var game
var follow = null
var moves := []


func _initialize() -> void:
	run.call_deferred()


func arg(name: String, other: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(name + "="):
			return a.substr(name.length() + 1)
	return other


func place(q: Array) -> Variant:
	return Vector2(float(q[0]), float(q[1])) if q.size() > 1 else q[0]


func act() -> void:
	while not moves.is_empty() and game.time >= moves[0][0] - .0001:
		var m: Array = moves.pop_front()
		match m[1]:
			"aim":
				follow = null
				glide(Aim.at(game.stage, place(m[2])), 0.)
			"pan":
				follow = null
				glide(Aim.at(game.stage, place(m[2])), .5)
			"track":
				follow = place(m[2])
			"free":
				follow = null
			"fire":
				var kind: String = game.fire(game.aim)
				print("%.2f fired at %s: %s" % [game.time, game.aim.round(), kind])
			_:
				game.command(m[1])
	if _long > 0.:
		_age += DT
		var u := clampf(_age / _long, 0., 1.)
		game.aim = _a.lerp(_b, u * u * u * (u * (u * 6. - 15.) + 10.))
		if u >= 1.:
			_long = 0.
	if follow != null:
		game.aim = game.aim.lerp(Aim.at(game.stage, follow), 1. - exp(-DT * 9.))


var _a := Vector2.ZERO
var _b := Vector2.ZERO
var _age := 0.
var _long := 0.


func glide(to: Vector2, long: float) -> void:
	_a = game.aim
	_b = to
	_age = 0.
	_long = long
	if long <= 0.:
		game.aim = to


func run() -> void:
	root.content_scale_size = Vector2i(1600, 900)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	game = Game.new()
	game.keeps = false
	for id in arg("found", "").split(",", false):
		game.found[id] = true
	root.add_child(game)
	game.set_process(false)
	game.stage.fact.connect(func(k: String, v: bool) -> void: print("%.2f %s %s" % [game.time, k, v]))
	for m in arg("do", "").split(";", false):
		var q := Array(m.split(":"))
		moves.append([float(q[0]), q[1], q.slice(2)])
	var fps := float(arg("fps", "0"))
	if fps > 0.:
		await film(fps)
	elif arg("at", "") == "":
		while game.time < float(arg("to", "1")):
			act()
			game.step(DT)
			await process_frame
	else:
		var n := 0
		for when in arg("at", "0").split(","):
			forward(float(when))
			await shoot("%s%d.png" % [arg("out", "user://p"), n])
			n += 1
	quit()


func forward(to: float) -> void:
	while game.time < to - .0001:
		act()
		game.step(DT)


func shoot(path: String) -> void:
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if path.ends_with("jpg"):
		image.save_jpg(path, .93)
	else:
		image.save_png(path)


func film(fps: float) -> void:
	var from := float(arg("from", "0"))
	var n := int(round(from * fps))
	while n / fps < float(arg("to", "1")) - .0001:
		forward(n / fps)
		await shoot("%s/%05d.jpg" % [arg("out", "user://"), n])
		n += 1
