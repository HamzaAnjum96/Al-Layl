extends SceneTree
## The live lamp positions and power used by the wet quay and cast must
## agree on the first shot frame, even while the camera is moving.
var checks := 0
var failed := 0


func _initialize() -> void:
	run.call_deferred()


func expect(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failed += 1
		push_error(message)


func run() -> void:
	var port = load("res://missions/harbor/ferry.tscn").instantiate()
	root.add_child(port)
	port.start()
	for i in 30:
		port.advance(1. / 30.)
	port.present(Vector2(.34, -.25))
	var bounce = port.get_node("Bounce")
	var harbor = port.harbor
	var pier = port.tackle.get_node("PierLight")
	var reflection: Vector2 = harbor.sky.get_shader_parameter("pier")
	expect(is_equal_approx(reflection.x, pier.at.x), "Pier light follows its swinging shade")
	expect(reflection.y > .5, "Pier light reaches the channel")
	expect(port.tackle.strike(pier.at) == "lamp", "Pier shade shatters")
	port.present(Vector2(-.47, .21))
	expect(harbor.sky.get_shader_parameter("pier").y == 0., "No amber streak from a broken shade")
	expect(harbor.sky.get_shader_parameter("deck_light"), "Dhow light remains independent")

	var car = port.car
	var sailor = port.crowd.actors[4]
	var lens: Vector2 = car.headlight_at(0)
	var paint = car._paintwork.material
	var receivers := [sailor.rig.material, bounce._wet._figures[4].material, bounce._props[0]]
	for i in 2:
		var beam := "beam_a" if i == 0 else "beam_b"
		var emitted: Vector4 = car.headlight_beam(i)
		expect(emitted.z > 0., "Other headlamp remains live until hit")
		for material in receivers:
			expect(material.get_shader_parameter(beam) == emitted, "Lamp position and output agree")
		var before: Color = bounce.light_map.sample(lens)
		var key: Vector4 = sailor.rig.material.get_shader_parameter("source")
		car.damage(car.transform.affine_inverse() * car.headlight_at(i), "lamp")
		port.present(Vector2.ZERO)
		for material in receivers:
			expect(material.get_shader_parameter(beam).z == 0., "Extinguish on cloth, water and clay")
		expect(paint.get_shader_parameter("lenses")[i] == 0., "Headlight leaves the chrome")
		expect(bounce.light_map.sample(lens).r < before.r, "Each lens loses its own pool")
		expect(sailor.rig.material.get_shader_parameter("source").x < key.x, "Coat loses each lens")
	var buyer = port.crowd.actors[1]
	var reflected = bounce._wet._figures[1].material
	var lit: Vector4 = reflected.get_shader_parameter("source")
	var shadow = port.tackle.light_layer._cargo[1].patch
	var density: float = shadow.modulate.a
	expect(port.tackle.strike(port.tackle.market_lamp.at) == "lamp", "Cut market lantern")
	port.present(Vector2.ZERO)
	var dim: Vector4 = reflected.get_shader_parameter("source")
	expect(dim.x < lit.x, "Reflection also loses warm light")
	expect(dim == buyer.rig.material.get_shader_parameter("source"), "Cloth and image agree")
	expect(shadow.modulate.a < density, "No dark basket projection after cutting its key")
	expect(reflected.get_shader_parameter("arch") == .5, "One jamb remains live")
	port.start()
	port.present(Vector2.ZERO)
	expect(paint.get_shader_parameter("lenses") == Vector2.ONE, "Restart restores both beams")
	for material in receivers:
		for beam in ["beam_a", "beam_b"]:
			expect(material.get_shader_parameter(beam).z > 0., "Replay restores each receiver")
	expect(reflected.get_shader_parameter("arch") == 1., "Restart restores both jambs")
	port.free()
	print("Ferry lighting checks: ", checks, " failed: ", failed)
	quit(int(failed != 0))
