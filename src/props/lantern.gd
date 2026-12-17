extends "res://src/ink.gd"
## Each hanging lamp owns an elliptical pool and an additive bloom.
## Keep these in world coordinates as the lantern swings or falls.
const FloorShader := preload("res://src/props/light_pool.gdshader")
const LatticeShader := preload("res://src/props/lattice.gdshader")
var _lamps: Array[Dictionary] = []
var _windows: Array[Dictionary] = []
var _bounce: Array[Dictionary] = []
var _add: CanvasItemMaterial
var _pool_shader := ShaderMaterial.new()
var _window_shader := ShaderMaterial.new()


func _patch(shader: ShaderMaterial, label: String) -> Node2D:
	var carrier := Node2D.new()
	carrier.name = label
	var tile := ColorRect.new()
	tile.size = Vector2.ONE
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.material = shader
	carrier.add_child(tile)
	add_child(carrier)
	return carrier


func setup(loads: Array, windows: Array, jars: Array) -> void:
	_pool_shader.shader = FloorShader
	_window_shader.shader = LatticeShader
	_add = CanvasItemMaterial.new()
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	for prop in loads:
		if prop.kind != "lamp":
			continue
		var pool := _patch(_pool_shader, str(prop.name) + "Pool")
		var flame := preload("res://src/ink.gd").new()
		flame.name = "Flame"
		flame.material = _add
		flame.draw.connect(_reflection.bind(flame))
		prop.add_child(flame)
		_lamps.append({"prop": prop, "pool": pool, "glint": flame})
	for jar in jars:
		var nearest
		var distance := 185.
		for entry in _lamps:
			var dx: float = jar.position.x - entry.prop.position.x
			if absf(dx) < distance:
				nearest = entry.prop
				distance = absf(dx)
		if not nearest:
			continue
		var rim := preload("res://src/ink.gd").new()
		rim.name = "RimLight"
		rim.material = _add
		rim.draw.connect(_glaze.bind(rim, jar))
		if jar.position.x < nearest.position.x:
			rim.scale.x = -1.
		jar.add_child(rim)
		_bounce.append({"jar": jar, "prop": nearest, "patch": rim})
	for pane in windows:
		var patch := _patch(_window_shader, str(pane.name) + "Light")
		var dir: Vector2 = pane.projection
		var origin: Vector2 = pane.position + dir
		var across := Vector2(102., -9.)
		patch.transform = Transform2D(across, Vector2(-111., 77.), origin - .5 * across)
		_windows.append({"prop": pane, "patch": patch})
	update(0.)


func _reflection(layer) -> void:
	# The white core peeks through the openings but the frame stays readable.
	layer.glow(V(0, 3), 101, "fe5c122d", 1.05)
	layer.glow(V(0, 4), 48, "ff991c60", 1.29)
	layer.glow(V(0, 1), 18, "ffbd5272", 2.1)
	layer.p("fff3acd7", [-5, 15, -4, 4, 1, -13, 1, 0, 4, 5, 5, 13, 0, 17])
	layer.glow(V(-20, -31), 11., "ffa33c7b", .6)


# Shape the additive highlight to the profile instead of masking details
# such as the open handle, lip and lid. Patches face the nearest emitter.
func _glaze(layer, jar) -> void:
	if jar.urn:
		layer.p("ff9932aa", [-22,-86,10,-86,-22,-84])
		layer.p("ff7c2ba0", [-32,-44,-32,-54,-26,-66,-14,-76,-9,-76,-22,-62])
	else:
		layer.p("ff9932aa", [-17,-90,14,-90,1,-88,-17,-87])
		if jar.glaze:
			layer.p("ff8c3585", [-29,-34,-28,-49,-23,-61,-11,-72,-9,-72,-20,-56])
			layer.p("ff883149", [-29,-34,-28,-49,-23,-38,-20,-14,-23,-16])
		else:
			layer.p("ff7c2ba0", [-27,-42,-27,-53,-23,-61,-11,-72,-8,-72,-21,-56])
			layer.p("ff993297", [-18,-80,-21,-81,-31,-77,-34,-68,-29,-75])
	layer.glow(V(-20, -59), 39., "ff741c4f", 1.43)
	layer.glow(V(-14, -88), 19., "ff9e2c7c", .43)


func update(clock: float) -> void:
	for entry in _lamps:
		var lamp = entry.prop
		var pool: Node2D = entry.pool
		var flame: Node2D = entry.glint
		pool.visible = lamp.visible and not lamp.smashed
		flame.visible = pool.visible
		if not pool.visible:
			continue
		var height: float = maxf(0., lamp.floor_y - lamp.at.y)
		var down: float = 1. - minf(1., height / 185.)
		var width: float = (145. + lamp.scale.x * 81.) * (1. - .51 * down)
		var point := V(
			lamp.at.x + (lamp.at.x - lamp.position.x) * 2., lamp.floor_y + 19. + 8. * lamp.scale.x
		)
		var across := V(2. * width, -.13 * width)
		var back := V(-.36 * width, .52 * width)
		pool.transform = Transform2D(across, back, point - .5 * (across + back))
		var warm: float = lamp.intensity()
		pool.modulate.a = minf(1., (.89 + .21 * down) * warm)
		flame.modulate.a = warm
		var t: float = lamp.clock * 7. + lamp.position.x
		var flutter := V(1.32 * sin(t + sin(t * .79)), 1.95 * sin(t * 1.45))
		flame.position = (lamp.at - lamp.position) / lamp.scale + flutter
		flame.scale.y = .94 + .10 * sin(t * 1.32)
		flame.rotation = lamp.angle
	for entry in _bounce:
		var live: bool = not entry.jar.broken and not entry.prop.smashed and entry.prop.visible
		entry.patch.visible = live
		if live:
			entry.patch.modulate.a = entry.prop.intensity()
	for entry in _windows:
		var pane = entry.prop
		entry.patch.visible = pane.visible and not pane.broken
		entry.patch.modulate.a = (
			.89 + .06 * sin(clock * 2.4 + pane.position.x) + .02 * sin(clock * 9.1)
		)
