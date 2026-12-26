extends RefCounted
## One finger owns the aim. Another may work the trigger or the lens without
## moving it. Mouse and keys do the same jobs on a desk.
const MIN_SPAN := 44.
var game
var finger := -1
var down := Vector2.ZERO
var pointer := Vector2.ZERO
var held := ""
var moved := false
var other := -1
var second := Vector2.ZERO
var span := 0.
var tapped := {}            # buttons pressed by a second finger, for the drawing


func clear() -> void:
	finger = -1
	other = -1
	held = ""
	moved = false
	tapped.clear()


func handle(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	# Godot splits Android's ACTION_CANCEL into one event for each pointer.
	# The first ends the gesture, even if later releases are lost.
	if event is InputEventScreenTouch and event.canceled:
		clear()
		return
	if event is InputEventKey:
		if event.pressed and not event.echo:
			_key(event.keycode)
		return
	if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT:
		if event.pressed:
			game.sound.unseal()
			match event.button_index:
				MOUSE_BUTTON_RIGHT:
					game.change_power()
				MOUSE_BUTTON_WHEEL_DOWN:
					if game.power > 1:
						game.change_power(-1)
				MOUSE_BUTTON_WHEEL_UP:
					if game.power < game.STOPS.back():
						game.change_power()
		return
	if not (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	var id: int = -2 if event is InputEventMouse else event.index
	var at: Vector2 = event.position
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		_drag(id, at, event is InputEventMouseMotion)
	else:
		_contact(event, at, id)


func _key(code: int) -> void:
	game.sound.unseal()
	match code:
		KEY_ESCAPE:
			game.back()
		KEY_P:
			game.command("pause")
		KEY_SPACE, KEY_ENTER:
			if game.playing():
				game.command("fire")
			else:
				game.command(game.card.primary())
		KEY_Z, KEY_SHIFT:
			game.change_power()
		KEY_R:
			game.command("again")
		KEY_M:
			game.command("sound")


func _drag(id: int, at: Vector2, mouse: bool) -> void:
	if other != -1:
		if id == finger:
			pointer = at
		elif id == other:
			second = at
		else:
			return
		_pinch()
		return
	if id == finger and held == "aim":
		var from := pointer if moved else down
		pointer = at
		if down.distance_to(at) > 4.:
			moved = true
		if moved:
			# Each movement counts at the scale that's under the finger now. The
			# lens can change halfway through a drag.
			game.drag_aim(at - from)
	elif mouse:
		game.hover = game.button_at(at)


func _pinch() -> void:
	var distance := maxf(MIN_SPAN, pointer.distance_to(second))
	var most: int = game.STOPS.back()
	var dir := 1 if distance > span * 1.34 else -1 if distance < span * .74 else 0
	if (dir == 1 and game.power < most) or (dir == -1 and game.power > 1):
		game.change_power(dir)
		span = distance
	elif game.power == most:
		span = maxf(span, distance)
	elif game.power == 1:
		span = minf(span, distance)


func _contact(event: InputEvent, at: Vector2, id: int) -> void:
	if other != -1:
		# Carry on with the thumb still on the glass. Neither release may turn
		# into a tap.
		if not event.pressed and id in [finger, other]:
			if id == finger:
				finger = other
				pointer = second
			other = -1
			down = pointer
			moved = true
		return
	if event.pressed:
		if not Rect2(Vector2.ZERO, game.canvas).has_point(at):
			return
		game.sound.unseal()
		var button: String = game.button_at(at)
		if id != finger and finger != -1:
			if held != "aim":
				return
			match button:
				"pause":
					game.command("pause")
				"aim":
					if id >= 0 and finger >= 0:
						other = id
						second = at
						span = maxf(MIN_SPAN, pointer.distance_to(at))
				"fire":
					# The sight is committed now. Lifting the aiming thumb after
					# the recoil must not move it.
					moved = true
					game.command("fire")
				"zoom":
					moved = true
					game.command("zoom")
			return
		finger = id
		held = button
		down = at
		pointer = at
		moved = false
		if held == "aim" and game.power == 1:
			game.tap_aim(at)
		elif held in ["fire", "zoom"]:
			# A trigger answers when it's pressed, not when it's let go.
			game.command(held)
	elif id == finger:
		var was := held
		var dragged := moved
		clear()
		if event is InputEventScreenTouch and event.canceled:
			return
		if was == "aim":
			if not dragged and game.power != 1:
				game.tap_aim(at)
		elif was != "" and not was in ["fire", "zoom"] and game.button_at(at) == was:
			game.command(was)
