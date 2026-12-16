extends Node3D
## World input uses street metres: X across, Y towards the north gate.
const SUN = preload("res://art/sun.webp")
const MOON = preload("res://art/moon.webp")
const FRAME := Vector2(19.2, 38.4)
const RIG := Vector3(-0.767944871, 0.366519143, 0.0)
const PROJECTION := preload("res://src/light.gdshader")
var cam: Camera3D
var plate: ShaderMaterial
var centre := Vector2.ZERO
var lens := Basis.from_euler(RIG)
var key: DirectionalLight3D
var fill: DirectionalLight3D
var tone := 0.0
var view_size: Vector2
var sx := 0.0
var zoom := 1.0

func point(pos: Vector2, height := 0.0) -> Vector3:
	return Vector3(pos.x, height, -pos.y)

func uv(pos: Vector2, height := 0.0) -> Vector2:
	var p := lens.transposed() * point(pos, height)
	return Vector2(p.x, p.y)

func screen(pos: Vector2, height := 0.0) -> Vector2:
	return (uv(pos, height) - centre) * Vector2(1,-1) * sx + view_size * 0.5

func floor_at(pixel: Vector2) -> Vector2:
	var p := (pixel - view_size * .5) * Vector2(1,-1) / sx + centre
	var x := uv(Vector2.RIGHT)
	var y := uv(Vector2.DOWN)
	return Vector2(p.cross(y), x.cross(p)) / x.cross(y)

func configure(camera: Camera3D) -> void:
	cam = camera
	cam.basis = lens
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	var backdrop := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = FRAME
	plate = ShaderMaterial.new()
	plate.shader = PROJECTION
	plate.set_shader_parameter("sun", SUN)
	plate.set_shader_parameter("moon", MOON)
	quad.material = plate
	backdrop.mesh = quad
	backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	backdrop.transform = Transform3D(lens, -lens.z * 18.0)
	add_child(backdrop)
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color("dddff5")
	sky.environment.ambient_light_energy = .61
	add_child(sky)
	key = DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-53,-36,0)
	add_child(key)
	fill = DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25,146,0)
	add_child(fill)
	illuminate(0.0)

func illuminate(t: float) -> void:
	tone = t
	plate.set_shader_parameter("dusk", t)
	key.light_color = Color("ffe5bd").lerp(Color("ffc599"), t)
	key.light_energy = lerpf(1.22, .72, t)
	fill.light_color = Color("ffdcac").lerp(Color("699cfe"), t)
	fill.light_energy = lerpf(.4, 1.05, t)

func follow(pos: Vector2, dt: float, shake := Vector2.ZERO, instant := false) -> void:
	view_size = get_viewport().get_visible_rect().size
	var ratio := view_size.y/view_size.x
	cam.size = clampf(9.35*zoom, 7.8, minf(17.8,37.8/ratio))
	sx = view_size.x/cam.size
	var target := uv(pos)
	target.y += minf(1.55, .092*cam.size*ratio)
	target.x *= .68
	var bounds := (FRAME - Vector2(cam.size,cam.size*ratio)) * .5 - Vector2(.045,.045)
	centre = target if instant else centre.lerp(target,1.0-exp(-dt*8))
	centre = (centre+shake).clamp(-bounds,bounds)
	cam.position = lens * Vector3(centre.x,centre.y,40.0)
