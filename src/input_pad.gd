extends Control
signal tapped(pixel:Vector2)
signal engaged
var dragging := false
var id := -1
var start: Vector2
var tip: Vector2
var value := Vector2.ZERO
var fade := 0.0
const TAP_RADIUS := 11.

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func release() -> void:
	id = -1
	value = Vector2.ZERO
	queue_redraw()

func consume(event: InputEvent) -> void:
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT):
		var touch: int = event.index if event is InputEventScreenTouch else -2
		if event.pressed and id==-1:
			id = touch
			dragging = false
			engaged.emit()
			start = event.position
			tip = start
			value = Vector2.ZERO
			fade = 0.0
		elif not event.pressed and touch==id:
			var is_tap: bool = not dragging and not event.canceled and start.distance_to(event.position) < TAP_RADIUS
			release()
			if is_tap:tapped.emit(event.position)
	elif (event is InputEventScreenDrag and event.index==id) or (event is InputEventMouseMotion and id==-2):
		tip = event.position
		if not dragging and tip.distance_to(start)<TAP_RADIUS:return
		dragging = true
		fade = 1.0
		var v := (tip-start).limit_length(70)
		start = tip-v
		value = v.normalized()*clampf((v.length()-5)/57,0,1)
	queue_redraw()

func _process(delta:float) -> void:
	if id==-1 and fade>0:
		fade = maxf(0,fade-delta*6)
		queue_redraw()

func _draw() -> void:
	if fade < .001:return
	draw_circle(start,67,Color(.065,.1,.15,.29*fade))
	draw_arc(start,67,0,TAU,64,Color(1,.86,.6,.76*fade),2,true)
	draw_circle(tip,27,Color(1,.95,.77,.73*fade))
	draw_arc(tip,27,0,TAU,44,Color(1,1,.9,.95*fade),2,true)
