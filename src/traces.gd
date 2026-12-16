extends Node3D
## Fixed pools. Trails and dust use depth-tested geometry in the same world
## as the walker, so a nearby pier also occludes a footprint or a puff of sand.
const Shadow = preload("res://src/shadow.gdshader")
const Print = preload("res://src/footprint.gdshader")
const Dust = preload("res://src/dust.gdshader")
const Field = preload("res://src/lane.gd")
const Actor = preload("res://src/walker.gd")
const SUN := Vector2(8.,-5.)/8.3
const MOON := Vector2(6.,4.)/9.
const LIFE := 4.24
const MARKS := 20
const MOTES := 14
var lane: Field
var shade: MeshInstance3D
var prints: Array[MeshInstance3D] = []
var motes: Array[MeshInstance3D] = []
var ages := PackedFloat32Array()
var flight := PackedFloat32Array()
var rates := PackedVector3Array()
var previous := Vector2.ZERO
var braking := Vector2.ZERO
var last_step := 0
var mark := 0
var mote := 0
var turn := 0.0
var rest := 0.0
var rng := RandomNumberGenerator.new()

func effect(mesh: Mesh, shader: Shader) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	var paint := ShaderMaterial.new()
	paint.shader = shader
	obj.mesh = mesh
	obj.material_override = paint
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.visible = false
	add_child(obj)
	return obj

# One shared, linearly filtered height texture bends the decals over the dune.
# Height is encoded over four metres so even 8-bit mobile sampling stays within 1 cm.
func height_texture() -> ImageTexture:
	var data := PackedByteArray()
	data.resize(Field.COLS*Field.ROWS)
	for i in data.size():
		data[i] = clampi(roundi((lane.field.decode_s16(i*2)+750)*.06375),0,255)
	var img := Image.create_from_data(Field.COLS,Field.ROWS,false,Image.FORMAT_R8,data)
	return ImageTexture.create_from_image(img)

func setup(land: Field, lens: Basis) -> void:
	lane = land
	rng.seed = 4109
	var terrain := height_texture()
	var plane := PlaneMesh.new()
	plane.subdivide_width = 31
	plane.subdivide_depth = 31
	plane.size = Vector2(5.6,5.6)
	shade = effect(plane,Shadow)
	shade.material_override.render_priority = 1
	shade.material_override.set_shader_parameter("terrain",terrain)
	shade.show()
	var sole := PlaneMesh.new()
	sole.size = Vector2(.274,.462)
	for i in MARKS:
		var print_node := effect(sole,Print)
		print_node.material_override.set_shader_parameter("terrain",terrain)
		prints.append(print_node)
		ages.append(0.)
	var dust := QuadMesh.new()
	for i in MOTES:
		var grain := effect(dust,Dust)
		grain.basis = lens
		grain.material_override.render_priority = 2
		motes.append(grain)
		flight.append(0.)
		rates.append(Vector3.ZERO)

func project(p: Vector3, sun: Vector2) -> Vector2:
	var d := p-shade.position
	return Vector2(d.x,d.z)+d.y*sun

func shadow(actor: Actor, daylight: float, t: float) -> void:
	# Project the real animated joints onto the sand in the Blender light directions.
	shade.position = actor.position+Vector3.UP*.009
	var mat: ShaderMaterial = shade.material_override
	var light := SUN.lerp(MOON,t)
	mat.set_shader_parameter("strength",lerpf(.07+.348*daylight,.247,t))
	mat.set_shader_parameter("crown",project(actor.head.to_global(Vector3(0,.39,0)),light))
	mat.set_shader_parameter("chest",project(actor.torso.to_global(Vector3(0,.97,0)),light))
	mat.set_shader_parameter("waist",project(actor.torso.to_global(Vector3(0,.53,0)),light))
	for i in 2:
		var hand := project(actor.arms[i].to_global(Vector3(0,-.43,.04)),light)
		var boot := project(actor.legs[i].to_global(Vector3(0,-.458,.065)),light)
		mat.set_shader_parameter("left_hand" if i==0 else "right_hand",hand)
		mat.set_shader_parameter("left_boot" if i==0 else "right_boot",boot)

func stamp(actor:Actor, side:int) -> void:
	var boot := actor.legs[side].to_global(Vector3(0,-.414,.045))
	var pos := Vector2(boot.x,-boot.z)
	if not lane.sandy(pos):return
	var mark_node := prints[mark]
	mark_node.position = lane.point(pos)+Vector3.UP*.014
	mark_node.rotation.y = actor.rotation.y+(.09 if side==1 else -.09)
	mark_node.show()
	ages[mark] = LIFE
	mark = (mark+1)%MARKS

func scatter(pos: Vector2, velocity: Vector2, count: int) -> void:
	if not lane.sandy(pos): return
	for i in count:
		var grain := motes[mote]
		var drift := velocity.normalized().rotated(rng.randf_range(-1.3,1.3))
		var dir := Vector3(drift.x,0,-drift.y)
		grain.position = lane.point(pos) + dir*.18 + Vector3.UP*.055
		rates[mote] = dir*rng.randf_range(.42,1.67) + Vector3.UP*rng.randf_range(.23,.98)
		flight[mote] = rng.randf_range(.44,.68)
		grain.show()
		mote = (mote+1)%MOTES

func update(actor: Actor, pos: Vector2, motion: Vector2, sun: float, t: float, dt: float) -> void:
	shadow(actor,sun,t)
	var beat := floori(actor.step/PI)
	if beat != last_step:
		stamp(actor,(beat+1)%2)
		last_step = beat
		if motion.length()>2.:scatter(pos,-motion,3)
	rest = maxf(0,rest-dt)
	if motion.length()>1.9:
		braking = motion
	var hard_stop := not braking.is_zero_approx() and motion.length()<.72
	if motion.length()>1.1 and previous.length()>1.1:
		turn = maxf(0,turn-dt*1.4)+absf(previous.angle_to(motion))
	else: turn = 0
	if rest<=0 and (turn>.45 or hard_stop):
		scatter(pos,braking if hard_stop else previous,9 if hard_stop else 13)
		turn = 0.
		rest = .28
	if hard_stop: braking = Vector2.ZERO
	previous = motion
	for i in MARKS:
		if ages[i]<=0:continue
		ages[i] -= dt
		if ages[i]<=0:
			prints[i].hide()
			continue
		var opacity := lerpf(.44,.40,t)*smoothstep(0,2.25,ages[i])
		prints[i].material_override.set_shader_parameter("strength",opacity)
	for i in MOTES:
		if flight[i]<=0:continue
		flight[i] -= dt
		if flight[i]<=0:
			motes[i].hide()
			continue
		var f := flight[i]
		motes[i].position += rates[i]*dt
		rates[i].y -= dt*1.12
		motes[i].scale = Vector3.ONE*(.376-.255*f)*(.53 if i%3==0 else 1.)
		motes[i].material_override.set_shader_parameter("dusk",t)
		motes[i].material_override.set_shader_parameter("opacity",.47*smoothstep(.0,.46,f))
