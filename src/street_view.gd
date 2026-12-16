extends Node3D
## World input uses street metres: X across, Y towards the house.
const SUN = preload("res://art/sun.webp")
const MOON = preload("res://art/moon.webp")
const FRAME := Vector2(26.4, 52.8)
const RIG := Vector3(-0.615479709, 0.785398163, 0.0)
const PROJECTION := preload("res://src/light.gdshader")
const Field = preload("res://src/lane.gd")
var field: Field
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
var zoom := .865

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

func sand_at(pixel: Vector2) -> Vector2:
	# Intersect the orthographic ray with the surface, starting on its near side.
	var base := floor_at(pixel)
	var along := Vector2(sin(RIG.y),-cos(RIG.y))/tan(-RIG.x)
	var low := -1.0
	var high := 3.4
	for i in 14:
		var z := (low+high)*.5
		if field.height(base+along*z) > z:low = z
		else:high = z
	return field.bounds(base+along*low)

func configure(camera: Camera3D, land:Field) -> void:
	field = land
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
	_add_dunes()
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
	plate.set_shader_parameter("traveller",uv(pos,field.height(pos)))
	target.y += minf(1.55, .092*cam.size*ratio)
	target.x *= .89
	var bounds := (FRAME - Vector2(cam.size,cam.size*ratio)) * .5 - Vector2(.045,.045)
	centre = target if instant else centre.lerp(target,1.0-exp(-dt*8))
	centre = (centre+shake).clamp(-bounds,bounds)
	cam.position = lens * Vector3(centre.x,centre.y,40.0)

func _add_dunes() -> void:
	# A real height mesh behind the sprite also hides objects on the far side
	# of a ridge. Its UVs match the camera used to light the Blender scenery.
	var v := PackedVector3Array()
	var uv_map := PackedVector2Array()
	var idx := PackedInt32Array()
	const WIDTH := 109
	for row in 273:
		for col in WIDTH:
			var pos := Vector2((col-54)*.25,(row-136)*.25).rotated(Field.ANGLE)
			var p := field.point(pos)-Vector3.UP*.063
			var q := lens.transposed()*p
			uv_map.append(Vector2(.5,.5)+Vector2(q.x,-q.y)/FRAME)
			var i := v.size()
			v.append(p)
			if row>0 and col>0:
				idx.append_array(PackedInt32Array([i-WIDTH-1,i-WIDTH,i,i-WIDTH-1,i,i-1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv_map
	arrays[Mesh.ARRAY_INDEX] = idx
	var ground := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0,plate)
	ground.mesh = mesh
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
