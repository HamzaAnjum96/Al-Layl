extends Node3D
## World input uses street metres: X across, Y towards the house.
const SUN = preload("res://art/sun.webp")
const MOON = preload("res://art/moon.webp")
const FRAME := Vector2(26.4, 52.8)
const RIG := Vector3(-0.767944871, 0.366519143, 0.0)
const PROJECTION := preload("res://src/light.gdshader")
var cam: Camera3D
var plate: ShaderMaterial
var street := MeshInstance3D.new()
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
	_add_street()
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color("dddff5")
	sky.environment.ambient_light_energy = .61
	add_child(sky)
	key = DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-41.4,-58.0,0)
	add_child(key)
	fill = DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-51,-124,0)
	add_child(fill)
	illuminate(0.0)

# Only the geometry around the sand field needs a full depth buffer.
# The geometry shares the backdrop's orthographic UVs and day/night material.
func _add_street() -> void:
	var packed := FileAccess.get_file_as_bytes("res://art/courtyard.gz")
	var data := packed.decompress_dynamic(16777216, FileAccess.COMPRESSION_GZIP)
	if data.size() < 8:
		push_error("Missing street geometry")
		return
	var count := data.decode_u32(0)
	var indices := data.decode_u32(4)
	if count == 0 or indices % 3 != 0 or data.size() != 8 + count * 20 + indices * 4:
		push_error("Invalid street geometry")
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = data.slice(8, 8 + 12 * count).to_vector3_array()
	arrays[Mesh.ARRAY_TEX_UV] = data.slice(8 + 12 * count, 8 + 20 * count).to_vector2_array()
	arrays[Mesh.ARRAY_INDEX] = data.slice(8 + 20 * count).to_int32_array()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, plate)
	street.mesh = mesh
	street.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(street)

func illuminate(t: float, sunlight := 1.0) -> void:
	tone = t
	plate.set_shader_parameter("dusk", t)
	key.light_color = Color("ffe5bd").lerp(Color("ffc599"), t)
	key.light_energy = lerpf(1.15 * lerpf(.17,1.0,sunlight), .67, t)
	fill.light_color = Color("ffdcac").lerp(Color("699cfe"), t)
	fill.light_energy = lerpf(.33, .93, t)

func follow(pos: Vector2, dt: float, shake := Vector2.ZERO, instant := false) -> void:
	view_size = get_viewport().get_visible_rect().size
	var ratio := view_size.y/view_size.x
	cam.size = clampf(12.62*zoom, 8.7, minf(19.8,52.2/ratio))
	sx = view_size.x/cam.size
	var target := uv(pos)
	plate.set_shader_parameter("traveller",target)
	target.y += minf(1.55, .092*cam.size*ratio)
	target.x *= .89
	var bounds := (FRAME - Vector2(cam.size,cam.size*ratio)) * .5 - Vector2(.045,.045)
	centre = target if instant else centre.lerp(target,1.0-exp(-dt*8))
	centre = (centre+shake).clamp(-bounds,bounds)
	cam.position = lens * Vector3(centre.x,centre.y,40.0)
