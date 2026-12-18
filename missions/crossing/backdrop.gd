@tool
extends Node2D
## A painted city at night built from cached drawing layers. Only airborne
## silhouettes and wind streaks rebuild their geometry during play.
const Plate = preload("res://missions/crossing/art/citadel.gd")
const Dust = preload("res://missions/crossing/art/sirocco.gd")
const Night = preload("res://missions/crossing/art/moon.gdshader")
const Airlight = preload("res://src/sky/airlight.gdshader")
# Far ridges lose their small contrasts first. The blue settles down to a
# trace on the playable bridge. Tint RGB and layer strength share one swatch.
const FOG := {
	Plate.STARS: Color(.79, .85, 1., .58),
	Plate.RIDGES: Color(.45, .57, .92, .47),
	Plate.SKYLINE: Color(.43, .56, .88, .42),
	Plate.TOWERS: Color(.34, .48, .84, .305),
	Plate.ROOFS: Color(.24, .34, .72, .135),
	Plate.BRIDGE: Color(.145, .19, .50, .035),
}
const AIR := {
	Dust.BIRDS: Color(.34, .49, .87, .34),
	Dust.WIND: Color(.29, .38, .81, .22),
	Dust.MOTES: Color(.23, .25, .62, .05),
}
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
const Shutters := preload("res://src/air/shutters.gd")
var shutters: Shutters


func _ready() -> void:
	shutters = Shutters.new()
	_sky = _sheet(Night)
	_stars = _plate(Plate.STARS)
	_ridges = _plate(Plate.RIDGES)
	_wind = _air(Dust.BIRDS)
	_horizon = _plate(Plate.SKYLINE)
	_district = _plate(Plate.TOWERS)
	_loess = _air(Dust.WIND)
	_city = _plate(Plate.ROOFS)
	# Unlit arched openings from citadel._terraces, behind the bridge.
	_city.add_child(shutters)
	shutters.setup(
		[
			Vector2(314.85, 539.),
			Vector2(342.85, 539.),
			Vector2(489.85, 586.),
			Vector2(631.85, 570.),
			Vector2(645.85, 570.),
			Vector2(759.85, 601.),
			Vector2(849.85, 592.),
			Vector2(929.85, 552.),
			Vector2(943.85, 552.),
			Vector2(1076.85, 549.),
			Vector2(1118.85, 549.)
		],
		Vector2(5.4, 13.)
	)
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
	panel.draw_rect(Rect2(-385., -52., 2370., 1020.), Color.WHITE)


func _wash(tint: Color) -> ShaderMaterial:
	var wash := ShaderMaterial.new()
	wash.shader = Airlight
	wash.set_shader_parameter("fog", tint)
	return wash


func _plate(depth: int) -> Plate:
	var paint := Plate.new()
	paint.depth = depth
	paint.material = _wash(FOG[depth])
	add_child(paint)
	return paint


func _air(band: int) -> Dust:
	var breeze := Dust.new()
	breeze.band = band
	breeze.material = _wash(AIR[band])
	add_child(breeze)
	return breeze


func begin_round() -> void:
	shutters.reset()
	_wind.fright = -1000.
	_sparks.fright = -1000.
	render_world(0., Vector2.ZERO)


func on_report(at: Vector2, _kind: String) -> void:
	if _wind.fright < 0.:
		_wind.fright = _clock
	shutters.startle(_clock, at - _city.position)
	if _clock - _sparks.fright >= 2.:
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
	shutters.present(clock)
	_wind.position = _horizon.position
	_loess.position = _district.position
	for band in [_wind, _loess, _sparks]:
		band.clock = clock
		band.queue_redraw()
