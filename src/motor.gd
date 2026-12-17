@tool
extends Node2D
## A reusable sedan. Its origin sits on the road under the front bumper.
## Feed the scene clock and current travel speed to update_scene. Collision
## uses the same body transform and independent axle positions as the art.

signal damaged(part: String, local_hit: Vector2)
signal immobilized(part: String)

@export var headlights := true:
	set(enabled):
		headlights = enabled
		_set_lights()
@export var engine_running := true
@export var boarding_point := Vector2(165,10)
@export var paint := Color.WHITE:
	set(tint):
		paint = tint
		if is_instance_valid(_paintwork):
			_paintwork.modulate = tint

const AXLES := [Vector2(116,-24), Vector2(282,-24)]
const LIGHTS := [Vector2(14,-60), Vector2(55,-58)]
const SHELL := [0,-37,6,-74,76,-86,103,-122,123,-128,225,-127,
	238,-122,275,-87,348,-90,355,-30,306,-22,78,-16,17,-30]
const PANES := [
	[78,-84,106,-117,143,-118,118,-82],
	[131,-82,153,-118,194,-118,196,-83],
	[205,-84,203,-118,225,-118,256,-86]
]
const BONNET := [3,-78,135,-84,146,-42,78,-39,69,-49,3,-49]

const BODY := preload("res://src/vehicle/saloon.svg")
const TIRE := preload("res://src/vehicle/tire.svg")
const RIM := preload("res://src/vehicle/rim.svg")
const SPOKES := preload("res://src/vehicle/spokes.svg")
const BEAM := preload("res://src/vehicle/beam.svg")
const HEADLAMP := preload("res://src/vehicle/headlamps.svg")

var disabled := false
var _clock := 0.
var _spin := 0.
var _last_speed := 0.
var _lean := 0.
var _wobble := 0.
var _flatten := Vector2.ZERO
var _flat := [false, false]
var _out := [false, false]
var _punctures := PackedVector2Array()
var _door_marks := PackedVector2Array()
var _shattered := [Vector2.INF, Vector2.INF, Vector2.INF]
var _burning := false
var _ignition_time := 0.
var _plume_speed := 0.
var _vent := Vector2.ZERO
var _chassis := Node2D.new()
var _damage := Node2D.new()
var _exhaust := Node2D.new()
var _driver := Node2D.new()
var _door := Node2D.new()
var _cab := Node2D.new()
var _driver_role := ""
const PANEL := [130,-83,199,-85,199,-26,151,-23,144,-53]
const SASH := [127,-80,152,-121,199,-121,199,-82]
const HINGE := Vector2(139.,-79.)
var _paintwork: Sprite2D
var _taillight: Sprite2D
var _axles: Array[Node2D] = []
var _tires: Array[Sprite2D] = []
var _spokes: Array[Sprite2D] = []
var _rays: Array[Sprite2D] = []
var _lamps: Array[Sprite2D] = []
var _halo := GradientTexture2D.new()

func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.38),Color.TRANSPARENT])
	ramp.offsets = PackedFloat32Array([0., .38, 1.])
	_halo.gradient = ramp
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(.5,.5)
	_halo.fill_to = Vector2(1.,.5)
	_halo.width = 128
	_halo.height = 128

	# A child CanvasItem keeps its display list until its geometry changes.
	# Bouncing on the suspension only updates one parent transform.
	_add_part(self, _chassis, "Suspension")
	_paintwork = _sprite(_chassis, "Body", BODY, Vector2(178.5,-69), Vector2(365,130))
	_paintwork.modulate = paint
	_add_part(_chassis, _cab, "Interior")
	_cab.draw.connect(_paint_cab)
	_add_part(_chassis, _door, "Door")
	# Letter and actor pass behind the near side of the open door.
	_door.z_index = 3
	_door.draw.connect(_paint_door)
	_add_part(_chassis, _driver, "Driver")
	_driver.draw.connect(_paint_driver)
	_add_part(_chassis, _damage, "Damage")
	_damage.draw.connect(_paint_damage)
	for i in 2:
		var at: Vector2 = LIGHTS[i]
		_rays.append(_sprite(_chassis, "Beam%d"%i, BEAM, at + Vector2(-141,40), Vector2(284,122)))
		_lamps.append(_sprite(_chassis, "Light%d"%i, HEADLAMP, at, Vector2(96,72)))
		var axle := Node2D.new()
		_add_part(self, axle, "Wheel%d"%i)
		_axles.append(axle)
		_tires.append(_sprite(axle, "Tire", TIRE, Vector2.ZERO, Vector2(54,50)))
		var hub := Node2D.new()
		_add_part(axle, hub, "Hub")
		hub.position.x = 2.
		hub.scale.x = .855
		_sprite(hub, "Chrome", RIM, Vector2.ZERO, Vector2(30,30))
		_spokes.append(_sprite(hub, "Spokes", SPOKES, Vector2.ZERO, Vector2(26.25,26.25)))
	_taillight = _sprite(_chassis, "Brake", _halo, Vector2(346,-69), Vector2(66,54))
	_taillight.modulate = Color("ff462375")
	_add_part(self, _exhaust, "Plumes")
	_exhaust.draw.connect(_paint_plumes)
	reset()

func _add_part(parent: Node, node: Node, label: String) -> void:
	node.name = label
	parent.add_child(node, false, Node.INTERNAL_MODE_BACK)

func _sprite(parent: Node, label: String, texture: Texture2D, centre: Vector2, size: Vector2) -> Sprite2D:
	var item := Sprite2D.new()
	item.texture = texture
	item.position = centre
	item.scale = size / texture.get_size()
	_add_part(parent, item, label)
	return item

func reset() -> void:
	disabled = false
	_burning = false
	_ignition_time = 0.
	_plume_speed = 0.
	_flat.fill(false)
	_flatten = Vector2.ZERO
	_lean = 0.
	_wobble = 0.
	_last_speed = 0.
	_chassis.transform = Transform2D.IDENTITY
	_out.fill(false)
	_punctures.clear()
	_door_marks.clear()
	_door.queue_redraw()
	_shattered.fill(Vector2.INF)
	_clock = 0.
	_spin = 0.
	board(0.)
	_set_lights()
	_damage.queue_redraw()
	_exhaust.queue_redraw()
	_suspension(0.,0.)

func board(progress: float, role := "") -> void:
	var swing := smoothstep(.4,.635,progress)*(1.-smoothstep(.776,.985,progress))
	if _door.visible != (swing > .001) and not _door_marks.is_empty():
		_damage.queue_redraw()
	_door.visible = swing > .001
	_cab.visible = _door.visible
	if _door.visible:
		# A projected hinge in the plane of the body. The handle comes
		# towards the viewer while the front of the door stays pinned.
		var angle := 1.03*swing
		var axis := Vector2(cos(angle)-.13*sin(angle),.39*sin(angle))
		_door.transform = Transform2D(axis,Vector2.DOWN,HINGE-axis*HINGE.x-Vector2.DOWN*HINGE.y)
	_driver.visible = progress >= .855
	if role != _driver_role:
		_driver_role = role
		_driver.queue_redraw()

func door_hit(local: Vector2) -> bool:
	if not _door.visible: return false
	var point := _door.transform.affine_inverse()*(_chassis.transform.affine_inverse()*local)
	return (Geometry2D.is_point_in_polygon(point,_points(PANEL)) or
		(Geometry2D.is_point_in_polygon(point,_points(SASH)) and _pane(point) != 1))

func _paint_cab() -> void:
	_cab.draw_colored_polygon(_points(PANEL),Color("080921"))
	_cab.draw_colored_polygon(_points(PANES[1]),Color("100f2c"))
	_cab.draw_colored_polygon(_points([188,-96,197,-97,196,-48,164,-46,165,-57,182,-61]),Color("333052"))
	_cab.draw_line(Vector2(164,-57),Vector2(182,-61),Color("ac6266"),1.5,true)
	_cab.draw_line(Vector2(153,-25),Vector2(197,-27),Color("ffc879"),2.,true)
	_cab.draw_texture_rect(_halo,Rect2(136,-51,80,44),false,Color("fa7f365a"))

func _paint_door() -> void:
	_door.draw_colored_polygon(_points(PANEL),Color("11112d")*paint)
	_door.draw_colored_polygon(_points([131,-82,199,-85,199,-66,142,-62]),Color("383668")*paint)
	_door.draw_colored_polygon(_points([137,-71,198,-80,198,-72,144,-68]),Color("5f5484")*paint)
	_door.draw_line(Vector2(152,-25),Vector2(198,-28),Color("ef925d"),2.4,true)
	_door.draw_line(Vector2(130,-82),Vector2(198,-84),Color("ffda98"),2.5,true)
	_door.draw_line(Vector2(177,-69),Vector2(191,-70),Color("ffdd95"),3.,true)
	_door.draw_line(Vector2(177,-67),Vector2(191,-68),Color("18122f"),1.6,true)
	var trim := _points([129,-82,152,-119,197,-119,198,-26])
	_door.draw_polyline(trim,Color("0e0b28"),6.,true)
	_door.draw_polyline(trim,Color("bc7581"),2.,true)
	_door.draw_line(trim[0],trim[1],Color("ffe899"),3.6,true)
	_scars(_door,_door_marks)

func headlight_power() -> float:
	return .5 * (float(_lamps[0].visible) + float(_lamps[1].visible))

func headlight_lit(index: int) -> bool:
	return _lamps[index].visible


## Only the large masses survive in broken water. Keep the low-frequency
## shapes locked to the same suspension and tyre compression as the car.
func draw_reflection(canvas: Node2D, surface: Transform2D) -> void:
	canvas.draw_set_transform_matrix(surface * _chassis.transform * _paintwork.transform)
	canvas.draw_texture_rect(BODY, _paintwork.get_rect(), false, paint)
	for i in _axles.size():
		var wheel := surface * _axles[i].transform
		canvas.draw_set_transform_matrix(wheel * _tires[i].transform)
		canvas.draw_texture_rect(TIRE, _tires[i].get_rect(), false)
		canvas.draw_set_transform_matrix(wheel)
		canvas.draw_texture_rect(RIM, Rect2(-11., -15., 26., 30.), false)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


func _set_lights() -> void:
	for i in _lamps.size():
		_lamps[i].visible = headlights and not _out[i]
		_rays[i].visible = _lamps[i].visible

func update_scene(time: float, speed: float) -> void:
	var dt := maxf(0.,time-_clock)
	_clock = time
	_spin = fposmod(_spin+speed*dt/24.,TAU)
	_plume_speed = lerpf(_plume_speed,absf(speed),1.-exp(-dt*5.8))
	_lean += clampf(speed-_last_speed,-300.,300.)*.000066
	_last_speed = speed
	_lean *= exp(-5.2*dt)
	_wobble *= exp(-4.4*dt)
	_suspension(dt,speed)
	if _lamps.is_empty(): return
	# A faint uneven voltage ripple in the headlamps. Broken lamps never
	# reappear during these lighting changes.
	var intensity := .954 + .021*sin(5.1*time) + .015*sin(9.8*time)
	for i in 2:
		_lamps[i].modulate.a = intensity
		_rays[i].modulate.a = intensity*.85
	_taillight.modulate.a = .64 if speed==0. and not disabled else .26
	_exhaust.queue_redraw()

func _suspension(dt: float, speed: float) -> void:
	for i in _axles.size():
		var squash := move_toward(_flatten[i],8. if _flat[i] else 0.,dt*46.)
		_flatten[i] = squash
		_axles[i].position = AXLES[i]+Vector2.DOWN*squash
		_tires[i].scale = Vector2(54.+squash*.35,50.*(1.-squash/24.))/TIRE.get_size()
		_spokes[i].rotation = _spin
	var road := clampf(absf(speed)/214.,0.,1.)
	var lift := road*(sin(_clock*16.)*.54 + sin(_clock*10.)*.93)
	lift += _wobble*sin(_clock*24.)
	if engine_running and not disabled:
		lift += .16*sin(_clock*12.)
	var angle := atan2(_flatten.y-_flatten.x,166.) - _lean
	var centre: Vector2 = (AXLES[0]+AXLES[1])*.5
	_chassis.rotation = angle
	_chassis.position = centre - centre.rotated(angle) + Vector2.DOWN*(lift+.5*(_flatten.x+_flatten.y))

static func _points(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0,a.size(),2): out.append(Vector2(a[i],a[i+1]))
	return out

static func _nearest(p: Vector2, pair: Array) -> int:
	return 0 if p.distance_squared_to(pair[0]) < p.distance_squared_to(pair[1]) else 1

static func _pane(p: Vector2) -> int:
	for i in PANES.size():
		if Geometry2D.is_point_in_polygon(p,_points(PANES[i])): return i
	return -1

func hit(p: Vector2) -> String:
	if door_hit(p): return "metal"
	var local := _chassis.transform.affine_inverse()*p
	var i := _nearest(p,AXLES)
	var tyre := (p - Vector2(AXLES[i]) - Vector2.DOWN*_flatten[i])/Vector2(25.,26.-_flatten[i])
	if tyre.length_squared()<=1.: return "wheel"
	if not Geometry2D.is_point_in_polygon(local,_points(SHELL)): return ""
	if local.distance_to(LIGHTS[_nearest(local,LIGHTS)])<=13.: return "lamp"
	if _pane(local)>=0: return "glass"
	if Geometry2D.is_point_in_polygon(local,_points(BONNET)): return "engine"
	return "metal"

func damage(p: Vector2, part: String) -> void:
	var q := _chassis.transform.affine_inverse()*p
	var was_disabled := disabled
	match part:
		"wheel":
			_flat[_nearest(p,AXLES)] = true
			disabled = true
		"engine":
			_vent = Vector2(clampf(q.x,42.,96.),-80.)
			if not _burning: _ignition_time = _clock
			_burning = true
			disabled = true
			_punctures.append(q)
		"lamp":
			_out[_nearest(q,LIGHTS)] = true
			_set_lights()
		"glass":
			var i := _pane(q)
			if i>=0: _shattered[i] = q
		"metal":
			# Store dents in the panel's own space so they follow its hinge.
			var door_local := _door.transform.affine_inverse()*q if _door.visible else q
			if door_hit(p) or (not _door.visible and Geometry2D.is_point_in_polygon(q,_points(PANEL))):
				_door_marks.append(door_local)
				_door.queue_redraw()
			else:
				_punctures.append(q)
		_: return
	_wobble = 2.4 if disabled else .87
	_damage.queue_redraw()
	damaged.emit(part,p)
	if disabled and not was_disabled: immobilized.emit(part)

func _draw() -> void:
	# The tires stay planted while the body heaves over them.
	draw_colored_polygon(_points([14,-14,283,-30,447,4,486,18,254,11,50,-4]),Color("0a0b3687"))
	draw_colored_polygon(_points([14,-10,293,-22,348,-3,291,2,107,3]),Color("050628da"))
	draw_texture_rect(_halo,Rect2(-21,-26,431,47),false,Color("030521e7"))
	for axle in AXLES:
		draw_texture_rect(_halo,Rect2(axle.x-57,-7,104,16),false,Color("030419ff"))

func _paint_driver() -> void:
	_driver.draw_colored_polygon(_points([164,-106,177,-104,175,-94,184,-88,186,-83,154,-82,166,-92,161,-92,159,-102]),Color("090b21"))
	_driver.draw_colored_polygon(_points([157,-85,166,-95,170,-92,161,-84]),Color("e2c6b3"))
	_driver.draw_circle(Vector2(169,-103),8.,Color("090b21"),true,-1.,true)
	_driver.draw_colored_polygon(_points([158,-82,169,-91,175,-88,180,-83]),Color("fff1de"))
	_driver.draw_colored_polygon(_points([164,-88,168,-89,174,-87,177,-83,167,-83]),Color("60435a"))
	_driver.draw_colored_polygon(_points([159,-83,148,-93,145,-92,152,-83]),Color("171630"))
	if _driver_role == "courier":
		_driver.draw_colored_polygon(_points([154,-83,167,-94,177,-91,184,-83]),Color("16566a"))
		_driver.draw_colored_polygon(_points([163,-94,178,-94,186,-90,173,-90,163,-92]),Color("e32338"))
		_driver.draw_colored_polygon(_points([157,-106,160,-112,171,-116,181,-110,178,-105,161,-102]),Color("ffdfa6"))
		_driver.draw_line(Vector2(158,-106),Vector2(175,-114),Color("a56858"),1.7,true)

func _paint_damage() -> void:
	for i in 2:
		for offset in [-5.,5.]:
			var light := Vector2(LIGHTS[i])+Vector2(offset,0.)
			_damage.draw_set_transform(light,0.,Vector2(.64,1.))
			_damage.draw_circle(Vector2.ZERO,8.,Color("945560"),true,-1.,true)
			_damage.draw_circle(Vector2.ZERO,6.8,Color("15152f"),true,-1.,true)
			if _out[i]:
				_damage.draw_colored_polygon(_points([-5,-3,-2,-6,2,-5,3,-3,0,-4,-1,1]),Color("937588"))
	_damage.draw_set_transform(Vector2.ZERO)
	for i in PANES.size():
		if _shattered[i]==Vector2.INF: continue
		var glass := _points(PANES[i])
		var point: Vector2 = _shattered[i]
		_damage.draw_colored_polygon(glass,Color("070a20bd"))
		for j in 4:
			var a := glass[j]
			var b := glass[(j+1)%4]
			var tip := a.lerp(b,.26 if j%2 else .56)
			if absf((tip-a).cross(point-a))<2.: continue
			var shard := PackedVector2Array([a,tip,a.lerp(point,.31)])
			_damage.draw_colored_polygon(shard,Color("525482"))
			var fracture := PackedVector2Array([tip,tip.lerp(point,.31),a.lerp(tip,.74).lerp(point,.55),point])
			_damage.draw_polyline(fracture,Color("abc0df"),.54,true)
			_damage.draw_line(point.lerp(b,.2),point.lerp(b,.44),Color("9091be"),.6,true)
		_damage.draw_circle(point,3.4,Color("0d0b28"),true,-1.,true)
	_scars(_damage,_punctures)
	if not _door.visible: _scars(_damage,_door_marks)

func _scars(panel: Node2D, marks: PackedVector2Array) -> void:
	for p in marks:
		panel.draw_set_transform(p,cos(p.x)*1.65)
		panel.draw_colored_polygon(_points([-6,5,-2,-1,-1,-7,2,-3,6,-2,2,1,2,7,-1,3]),Color("65567a"))
		panel.draw_arc(Vector2(.4,.7),3.9,.13,2.65,9,Color("f8b879"),1.25,true)
		panel.draw_circle(Vector2.ZERO,3.45,Color("050720"),true,-1.,true)
	panel.draw_set_transform(Vector2.ZERO)

func _paint_plumes() -> void:
	if engine_running and not disabled:
		var tailpipe := _chassis.transform*Vector2(346,-25)
		for i in 5:
			var u := fposmod(_clock*.66+i*.2,1.)
			var drift := Vector2((88.+_plume_speed*.22)*u,-26.*u*u+5.*sin(i*7.+4.*u)*u)
			var size := Vector2(44.,28.)*(.24+u)
			_exhaust.draw_texture_rect(_halo,Rect2(tailpipe+drift-size*.5,size),false,Color(.63,.65,.99,.2*(1.-u)))
	if not _burning: return
	var base := _chassis.transform*_vent
	_exhaust.draw_texture_rect(_halo,Rect2(base-Vector2(38,17),Vector2(76,34)),false,Color(1.,.34,.12,.64+.17*sin(19.*_clock)))
	var progress := (_clock-_ignition_time)*.55
	for i in 12:
		var u := fposmod(progress-i/12.,1.)
		if u>progress: continue
		var point := base+Vector2(42.*u+u*14.*sin(i+u*5.),-132.*u)
		var radius := Vector2.ONE*(12.+37.*u)
		var opacity := 1.-smoothstep(.1,1.,u)
		_exhaust.draw_texture_rect(_halo,Rect2(point-radius,radius*2.),false,Color(.044,.045,.16,.89*opacity))
		_exhaust.draw_texture_rect(_halo,Rect2(point-radius*1.21,radius*1.7),false,Color(.3,.28,.55,.36*opacity))
