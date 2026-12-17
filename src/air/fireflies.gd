extends Node2D
## A few points of warm light cluster around hanging lamps and still water.
## One shared soft sprite, no per-insect lights, timers or physics bodies.
@export_node_path("Node2D") var wharf: NodePath
@export var banks := PackedVector2Array()
@export_range(0, 14) var per_lamp := 8


class Swarm:
	var lamp: Node2D
	var center: Vector2
	var count: int
	var phase: float
	var scattered := -INF
	var push := Vector2.ZERO
	var residual := Vector2.ZERO
	var dark := INF

	func displacement(at: float) -> Vector2:
		var age := at - scattered
		if age > 3.8:
			return Vector2.ZERO
		# A second report can catch the first wave in flight.
		return (residual + push * (1. - exp(-6. * age))) * (1. - smoothstep(.28, 3.8, age))


var swarms: Array[Swarm] = []
var _clock := 0.
var _drift := Vector2.ZERO
var _sprite := GradientTexture2D.new()


func _ready() -> void:
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = additive
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0., .068, .115, .18, .38, .67, 1.])
	ramp.colors = PackedColorArray(
		[
			Color("fffac9"),
			Color("ffeb89"),
			Color("ffbc4dcc"),
			Color("ff92194c"),
			Color("ff732332"),
			Color("ff591016"),
			Color("ff410000")
		]
	)
	_sprite.gradient = ramp
	_sprite.fill = GradientTexture2D.FILL_RADIAL
	_sprite.fill_from = Vector2(.5, .5)
	_sprite.fill_to = Vector2(1., .5)
	_sprite.width = 96
	_sprite.height = 96
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


func begin_round() -> void:
	swarms.clear()
	_clock = 0.
	var wet: bool = get_parent().rain
	if not wharf.is_empty():
		for fixture in get_node(wharf).loads:
			if fixture.kind == "lamp" and fixture.visible:
				_seed(fixture.position, int(ceil(per_lamp * .5)) if wet else per_lamp, fixture)
	if not wet:
		for bank in banks:
			_seed(bank, 4, null)
	queue_redraw()


func _seed(center: Vector2, count: int, lamp: Node2D) -> void:
	var group := Swarm.new()
	group.phase = center.x * .077 + center.y * .031
	group.center = center
	group.lamp = lamp
	group.count = count
	swarms.append(group)


func on_report(at: Vector2, _kind: String) -> void:
	for group in swarms:
		var away := group.center - at
		var shock := 1. - smoothstep(30., 535., away.length())
		if shock <= 0.:
			continue
		group.residual = group.displacement(_clock)
		group.push = (away.normalized() * 48. + Vector2.UP * 78.) * shock
		group.scattered = _clock


func render_world(clock: float, drift: Vector2) -> void:
	_clock = clock
	_drift = drift
	for group in swarms:
		if not group.lamp or group.dark < INF:
			continue
		# Even a cut chain first leaves the insects near the old flame.
		if group.lamp.cut or group.lamp.smashed:
			group.dark = clock
		else:
			group.center = group.lamp.at
	queue_redraw()


func _draw() -> void:
	for group in swarms:
		var alive := 1. - smoothstep(.23, 1.64, _clock - group.dark)
		if alive <= 0.:
			continue
		var burst := group.displacement(_clock)
		for i in group.count:
			var phase := group.phase + i * 2.39996
			var depth := .5 + .5 * sin(phase * 2.71)
			var t := _clock * (.58 + depth * .38)
			var pulse := smoothstep(-.69, .94, sin(phase * 7.13 + t * 2.65 + .59 * cos(t * 4.)))
			var brightness := (.09 + .91 * pulse) * alive
			if brightness < .08:
				continue
			var orbit := Vector2(cos(t + phase), sin(t * 1.28 + phase))
			var hover := Vector2(sin(phase + t * 3.1) * 14., sin(t * 4. - phase) * 8.)
			var p := group.center + orbit * (58. + depth * 62.) + hover
			p += burst.rotated(.83 * sin(phase)) * (.72 + depth) - _drift * depth * 16.
			if not group.lamp:
				p.y = lerpf(group.center.y, p.y, .42)
				# These belong on the far bank. Keep the moving hands and
				# the seal clear of bright points when looking through glass.
				brightness *= .64 * (1. - smoothstep(640., 798., p.x))
			var r := (12. + depth * 12.) * (.79 + pulse * .28)
			var span := Vector2(r, r)
			draw_texture_rect(
				_sprite, Rect2(p - span, span * 2.), false, Color(Color.WHITE, brightness)
			)
			if brightness > .86 and depth > .51:
				var wing := Vector2(r * .64, r * .084)
				var tint := Color(1., .68, .28, (brightness - .86) * 2.8)
				draw_texture_rect(_sprite, Rect2(p - wing, wing * 2.), false, tint)
