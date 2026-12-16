extends Node3D
const View = preload("res://src/street_view.gd")
const TEXT = preload("res://art/Text.ttf")
var view := View.new()
var night := false
var focus := Vector2(0,0)
var finger := -1
var hint: Label
var toggle: Button
var elapsed := 0.0

func _ready() -> void:
	add_child(view)
	view.configure($Camera)
	view.follow(focus,0.0,Vector2.ZERO,true)
	var overlay := CanvasLayer.new()
	add_child(overlay)
	toggle = Button.new()
	toggle.add_theme_font_override("font",TEXT)
	toggle.add_theme_font_size_override("font_size",21)
	toggle.add_theme_color_override("font_color",Color("ffe7b0"))
	var box := StyleBoxFlat.new()
	box.bg_color = Color("102339ec")
	box.border_color = Color("e9bc7a")
	box.set_border_width_all(2)
	box.set_corner_radius_all(32)
	for style in ["normal","hover","pressed","focus"]:
		toggle.add_theme_stylebox_override(style,box)
	toggle.text = "Nightfall"
	toggle.custom_minimum_size = Vector2(178,66)
	toggle.pressed.connect(change_light)
	overlay.add_child(toggle)
	hint = Label.new()
	hint.add_theme_font_override("font",TEXT)
	hint.add_theme_font_size_override("font_size",19)
	hint.add_theme_color_override("font_outline_color",Color("1c2035"))
	hint.add_theme_constant_override("outline_size",6)
	hint.text = "Drag to explore"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(hint)
	layout()
	get_viewport().size_changed.connect(layout)

func layout() -> void:
	var size := get_viewport().get_visible_rect().size
	toggle.position = Vector2(size.x/2-89,size.y-128)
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

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_N:
		change_light()
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		var id: int = event.index if event is InputEventScreenTouch else -2
		if event.pressed and not toggle.get_global_rect().has_point(event.position):
			finger = id
		elif not event.pressed and finger==id:
			finger = -1
	elif (event is InputEventScreenDrag and event.index==finger) or (event is InputEventMouseMotion and finger == -2):
		focus += (view.floor_at(Vector2.ZERO)-view.floor_at(event.relative))*Vector2(1.4,1.0)
		focus = focus.clamp(Vector2(-3,-7),Vector2(3,7))
		hint.hide()

func _process(delta: float) -> void:
	elapsed += delta
	hint.modulate.a = clampf(5-elapsed,0,1)
	view.follow(focus,delta)
	view.illuminate(move_toward(view.tone,1.0 if night else 0.0,delta*.82))
