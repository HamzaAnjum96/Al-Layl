@tool
extends "res://src/ink.gd"
## All motion uses mission time. Pause, seeking and replay leave no live timers.
## The falling banks are one batched mesh. Only a handful of close splashes
## and the banks of low mist need fresh drawing commands.

@export var extent := Vector2(1600,900):
	set(v):
		extent = v.max(Vector2.ONE)
		_build()
@export_range(0,500,1) var drops := 322:
	set(v):
		drops = v
		_build()
@export var tint := Color("abe4fb"):
	set(v):
		tint = v
		_refresh()
@export_range(0.,1.5) var intensity := .93:
	set(v):
		intensity = v
		_refresh()
@export_range(-.8,.8) var wind := -.32:
	set(v):
		wind = v
		_refresh()
@export_range(.3,1.5) var speed := .84:
	set(v):
		speed = v
		_refresh()

@export_group("Wet surfaces")
## Draw impact rings along the strip between these two points, in scene space.
@export var wet_edge := Vector2(42,744):
	set(v):
		wet_edge = v
		queue_redraw()
@export var far_edge := Vector2(1560,693):
	set(v):
		far_edge = v
		queue_redraw()
@export_range(0.,92.) var depth := 31.:
	set(v):
		depth = v
		queue_redraw()
@export_range(0,42) var ripples := 27:
	set(v):
		ripples = v
		queue_redraw()
@export var mist_centers := PackedVector2Array([Vector2(319,513), Vector2(653,297), Vector2(842,514)]):
	set(v):
		mist_centers = v
		queue_redraw()

# Keep the bank usable as an unlit standalone effect in the scene editor.
@export_group("Light catches")
@export_node_path("Node2D") var wharf := ^"../Rigging/Wharf"
@export_node_path("Marker2D") var gate := ^"../Company/People/Gate"
@onready var _quay = get_node_or_null(wharf)
@onready var _gate = get_node_or_null(gate)
# Lamp centres, reciprocal range, power. The last slot is the open arch.
var _pools := PackedVector4Array([Vector4.ZERO,Vector4.ZERO,Vector4.ZERO,Vector4.ZERO])
@onready var bank:MeshInstance2D = $Streaks
var _clock := 0.
var _drift := Vector2.ZERO

func _ready() -> void:
	_build()

func _build() -> void:
	if not is_instance_valid(bank):return
	var sheet := ArrayMesh.new()
	if drops:
		var positions := PackedVector2Array()
		var uv := PackedVector2Array()
		var indices := PackedInt32Array()
		var rng := RandomNumberGenerator.new()
		rng.seed = 4731
		for i in drops:
			var origin := V(rng.randf()*(extent.x+174.),rng.randf()*extent.y)
			var base := i*4
			for corner in [V(0,0),V(1,0),V(1,1),V(0,1)]:
				positions.append(origin)
				uv.append(corner)
			indices.append_array(PackedInt32Array([base,base+1,base+2,base,base+2,base+3]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = positions
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_INDEX] = indices
		sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		sheet.custom_aabb = AABB(Vector3(-95,-95,-1),Vector3(extent.x+190,extent.y+190,2))
	bank.mesh = sheet
	bank.visible = drops>0
	_refresh()

func _refresh() -> void:
	if not is_instance_valid(bank):return
	var m := bank.material as ShaderMaterial
	m.set_shader_parameter("extent",extent)
	m.set_shader_parameter("ink",tint)
	m.set_shader_parameter("speed",speed)
	m.set_shader_parameter("breeze",wind)
	m.set_shader_parameter("strength",intensity)
	queue_redraw()

func _light_pools() -> void:
	if not _quay:return
	var slot := 0
	for lamp in _quay.loads:
		if lamp.kind!="lamp" or slot>=3:continue
		var power := 0.
		if lamp.visible and not lamp.smashed:
			power = lerpf(1.,lamp.intensity(),.5)
		var reach:float = 86.+lamp.scale.x*112.
		_pools[slot] = Vector4(lamp.at.x,lamp.at.y,1./reach,power)
		slot += 1
	if _gate:
		var power:float = .5*(_quay.power.x+_quay.power.y)*(1.-_quay.obstruction)
		_pools[3] = Vector4(_gate.position.x,_gate.position.y-93.,1./203.,power*.73)
	bank.material.set_shader_parameter("pools",_pools)

func render_world(clock:float,drift:Vector2) -> void:
	# An impact can change a light before the next clock tick.
	_light_pools()
	_clock = clock
	_drift = drift
	var m := bank.material as ShaderMaterial
	m.set_shader_parameter("clock",clock)
	m.set_shader_parameter("parallax",drift*Vector2(16.,4.))
	queue_redraw()

func _draw() -> void:
	if intensity < .001:return
	_haze()
	for i in ripples:
		var rate := .64+.094*(i%4)
		var phase := _clock*speed*rate + i*.3984
		var age := (fposmod(phase+.29,1.)-.29)/rate
		if age>.39 or age<-.29:continue
		# Deterministic shifts between passes avoid an obvious repeated pattern.
		var wave := floorf(phase+.29)
		var u := fposmod(float(i)*.61803+wave*.2437,1.)
		var site := wet_edge.lerp(far_edge,u)
		site.y += depth*sin(i*2.7+wave*19.15)
		_splash(site,age,.79+.22*sin(i*2.34))

func _haze() -> void:
	for i in mist_centers.size():
		var phase := _clock*.39 + i*4.7
		var at := mist_centers[i] + V(sin(phase*.87)*91., cos(phase)*9.) + _drift*V(14,4)
		var density := (.068+.026*sin(phase))*intensity
		draw_set_transform(at,-.049-.016*sin(phase))
		glow(Vector2.ZERO,372.,Color(tint,density),.12)
		glow(V(91.,-14.),281.,Color(tint,density*.54),.078)
	draw_set_transform(Vector2.ZERO)

func _splash(at:Vector2,age:float,size:float) -> void:
	var strength := intensity*size
	# Skim the same pools at ankle height. The lamp high on the pier casts
	# a more diffuse patch on the street than the lantern beside the gate.
	var lead := at+V(wind,1.)*minf(age,0.)*902.
	var warm := 0.
	for pool in _pools:
		var delta := (lead-V(pool.x,pool.y))*V(1.,.32)*pool.z
		warm += pool.w*(1.-smoothstep(.03,.87,delta.length_squared()))
	var spray := tint.lerp(Color("ffbd5c"),smoothstep(0.,.65,warm))
	if age<0.:
		# Drops near the ground and their expanding wavelets share a landing point.
		var visible_amount := smoothstep(-.29,-.17,age)
		draw_line(lead-V(wind,1.)*14.,lead,Color(spray,strength*.58*visible_amount),1.34,true)
		return
	var t := age/.39
	var r := lerpf(2.,26.,1.-(1.-t)*(1.-t))*size
	var fade := (1.-t)*(1.-.65*t)*strength
	# The ellipse is built in local space. The line keeps the same weight at
	# the narrow ends as along the broad arc, even through a 4x scope.
	var front := PackedVector2Array()
	var back := PackedVector2Array()
	for k in 11:
		var unit := Vector2.from_angle(.19+2.75*k/10.)*V(r,r*.21)
		front.append(at+unit)
		back.append(at-unit)
	draw_polyline(front, Color(spray,fade*.98),1.11,true)
	draw_polyline(back, Color(spray,fade*.62),1.05,true)
	if t<.51:
		var hop := t/.51
		var shade := spray.lerp(Color.WHITE,.53)
		var shine := Color(shade,fade*.96)
		var height := -4.*hop*(1.-hop)*size
		draw_line(at-V(6.,0.),at+V(5.,0.),shine,1.22,true)
		if t<.24:glow(at,27.,Color(spray,fade*.76*(1.-t/.24)),.27)
		for side in [-1.,1.]:
			var pos := at+V((side*11.+wind*7.)*hop,height*(7.+side*2.))
			draw_line(pos,pos+V(side*1.32,-2.+3.3*hop),shine,1.48,true)
