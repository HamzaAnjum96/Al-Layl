@tool
extends Node2D
## A painted city at night built from cached drawing layers. Only airborne
## silhouettes and wind streaks rebuild their geometry during play.
const Plate = preload("res://missions/crossing/art/citadel.gd")
const Dust = preload("res://missions/crossing/art/sirocco.gd")
const Night = preload("res://missions/crossing/art/moon.gdshader")
const Paper = preload("res://src/paper.gdshader")
var _sky: Node2D
var _stars: Plate
var _ridges: Plate
var _horizon: Plate
var _wind: Dust
var _district: Plate
var _city: Plate
var _loess: Dust
var _sparks: Dust
var _clock := 0.


func _ready() -> void:
	_sky = _sheet(Night)
	_stars = _plate(Plate.STARS)
	_ridges = _plate(Plate.RIDGES)
	_wind = _air(Dust.BIRDS)
	_horizon = _plate(Plate.SKYLINE)
	_district = _plate(Plate.TOWERS)
	_loess = _air(Dust.WIND)
	_city = _plate(Plate.ROOFS)
	_plate(Plate.BRIDGE)
	_sparks = _air(Dust.MOTES)
	_sheet(Paper)
	render_world(0., Vector2.ZERO)


func _sheet(effect: Shader) -> Node2D:
	var panel := Node2D.new()
	var ink := ShaderMaterial.new()
	ink.shader = effect
	panel.material = ink
	panel.draw.connect(_cover.bind(panel))
	add_child(panel)
	return panel


func _cover(panel: Node2D) -> void:
	panel.draw_rect(Rect2(-84., -52., 1768., 1020.), Color.WHITE)


func _plate(depth: int) -> Plate:
	var paint := Plate.new()
	paint.depth = depth
	add_child(paint)
	return paint


func _air(band: int) -> Dust:
	var breeze := Dust.new()
	breeze.band = band
	add_child(breeze)
	return breeze


func begin_round() -> void:
	_wind.fright = -1000.
	_sparks.fright = -1000.
	render_world(0., Vector2.ZERO)


func on_report(at: Vector2, _kind: String) -> void:
	if _wind.fright < 0.:
		_wind.fright = _clock
	_sparks.fright = _clock
	_sparks.origin = at


func render_world(clock: float, drift: Vector2) -> void:
	_clock = clock
	_sky.position = drift * Vector2(33., 16.)
	_stars.position = _sky.position
	_ridges.position = drift * Vector2(26., 11.) + Vector2(13. * sin(clock * .07), 0.)
	_horizon.position = drift * Vector2(22., 8.)
	_district.position = drift * Vector2(16., 6.)
	_city.position = drift * Vector2(9., 3.)
	_wind.position = _horizon.position
	_loess.position = _district.position
	for band in [_wind, _loess, _sparks]:
		band.clock = clock
		band.queue_redraw()
