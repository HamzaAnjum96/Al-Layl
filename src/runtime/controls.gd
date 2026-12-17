extends RefCounted
## A dedicated finger owns the drag. A different finger may operate the
## trigger or scope without moving the aim point on release.
var game
var finger := -1
var down := Vector2.ZERO
var before := Vector2.ZERO
var pointer := Vector2.ZERO
var held := ""
var moved := false


func clear() -> void:
	finger = -1
	held = ""
	moved = false


func handle(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		game.sound.unseal()
		match event.keycode:
			KEY_ESCAPE:
				game._back()
			KEY_P:
				game.command("pause")
			KEY_SPACE, KEY_ENTER:
				if game.readying:
					game.start()
				elif game.finish > game.RESULTS_AT:
					game.reset()
				elif game.paused:
					game.pause(false)
				else:
					game.fire(game.aim)
			KEY_LEFT, KEY_RIGHT, KEY_TAB:
				if game.readying:
					game.command("prev" if event.keycode == KEY_LEFT else "next")
			KEY_Z, KEY_SHIFT:
				game.change_power()
			KEY_R:
				game.command("replay")
			KEY_M:
				game.command("mute")
		return
	if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT:
		if event.pressed:
			game.sound.unseal()
			if event.button_index == MOUSE_BUTTON_RIGHT:
				game.change_power()
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and game.power > 1:
				game.change_power(-1)
			elif event.button_index == MOUSE_BUTTON_WHEEL_UP and game.power < 4:
				game.change_power()
		return
	if not (
		event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag
	):
		return
	var id: int = -2 if event is InputEventMouse else event.index
	var pixel: Vector2 = event.position
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if id == finger and held == "aim":
			pointer = pixel
			if down.distance_to(pixel) > 4.:
				moved = true
			if moved:
				if game.power == 1:
					game.aim = game.unproject(pixel)
				else:
					game.aim = (before + (pixel - down) / game.power).clamp(Vector2.ZERO, game.SIZE)
				game.refresh()
		return
	_contact(event, pixel, id)


func _contact(event: InputEvent, pixel: Vector2, id: int) -> void:
	if event.pressed:
		if not Rect2(Vector2.ZERO, game.SIZE).has_point(pixel):
			return
		game.sound.unseal()
		var button: String = game.hud.button_at(pixel)
		if id != finger and finger != -1:
			if button == "pause" and held == "aim":
				game.command("pause")
				return
			if held == "aim":
				if button == "fire":
					game.fire(game.aim)
				if button == "zoom":
					game.change_power()
					down = pointer
					moved = true
					before = game.aim
			return
		finger = id
		held = button
		down = pixel
		pointer = pixel
		before = game.aim
		moved = false
		if held == "aim" and game.power == 1:
			game.aim = game.unproject(pixel)
			game.refresh()
		game.hud.queue_redraw()
	elif id == finger:
		var cmd := held
		var dragged := moved
		clear()
		if not event.canceled:
			if cmd == "aim":
				if not dragged and game.power != 1:
					game.aim = game.unproject(pixel)
				game.refresh()
			elif game.hud.button_at(pixel) == cmd:
				game.command(cmd)
		game.hud.queue_redraw()
