@tool
extends Node2D
## A suspended lateen sail, independent wind and water layers, and the far shore.
## Animation is sampled by the owning level's clock, including in replays.
const Breeze := preload("res://src/air/breeze.gd")
const Ship := preload("res://src/sky/dhow.gd")
const LAMP := Ship.LAMP
const AFT := Ship.AFT
const BOW := Ship.BOW
@export_group("Moonlight")
@export var moon := Vector2(420.,177.):
	set(value):
		moon = value
		_preview()
@export_range(10.,120.) var radius := 60.:
	set(value):
		radius = value
		_preview()
@export var zenith := Color("10133d"):
	set(value):
		zenith = value
		_preview()
@export var lapis := Color("364eaf"):
	set(value):
		lapis = value
		_preview()
@export var haze := Color("818ade"):
	set(value):
		haze = value
		_preview()
@export_range(0.,1.) var storm := .28:
	set(value):
		storm = value
		_preview()
@export_group("Depth")
@export_range(0.,2.) var parallax := .68
@export var berth := Vector2.ZERO:
	set(value):
		berth = value
		_preview()

@onready var front = $StormFront
@onready var rays = $MoonRays
@onready var stream: Node2D = $SkyAndWater
@onready var stars: Node2D = $Stars
@onready var wind: Node2D = $Ribbons
@onready var mist: Node2D = $OuterBend
@onready var district: Node2D = $Citadel
@onready var shore: Node2D = $Arcade
@onready var birds: Node2D = $Gulls
@onready var dhow: Ship = $Dhow
@onready var sky:ShaderMaterial = $SkyAndWater.material
const Shutters := preload("res://src/air/shutters.gd")
var shutters: Shutters
var clock := 0.
var startled := -1000.
var holes:PackedVector2Array:
	get:return dhow.holes
var sail_holes:PackedVector2Array:
	get:return dhow.sail_holes
var cuts:Dictionary[Vector2,Vector3]:
	get:return dhow.cuts
var slump:float:
	get:return dhow.slump
var lantern_on:bool:
	get:return dhow.lantern_on

func _ready() -> void:
	shutters = Shutters.new()
	stream.draw.connect(_background)
	birds.draw.connect(_gulls)
	# These arches are part of the waterfront arcade, in front of the
	# hill and behind the dhow. Keep the neighbouring lit stall untouched.
	shore.add_child(shutters)
	var arches := PackedVector2Array()
	for i in [1, 3, 5]:
		arches.append(Vector2(558. + i * 40., 443. - i * 40. * .084))
	shutters.setup(arches, Vector2(23., 46.))
	shutters.modulate = Color(.95, .85, .97, .78)
	_preview()

func _background() -> void:
	stream.draw_rect(Rect2(-370,-120,2340,1140),Color.WHITE)

func _preview() -> void:
	if not is_instance_valid(dhow):return
	front.squall = storm
	rays.squall = storm
	stars.modulate.a = 1. - .82 * storm
	wind.modulate = Color.WHITE.lerp(Color("8ec6ff8a"),storm)
	sky.set_shader_parameter("squall",storm)
	stars.set("exclusion", Vector3(moon.x,moon.y,radius+19.))
	sky.set_shader_parameter("zenith",zenith)
	sky.set_shader_parameter("sky_blue",lapis)
	sky.set_shader_parameter("haze",haze)
	for plane in [mist,district,shore,dhow]:
		var wash := plane.material as ShaderMaterial
		if wash: wash.set_shader_parameter("haze",haze)
	sky.set_shader_parameter("moon_size",radius)
	update_scene(0.,Vector2.ZERO)

func update_scene(time:float, drift:Vector2) -> void:
	clock = time
	if not is_instance_valid(dhow):return
	drift *= parallax
	var breeze := Vector2(2.9 * Breeze.drift(time),0.)
	front.update_scene(time,drift)
	rays.update_scene(time,drift)
	for plane in [district,shore,dhow]:
		plane.material.set_shader_parameter("clock",time)
	stars.position = drift*Vector2(26.,10.)
	wind.position = breeze + drift*Vector2(24.,9.)
	mist.position = drift*Vector2(21.,0.)
	district.position = drift*Vector2(15.,0.)
	shore.position = drift*Vector2(9.,0.)
	shutters.present(time)
	# Pitch around the waterline so the hull doesn't skate across its
	# reflection. The rigging and both crew inherit this same transform.
	var keel := Vector2(345.,534.)
	var swell := berth + drift*Vector2(5.,1.) + Vector2(5.5*sin(.4*time),1.72*sin(1.23*time))
	var pitch := (.004+.001*storm)*sin(1.28*time) + .0017*sin(2.46*time)
	dhow.transform = Transform2D(pitch,swell + keel - keel.rotated(pitch))
	birds.position = drift*Vector2(14.,4.)
	sky.set_shader_parameter("seconds",time)
	sky.set_shader_parameter("moon",moon+stars.position)
	sky.set_shader_parameter("mooring",swell)
	sky.set_shader_parameter("arcade_shift",shore.position.x)
	dhow.update_scene(time)
	# The sail's inverse shear also locates its image on the water.
	var yard := dhow._rig().y
	sky.set_shader_parameter("pitch",pitch)
	_deck_light()
	sky.set_shader_parameter("yard",Vector2(-yard.x,1. / yard.y))
	if startled < 0. or clock - startled < 3.:birds.queue_redraw()

func _deck_light() -> void:
	sky.set_shader_parameter("deck_light",dhow.lantern_on)
	sky.set_shader_parameter("deck_flame",dhow.deck_flame())
	sky.set_shader_parameter("riding_light",Vector3(dhow.lamp.at.x,dhow.lamp.at.y,dhow.lamp.flame()))

func alarm(at: Vector2) -> void:
	shutters.startle(clock, at - shore.position)
	if startled < 0.:startled=clock
	dhow.alarm()

func reset() -> void:
	shutters.reset()
	startled = -1000.
	dhow.reset()
	_deck_light()
	birds.queue_redraw()

func boat_hit(point:Vector2) -> bool:
	return not dhow.hit(dhow.transform.affine_inverse()*point).is_empty()

func strike(point:Vector2) -> String:
	var kind := dhow.strike(dhow.transform.affine_inverse()*point)
	if kind=="lamp": _deck_light()
	return kind

func _gulls() -> void:
	var panic := maxf(0.,clock-startled) if startled>=0. else 0.
	if panic>2.8:return
	for i in 5:
		var depth := i*.201
		var phase := clock*.65+depth*4.1
		var x := fposmod(895.+i*39.-clock*33.,2400.)-400.
		var y := 178.+sin(phase)*11.-31.*depth+cos(i*1.57)*14.
		var dt := maxf(0.,panic-depth*.18)
		var bird := Vector2(x,y)+Vector2(-33.+i*27.,-121.)*dt*dt
		var bank := .18*cos(phase)+(.62-.94*depth)*smoothstep(0.,.68,dt)
		birds.draw_set_transform(bird,bank,Vector2.ONE*(.77-depth*.34))
		# Alternate short bursts of beating with a long glide. The elbows
		# lead the pinions and the wings draw in on the recovery stroke.
		var drive := smoothstep(-.58,.5,sin(phase*2.5))+smoothstep(0.,.32,dt)
		var beat := i+clock*(8.8+i*.33)+dt*4.
		var wing := minf(1.,drive)
		var wrist := -3.6+4.5*sin(beat)*wing
		var tip := -3.2+8.9*sin(beat-.85)*wing
		var span := 16.-3.6*(.5+.5*cos(beat))*wing
		var outer := 1.05+.08*sin(phase)
		birds.draw_colored_polygon(PackedVector2Array([
			Vector2(-span,tip),Vector2(-8,wrist-1.),Vector2(-6,wrist-1.),
			Vector2(-1,-.8),Vector2(0,-1.6),Vector2(1,-1.35),
			Vector2(6,wrist-1.45),Vector2(9,wrist-1.24),Vector2(span*outer,tip-.7),
			Vector2(8,wrist+.8),Vector2(6,wrist+1.3),Vector2(1,1.5),Vector2(0,2.5),
			Vector2(-2,1.1),Vector2(-6,wrist+1.3),Vector2(-8,wrist+1.1)
		]),Color("111835"))
	birds.draw_set_transform(Vector2.ZERO)
