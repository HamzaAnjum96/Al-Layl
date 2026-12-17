@tool
extends "res://src/ink.gd"
## Severable string of pennants. Local point zero and a second anchor define
## the span. The very same links are queried for hits and drawn in the frame.
@export var anchor := Vector2(842., -43.):
	set(value):
		anchor = value
		if is_node_ready():
			begin_round()
@export_range(0., 240.) var sag := 67.:
	set(value):
		sag = value
		if is_node_ready():
			begin_round()
@export_range(6, 42) var links := 22:
	set(value):
		links = value
		if is_node_ready():
			begin_round()
@export var floor_height := 433.
@export var event := "bunting.cut"

var vertices := PackedVector2Array()
var previous := PackedVector2Array()
var lengths := PackedFloat32Array()
var gaps: Dictionary = {}
var seconds := 0.
var _remaining := 0.


func _ready() -> void:
	begin_round()


func begin_round() -> void:
	gaps.clear()
	vertices.clear()
	lengths.clear()
	_remaining = 0.
	for i in links + 1:
		var t := float(i) / links
		var here := t * anchor + Vector2.DOWN * 4. * sag * t * (1. - t)
		if i > 0:
			lengths.append(vertices[-1].distance_to(here))
		vertices.append(here)
	previous = vertices.duplicate()
	queue_redraw()


func resolve_shot(at: Vector2) -> String:
	for i in links:
		if gaps.has(i):
			continue
		var a := vertices[i]
		var b := vertices[i + 1]
		var near := Geometry2D.get_closest_point_to_segment(at, a, b)
		if near.distance_to(at) < 8.:
			gaps[i] = true
			previous[i] += V(4., -1.)
			previous[i + 1] += V(-4., -1.)
			get_parent().publish(event)
			return "rope"
	return ""


func simulate(dt: float, _clock: float) -> void:
	if gaps.is_empty():
		return
	_remaining += dt
	while _remaining >= 1. / 90.:
		_remaining -= 1. / 90.
		_integrate()


func _integrate() -> void:
	for i in range(1, links):
		var point := vertices[i]
		var speed := (point - previous[i]) * .985
		previous[i] = point
		vertices[i] = point + speed + V(-.025, .17)
	for iteration in 7:
		for i in links:
			if gaps.has(i):
				continue
			var d := vertices[i + 1] - vertices[i]
			var correction := d * (1. - lengths[i] / maxf(.001, d.length()))
			if i != 0:
				vertices[i] += correction * (1. if i + 1 == links else .5)
			if i + 1 != links:
				vertices[i + 1] -= correction * (1. if i == 0 else .5)
		for i in range(1, links):
			if vertices[i].y > floor_height:
				vertices[i] = V(vertices[i].x, floor_height)


func render_world(clock: float, _drift: Vector2) -> void:
	seconds = clock
	queue_redraw()


func _draw() -> void:
	if vertices.size() != links + 1:
		return
	for i in links:
		if gaps.has(i):
			continue
		var a := vertices[i]
		var b := vertices[i + 1]
		draw_set_transform(Vector2.ZERO)
		draw_line(a, b, Color("100f2d"), 3.8, true)
		draw_line(a, b, Color("c19561"), 1.35, true)
		if i % 2 == 0:
			continue
		var at := a.lerp(b, .5)
		var tangent := b - a
		var curl := -6. + sin(seconds * 3.8 - i * .62) * 4. + cos(seconds * 2.07 - i * 1.23) * 3.
		var scale_y := clampf((floor_height + 7. - at.y) / 37., .11, 1.)
		draw_set_transform(at, tangent.angle(), V(1., scale_y))
		var base := Color("b52a44") if i % 4 == 1 else Color("217189")
		p(base, [-13, 1, 13, 1, curl + 10, 34, curl, 28, curl - 11, 36])
		p(Color("13132d59"), [2, 2, 13, 1, curl + 10, 34, curl, 28])
		l("ffba6f", [-12, 4, 12, 4], 1.6)
		p("ffc17c", [curl * .4, 8, curl * .4 + 4, 16, curl * .4, 23, curl * .4 - 4, 16])
	draw_set_transform(Vector2.ZERO)
