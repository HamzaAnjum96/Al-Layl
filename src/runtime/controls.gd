extends RefCounted
## A dedicated finger owns the drag. A different finger may operate the
## trigger or scope without moving the aim point on release.
var game
var finger := -1
var down := Vector2.ZERO
var pointer := Vector2.ZERO
var held := ""
var moved := false
var other := -1
var second := Vector2.ZERO
var span := 0.


func clear() -> void:
	finger = -1
	other = -1
	held = ""
	moved = false


func handle(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if game.photo:
		game.photo.handle(event)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		game.sound.unseal()
		match event.keycode:
			KEY_ESCAPE:
				game._back()
			KEY_H:
				game.command("photo")
			KEY_P:
				game.command("pause")
			KEY_SPACE, KEY_ENTER:
				if game.ledger_open:
					game.command("book")
				elif game.readying:
					game.start()
				elif game.impact.active and not game.paused:
					game.command("skip_impact")
				elif game.finish > game.RESULTS_AT:
					game.command(game.hud.primary_action())
				elif game.paused:
					game.pause(false)
				else:
					game.fire(game.aim)
			KEY_LEFT, KEY_RIGHT, KEY_TAB:
				if game.readying:
					game.command("prev" if event.keycode == KEY_LEFT else "next")
			KEY_Z, KEY_SHIFT:
				game.change_power()
			KEY_F:
				game.command("skip")
			KEY_R:
				if not game.readying:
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
			elif event.button_index == MOUSE_BUTTON_WHEEL_UP and game.power < game.MAX_POWER:
				game.change_power()
		return
	if not (
		event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag
	):
		return
	var id: int = -2 if event is InputEventMouse else event.index
	var pixel: Vector2 = event.position
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if other != -1:
			if id == finger:
				pointer = pixel
			elif id == other:
				second = pixel
			else:
				return
			_pinch()
			return
		if id == finger and held == "aim":
			var origin := pointer if moved else down
			pointer = pixel
			if down.distance_to(pixel) > 4.:
				moved = true
			if moved:
				# Integrate only this drag at the scale visible under the finger.
				# A second thumb can change the lens while a drag is in progress.
				game.drag_aim(pixel - origin)
				game.refresh()
		return
	_contact(event, pixel, id)


func _pinch() -> void:
	var distance := pointer.distance_to(second)
	var dir := 1 if distance > span * 1.34 else -1 if distance < span * .74 else 0
	if (dir == 1 and game.power < game.MAX_POWER) or (dir == -1 and game.power > 1):
		game.change_power(dir)
		span = maxf(44., distance)


func _contact(event: InputEvent, pixel: Vector2, id: int) -> void:
	if other != -1:
		# Neither release may turn into an aim tap, trigger or menu command.
		if not event.pressed and id in [finger, other]:
			clear()
		return
	if event.pressed:
		if not Rect2(Vector2.ZERO, game.view_size).has_point(pixel):
			return
		game.sound.unseal()
		var button: String = game.hud.button_at(pixel)
		if id != finger and finger != -1:
			if button == "pause" and held == "aim":
				game.command("pause")
				return
			if held == "aim":
				if button == "aim" and id >= 0 and finger >= 0:
					other = id
					second = pixel
					span = maxf(44., pointer.distance_to(pixel))
					if game.power == 1:
						game.tap_aim((pointer + second) * .5)
						game.refresh()
					return
				if button == "fire":
					game.fire(game.aim)
				if button == "zoom":
					game.change_power()
					moved = true
			return
		finger = id
		held = button
		down = pixel
		pointer = pixel
		moved = false
		if held == "aim" and game.power == 1:
			game.tap_aim(pixel)
			game.refresh()
		game.hud.queue_redraw()
	elif id == finger:
		var cmd := held
		var dragged := moved
		clear()
		if not event.canceled:
			if cmd == "aim":
				if not dragged and game.power != 1:
					game.tap_aim(pixel)
				game.refresh()
			elif game.hud.button_at(pixel) == cmd:
				game.command(cmd)
		game.hud.queue_redraw()
