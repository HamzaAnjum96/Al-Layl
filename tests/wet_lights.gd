extends SceneTree
## Pixel checks in the compatibility renderer at 1600 × 900. The clock
## stays still during each comparison. Read the light that reaches the art,
## including secondary receivers, independently of material uniforms.
var stage
var checks := 0
var failed := 0


func _initialize() -> void:
	run.call_deferred()


func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)


func frame() -> Image:
	stage.present(Vector2.ZERO)
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


# Warm spill registers in red, even when the blue moonlight is unchanged.
# Allow three steps of 8-bit conversion for filtering and rounding.
func loss(lit: Image, dark: Image, area: Rect2i) -> int:
	var pixels := 0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if lit.get_pixel(x, y).r - dark.get_pixel(x, y).r > .015:
				pixels += 1
	return pixels


func changes(a: Image, b: Image, area: Rect2i) -> int:
	var count := 0
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var d := a.get_pixel(x, y) - b.get_pixel(x, y)
			if maxf(absf(d.r), maxf(absf(d.g), absf(d.b))) > .015:
				count += 1
	return count


# Hidden layers keep updating their lights while the camera sees only
# the receivers under test.
func isolate(parent: Node, keep: Array) -> void:
	for layer in parent.get_children():
		if layer is CanvasItem and layer not in keep:
			layer.hide()


func ferry() -> void:
	stage = load("res://missions/harbor/ferry.tscn").instantiate()
	root.add_child(stage)
	stage.start()
	# Isolate the channel and paving from the foreground glow so hiding
	# the flame alone cannot pass the reflection checks.
	var bounce = stage.get_node("Bounce")
	isolate(stage, [stage.harbor.get_parent(), bounce])
	isolate(bounce, [bounce._wet])
	var lit := await frame()
	expect(lit.get_size() == Vector2i(1600, 900), "Native camera size")
	var pier := Rect2i(104, 574, 50, 48)
	var quay := Rect2i(95, 710, 62, 59)
	var boat := Rect2i(313, 541, 60, 34)
	expect(stage.tackle.strike(stage.tackle.get_node("PierLight").at) == "lamp", "Pier lamp")
	var dark := await frame()
	expect(loss(lit, dark, pier) > 140, "Pier light leaves the near channel")
	expect(loss(lit, dark, quay) > 80, "Pier light leaves the paving")
	expect(changes(lit, dark, boat) == 0, "The dhow keeps its own lantern")
	expect(stage.tackle.strike(stage.tackle.market_lamp.at) == "lamp", "Market lamp")
	var market := await frame()
	expect(loss(dark, market, Rect2i(975, 681, 84, 39)) > 80, "Market reflection dims")
	expect(changes(dark, market, pier) == 0, "Market has no effect on the channel")
	stage.start()
	var restored := await frame()
	expect(loss(restored, dark, pier) > 140, "Replay restores the gold on the water")
	expect(changes(lit, restored, pier) == 0, "Replay matches the first pier reflection")
	stage.free()


func crossing() -> void:
	stage = load("res://missions/crossing/stage.tscn").instantiate()
	root.add_child(stage)
	stage.start()
	# Catch the runner inside the western cone. Hide the shaft, the lens
	# flare and the wet paving to measure the actual figures and their ink.
	for step in 195:
		stage.advance(1. / 60.)
	var rain = stage.get_node("Rain")
	isolate(rain, [rain._mirror])
	var shadow = stage.cast.get_parent()
	isolate(stage, [stage.runner, stage.left, stage.right, rain, shadow])
	for lamp in stage.lamps:
		isolate(lamp, [lamp._guard])
		lamp.self_modulate.a = 0.
	shadow.hide()
	var lit := await frame()
	rain.hide()
	shadow.show()
	var beam_shadow := await frame()
	expect(stage.shoot(stage.left.position) == "lamp", "Strike west searchlight")
	var moon_shadow := await frame()
	shadow.hide()
	rain.show()
	var dark := await frame()
	var west := Rect2i(Vector2i(stage.left.operator_at) - Vector2i(17, 28), Vector2i(34, 52))
	var east := Rect2i(Vector2i(stage.right.operator_at) - Vector2i(17, 28), Vector2i(34, 52))
	var x := roundi(stage.runner.position.x)
	expect(loss(lit, dark, west) > 70, "West operator loses direct light")
	expect(changes(lit, dark, east) == 0, "East operator stays lit")
	expect(loss(lit, dark, Rect2i(x - 52, 527, 104, 144)) > 80, "Runner loses searchlight")
	expect(loss(lit, dark, Rect2i(x - 68, 693, 136, 31)) > 30, "Runner reflection reacts")
	var heel := Rect2i(x - 68, 695, 136, 26)
	expect(changes(beam_shadow, moon_shadow, heel) > 25, "Isolated shadow reacts")
	stage.start()
	for step in 195:
		stage.advance(1. / 60.)
	var restored := await frame()
	expect(loss(restored, dark, west) > 70, "West light comes back on restart")
	stage.free()


func marlowe() -> void:
	stage = load("res://missions/new_york/stage.tscn").instantiate()
	root.add_child(stage)
	stage.start()
	stage.offset = .4
	# Draw the three passing characters and their wet images separately
	# from the taxi and hotel so the background cannot dominate the test.
	isolate(stage, [stage.street])
	isolate(stage.street, [stage.sidewalk])
	var lit := await frame()
	var bank = stage.service
	expect(stage._trigger(bank.transform * bank.box_at(1)) == "fuse", "Trip hotel power")
	var dark := await frame()
	var porter := Rect2i(720, 630, 98, 133)
	var flags := Rect2i(720, 798, 108, 84)
	expect(loss(lit, dark, porter) > 80, "Porter loses lobby light")
	expect(loss(lit, dark, flags) > 15, "Porter reflection loses lobby light")
	var cab = stage.street._cab
	var hem := Rect2i(447, 681, 137, 93)
	var hem_mirror := Rect2i(447, 798, 137, 63)
	for lens in cab.LENSES:
		expect(stage._trigger(cab.transform * lens) == "headlight", "Taxi lens hit")
		var dim := await frame()
		expect(loss(dark, dim, hem) > 10, "Each headlight reaches the nearby coat")
		expect(loss(dark, dim, hem_mirror) > 20, "Cab light also reaches the mirrored hem")
		expect(changes(dark, dim, porter) == 0, "Headlight stays off the distant porter")
		dark = dim
	# On the same unpowered block the pedestrian reaches the pharmacy
	# after the train has cleared. The pharmacy has an independent supply.
	stage.offset = 33.
	var pharmacy := await frame()
	var sign_at: Vector2 = stage.neighbour.position + Vector2(42, 241)
	expect(stage._trigger(sign_at) == "neon", "Break the pharmacy sign")
	var cut := await frame()
	expect(loss(pharmacy, cut, Rect2i(1410, 624, 152, 148)) > 100, "Coat loses neon")
	expect(changes(pharmacy, cut, porter) == 0, "Neon cut stays local")
	stage.start()
	stage.offset = .4
	var restored := await frame()
	expect(loss(restored, dark, porter) > 80, "Replay restores the porter's light")
	expect(changes(lit, restored, flags) == 0, "Replay matches the first porter reflection")
	stage.free()


func run() -> void:
	seed(97)
	await ferry()
	await crossing()
	await marlowe()
	print("Wet lighting checks: ", checks, " failed: ", failed)
	quit(int(failed > 0))
