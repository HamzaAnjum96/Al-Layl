extends RefCounted
## A separate camera on the frozen stage. Gameplay aim, zoom, parallax,
## shot timing and the target under the reticle remain untouched.
const TAP_SLOP := 11.
var game
var centre: Vector2
var scale: float
var tip := 2.6
var contacts := {}
var _origin := Vector2.ZERO
var _dragging := false
var _original: Transform2D
var _viewport: Vector2
var _foreground: bool
var _lens := {}


func _init(host) -> void:
	game = host
	centre = game._centre()
	scale = game.zoom
	game.controls.clear()
	_original = game.get_node("World").transform
	_viewport = game.view_size
	_foreground = game.front.visible
	game.front.hide()
	if game.contract.motif == "tokyo":
		game.stage._badges.hide()
	var clean := {"scope": 0., "flash": 0., "strike": Vector4.ZERO, "focus_pull": Vector2.ZERO}
	for key in clean:
		_lens[key] = game.film.get_shader_parameter(key)
		game.film.set_shader_parameter(key, clean[key])
	game.hud.queue_redraw()
	compose()


func compose() -> void:
	var factor: float = scale * game._cover
	var bounds: Vector2 = game.view_mid / factor
	centre = centre.clamp(game.field.position + bounds, game.field.end - bounds)
	var world: Node2D = game.get_node("World")
	world.scale = Vector2.ONE * factor
	world.position = game.view_mid - centre * factor
	_refresh_crop()


func _refresh_crop() -> void:
	# A frozen stage still needs geometry outside the old photograph.
	# Redraw from the retained time without re-posing anyone.
	if game.contract.motif == "tokyo":
		game.stage.spatter.invalidate_view()
		game.stage.rail._bay.invalidate_view()
		game.stage.stray.queue_redraw()


func leave() -> void:
	game.photo = null
	game.controls.clear()
	game.front.visible = _foreground
	if game.contract.motif == "tokyo":
		game.stage._badges.show()
	for key in _lens:
		game.film.set_shader_parameter(key, _lens[key])
	# Reuse the exact subframe, including any pan, recoil or focus pull.
	if game.view_size == _viewport:
		game.get_node("World").transform = _original
		_refresh_crop()
		game.hud.queue_redraw()
	else:
		game.refresh()


func tick(dt: float) -> void:
	if tip > 0.:
		tip = maxf(0., tip - dt)
		game.hud.queue_redraw()


func _frame(from: Vector2, to: Vector2, ratio: float) -> void:
	# Zoom around the midpoint of the fingers, even while they translate.
	var pivot: Vector2 = centre + (from - game.view_mid) / (scale * game._cover)
	scale = clampf(scale * ratio, 1., game.lens_stops().back())
	centre = pivot - (to - game.view_mid) / (scale * game._cover)
	if tip > 0.:
		tip = 0.
		game.hud.queue_redraw()
	compose()


func _move(id: int, pos: Vector2) -> void:
	if not contacts.has(id):
		return
	var prev: Vector2 = contacts[id]
	if contacts.size() == 2:
		var ids := contacts.keys()
		var other: Vector2 = contacts[ids[1] if ids[0] == id else ids[0]]
		var ratio := maxf(24., other.distance_to(pos)) / maxf(24., other.distance_to(prev))
		_frame((prev + other) * .5, (pos + other) * .5, ratio)
	else:
		if not _dragging and _origin.distance_to(pos) < TAP_SLOP:
			return
		_dragging = true
		_frame(prev, pos, 1.)
	contacts[id] = pos


func handle(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ESCAPE, KEY_P, KEY_SPACE, KEY_ENTER, KEY_H]:
			leave()
		return
	if event is InputEventMouseButton and event.button_index != MOUSE_BUTTON_LEFT:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var ratio := 1.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else .8
			_frame(event.position, event.position, ratio)
		return
	if event is InputEventMouseMotion:
		_move(-2, event.position)
	elif event is InputEventScreenDrag:
		_move(event.index, event.position)
	elif event is InputEventScreenTouch or event is InputEventMouseButton:
		var id: int = event.index if event is InputEventScreenTouch else -2
		if event.pressed:
			if contacts.size() >= 2:
				return
			_dragging = not contacts.is_empty()
			_origin = event.position
			contacts[id] = event.position
		elif contacts.erase(id) and not event.canceled and not _dragging:
			if event.position.distance_to(_origin) < TAP_SLOP:
				leave()
