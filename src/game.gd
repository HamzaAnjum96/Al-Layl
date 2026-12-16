extends Node3D
const View = preload("res://src/street_view.gd")
const TEXT = preload("res://art/Text.ttf")
var view := View.new()
var study := preload("res://src/look.gd").new()
var dial := preload("res://src/dial.gd").new()
var night := false
const Lane = preload("res://src/lane.gd")
const Actor = preload("res://src/walker.gd")
var models := preload("res://src/models.gd").new()
var pad := preload("res://src/input_pad.gd").new()
var hero := Actor.new()
var lane := Lane.new()
var route := preload("res://src/route.gd").new(lane)
var traces := preload("res://src/traces.gd").new()
var focus := Vector2(.16,-.69)
var velocity := Vector2.ZERO

var hint: Label
var toggle := preload("res://src/phase_button.gd").new()
var marker := preload("res://src/marker.gd").new()
var elapsed := 0.0

func _ready() -> void:
	add_child(view)
	view.configure($Camera,lane)
	view.follow(focus,0.0,Vector2.ZERO,true)
	add_child(hero)
	hero.dress(models)
	hero.position = lane.point(focus)
	hero.rotation.y = .05
	add_child(traces)
	traces.setup(lane,view.lens)
	traces.shadow(hero,lane.light(focus).x,0.)
	add_child(study)
	study.setup(self)
	var overlay := CanvasLayer.new()
	add_child(overlay)
	overlay.add_child(marker)
	overlay.add_child(dial)
	marker.modulate.a = 0.
	overlay.add_child(pad)
	pad.engaged.connect(route.stop)
	pad.tapped.connect(func(pixel:Vector2):
		velocity = Vector2.ZERO
		route.plan(focus,view.sand_at(pixel))
	)
	toggle.add_theme_font_override("font",TEXT)
	toggle.add_theme_font_size_override("font_size",21)
	toggle.text = "Nightfall"
	toggle.custom_minimum_size = Vector2(165,54)
	toggle.pressed.connect(change_light)
	overlay.add_child(toggle)
	hint = Label.new()
	hint.add_theme_font_override("font",TEXT)
	hint.add_theme_font_size_override("font_size",19)
	hint.add_theme_color_override("font_outline_color",Color("1c2035"))
	hint.add_theme_constant_override("outline_size",6)
	hint.text = "Tap the sand or drag to walk"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(hint)
	layout()
	get_viewport().size_changed.connect(layout)

func layout() -> void:
	var size := get_viewport().get_visible_rect().size
	toggle.position = Vector2(size.x-190,size.y-96)
	hint.size = Vector2(size.x,40)
	hint.position.y = size.y-179

func change_light() -> void:
	night = not night
	toggle.text = "Daybreak" if night else "Nightfall"
	if OS.get_name()=="Android":
		Input.vibrate_handheld(23)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		toggle.cancel_touch()
		pad.release()
		route.stop()
		velocity = Vector2.ZERO

func _input(event: InputEvent) -> void:
	if toggle.handle_touch(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_N:
		change_light()
	if event is InputEventMouseButton:
		if event.pressed and toggle.get_global_rect().has_point(event.position):
			return
	pad.consume(event)

func _process(delta: float) -> void:
	delta = minf(delta,.06)
	elapsed += delta
	dial.tick(delta,night)
	if dial.remaining<=0.: change_light()
	hint.modulate.a = clampf(5-elapsed,0,1)
	var control := pad.value
	if control.is_zero_approx():
		control = Input.get_vector("ui_left","ui_right","ui_up","ui_down")
	var old := focus
	if not control.is_zero_approx() and not route.points.is_empty():route.stop()
	if route.points.is_empty():
		velocity = velocity.move_toward(Lane.direction(control)*3.62,delta*24)
		focus = lane.walk(focus,velocity*delta)
	else:
		velocity = Vector2.ZERO
		focus = route.advance(focus,delta)
	hero.position = lane.point(focus)
	hero.pose(delta,elapsed,(focus-old)/maxf(.00001,delta))
	view.follow(focus,delta)
	var light := lane.light(focus)
	view.illuminate(move_toward(view.tone,1.0 if night else 0.0,delta*.82),light.y)
	traces.update(hero, focus,(focus-old)/maxf(.00001,delta),light.x,view.tone,delta)
	study.follow(self)
	marker.position = view.screen(focus,hero.position.y+1.0)
	marker.modulate.a = move_toward(marker.modulate.a,smoothstep(.79,.99,light.z),delta*8.)
