extends SceneTree
## godot --resolution 780x360 --script tests/squint.gd
## Render gameplay and the HUD directly at phone resolution. Thin ropes
## can disappear at 360p even when they survive resizing a desktop image.
const PHONE := Vector2i(780, 360)
var game
var failed := 0
var count := 0
var color_frame: Image


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Use a rendered viewport. On Linux, run through xvfb-run.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	game = load("res://main.tscn").instantiate()
	game.persistent = false
	root.add_child(game)
	game.set_process(false)
	for i in 2:
		game.load_contract(game.catalog[i], false)
		for frame in [354, 198][i]:
			game._process(1. / 60.)
		for frame in 3:
			await RenderingServer.frame_post_draw
		var stage = game.stage
		var image := capture(["ferry", "crossing"][i])
		if image == null:
			break
		match i:
			0:
				probe(image, "Letter", stage.crowd.letter, 4, 90)
				for anchor in ["GateHoist", "Oranges"]:
					probe_chain(image, stage.tackle.get_node(anchor))
				for n in stage.car.AXLES.size():
					probe(
						image, "Wheel %d" % (n + 1), stage.car.transform * stage.car.AXLES[n], 7, 35
					)
				for lamp in [stage.tackle.market_lamp, stage.tackle.gate_lamp]:
					probe(image, lamp.name, lamp.at, 5, 60)
					probe_chain(image, lamp)
			1:
				probe(image, "Courier", stage.runner.position - Vector2(0, 74), 12, 45)
				for watch in stage.lamps:
					var base := Vector2(watch.position.x + watch.aim, watch.deck)
					probe(
						image,
						watch.name + " beam",
						watch.position.lerp(base, .56),
						12,
						25,
						false,
						42
					)
					probe(image, watch.name + " lens", watch.position, 5, 70)
					probe(image, watch.name + " guard", watch.operator_at, 6, 28, true)
				for jar in stage.pots:
					probe(image, jar.name, jar.at + Vector2(0, -42), 9, 35)
	game.load_contract(game.catalog[2], false)
	for i in 120:
		game._process(.05)
	for i in 2:
		await RenderingServer.frame_post_draw
	var street := capture("city")
	var hotel = game.stage
	var bank: Vector2 = hotel.service.box_at(0).lerp(hotel.service.box_at(1), .5)
	if street:
		for i in 2:
			probe(
				street,
				"Transformer %d at 1×" % i,
				hotel.service.transform * hotel.service.box_at(i),
				3,
				40
			)
		# The enamel door should sit in the wall's shadow. A bright badge
		# in the centre would betray the solution in the wide view.
		var cabinet: Vector2 = hotel.service.transform * hotel.service.BELL
		probe(street, "Recessed junction at 1×", cabinet, 5, 9, true)
		var at := Vector2i((game.screen(cabinet) * Vector2(PHONE) / game.view_size).round())
		var bright := 0
		for y in range(-5, 6):
			for x in range(-4, 5):
				if street.get_pixelv(at + Vector2i(x, y)).r > .48:
					bright += 1
		count += 1
		if bright > 5:
			failed += 1
			push_error("Junction reads as a beacon at 1×")
		probe(street, "Taxi roof sign", Vector2(286, 726), 4, 40)
		# At this scale the whitewall is six pixels from the axle. Compare
		# it to the dark outer tyre on each side, away from the wing above.
		var taxi = hotel.street.get_node("Taxi")
		for i in taxi.WHEELS.size():
			var wheel: Vector2 = taxi.transform * Vector2(taxi.WHEELS[i], taxi.AXLE)
			probe(street, "Taxi wheel %d" % i, wheel, 6, 35, false, 11)
		# Compare the porter's silhouette with the backlight inside his own window.
		var porter = hotel.rooms[4].guest
		var shoulder: Vector2 = hotel.to_local(porter.to_global(Vector2(0, -62)))
		probe(street, "Guest silhouette", shoulder, 3, 45, true, 10)
		probe(street, "Taxi headlight", Vector2(408, 769), 4, 52)
		probe(street, "Hanging lamp", hotel.bridge.lamp_at(), 6, 45)
	game.power = 4
	game.aim = bank - Vector2(8, 17)
	for i in 24:
		game._process(.05)
	for i in 2:
		await RenderingServer.frame_post_draw
	var utility := capture("utility")
	if utility:
		var hood: Vector2 = hotel.service.transform * (hotel.service.BELL + Vector2(0, -20))
		probe(utility, "Cabinet lid at 4×", hood, 5, 30)
		for i in 2:
			probe(
				utility,
				"Transformer %d at 4×" % i,
				hotel.service.transform * hotel.service.box_at(i),
				10,
				65
			)
	# Cover every playable address, including the top row where the
	# camera limit moves the crosshair away from the centre of the lens.
	for attempt in hotel.REGISTER.size():
		if attempt > 0:
			game.reset()
			game.power = 4
			game.zoom = 4.
			for frame in 8:
				game._process(.05)
		var room = hotel.target
		var suffix := "" if attempt == 0 else "-%s" % room.index
		print("Suite ", room.index)
		game.aim = hotel.center(room.index)
		for i in 30:
			game._process(.05)
		for i in 2:
			await RenderingServer.frame_post_draw
		var suite := capture("hotel" + suffix)
		if suite:
			var lamp: Vector2 = hotel.room_point(
				room.index, room.interior.fixture + room.interior.offset
			)
			var bird: Vector2 = hotel.room_point(
				room.index, room.interior.cage + room.interior.offset + Vector2(0, 2)
			)
			probe(suite, "Green lamp", lamp, 6, 42)
			probe_color("Green lamp", lamp, true)
			# Compare the bird with the lit sides of its cage, avoiding the dark crosshair.
			probe(suite, "Bird silhouette", bird, 3, 42, true, 9)
			# The stone lip should separate from the shadow under it, even on
			# a phone. Sample away from the vertical hairline of the reticle.
			var lip: Vector2 = hotel.room_point(room.index, Vector2(79, 89))
			probe(suite, "Wet sill at 4×", lip, 4, 40)
		game.fire(hotel.service.transform * hotel.service.box_at(0))
		for i in 170:
			game._process(.05)
		for i in 2:
			await RenderingServer.frame_post_draw
		var flame := capture("match" + suffix)
		if flame:
			var flame_at: Vector2 = room.mark.ignition_point() + room._cast_layer.position
			var spark: Vector2 = hotel.room_point(room.index, flame_at)
			probe(flame, "Match", spark, 7, 40)
			probe_color("Match", spark, false)
	# Check that the curb separates the lit pavement from the wet road.
	game.reset()
	game.power = 4
	game.aim = Vector2(929, 770)
	for i in 64:
		game._process(.05)
	for i in 2:
		await RenderingServer.frame_post_draw
	var pavement := capture("street")
	if pavement:
		probe(pavement, "Steam grate at 4×", hotel.street.ground(hotel.street.STEAM), 4, 20, true)
		probe(pavement, "Curb at 4×", hotel.street.ground(Vector2(962, 791)), 4, 20, true)
	print("Phone contrast: ", count, " targets, ", failed, " errors")
	game.queue_free()
	await create_timer(.35).timeout
	quit(int(failed > 0))


func probe_chain(image: Image, item) -> void:
	var anchor := Vector2(item.position.x, item.top)
	probe(image, item.name + " line", anchor.lerp(item.at, .22), 2, 24, item.kind == "lamp")


func capture(id: String) -> Image:
	var src := root.get_texture().get_image()
	color_frame = src
	if root.size != PHONE or src.get_size() != PHONE:
		failed += 1
		push_error(
			(
				"Expected a full 780×360 field on a 780×360 display. Got %s on %s."
				% [src.get_size(), root.size]
			)
		)
		return null
	var gray := Image.create_empty(PHONE.x, PHONE.y, false, Image.FORMAT_L8)
	for y in PHONE.y:
		for x in PHONE.x:
			var value := src.get_pixel(x, y).get_luminance()
			gray.set_pixel(x, y, Color(value, value, value))
	if gray.save_png("res://build/squint-" + id + ".png") != OK:
		failed += 1
		push_error("Failed to save " + id)
	return gray


# The clues must also keep their distinctive green and amber at phone size.
func probe_color(label: String, world: Vector2, green: bool) -> void:
	var center := Vector2i((game.screen(world) * Vector2(PHONE) / game.view_size).round())
	var sum := Color(0., 0., 0., 0.)
	for y in range(-4, 5):
		for x in range(-4, 5):
			sum += color_frame.get_pixelv(center + Vector2i(x, y))
	var avg := sum / 81.
	var contrast := avg.g - maxf(avg.r, avg.b) if green else avg.r - maxf(avg.g, avg.b)
	count += 1
	print(label, " RGB ", avg.to_html(false))
	if contrast < .10:
		push_error("%s lost its identifying color at 360p" % label)
		failed += 1


# Compare the lightest tenth of the target (darkest for guards and chains)
# with median nearby scenery. A single bright raindrop cannot pass a probe.
# Floors are differences on an 8-bit luma scale, lower for fine gold edges.
func probe(
	image: Image,
	label: String,
	world: Vector2,
	radius: int,
	floor_luma: int,
	dark := false,
	flank := 0
) -> void:
	var center := Vector2i((game.screen(world) * Vector2(PHONE) / game.view_size).round())
	var core := PackedByteArray()
	var ring := PackedByteArray()
	# A wide spotlight has continuous light above and below the core.
	# Measure its two outer flanks at the same height.
	var reach := flank if flank else radius * 2 + 6
	for y in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			if flank and absi(y) > radius:
				continue
			var d := Vector2i(x, y)
			var r2 := d.length_squared()
			if r2 <= radius * radius:
				core.append(roundi(image.get_pixelv(center + d).r * 255.))
			elif r2 >= (reach - 4) * (reach - 4) and r2 <= reach * reach:
				ring.append(roundi(image.get_pixelv(center + d).r * 255.))
	core.sort()
	ring.sort()
	var target := core[floori(core.size() * (.1 if dark else .9))]
	var scene := ring[ring.size() >> 1]
	var difference := (target - scene) * (-1 if dark else 1)
	print(label, " Δ", difference)
	count += 1
	if difference < floor_luma:
		push_error("%s lost contrast at 360p (%d < %d)" % [label, difference, floor_luma])
		failed += 1
