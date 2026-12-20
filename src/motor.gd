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
## Set by a stage that paints the haze beyond the nose itself with
## draw_beams, under the cast. The car keeps the glare over the bumper.
var beams_elsewhere := false:
	set(enabled):
		beams_elsewhere = enabled
		for i in _rays.size():
			_crop_ray(i)
@export var paint := Color.WHITE:
	set(tint):
		paint = tint
		if is_instance_valid(_paintwork):
			_paintwork.modulate = tint

const AXLES := [Vector2(116,-24), Vector2(282,-24)]
const LIGHTS := [Vector2(14,-60), Vector2(55,-58)]
# Chassis x of the front face at lamp height, and chassis y of the
# bumper's lower edge. Outside that corner nothing of the car sits in front
# of a beam, so the haze there can pass under a figure.
const NOSE := 3.
const APRON := -39.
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

# A tool scene can be instantiated by the exporter. Keep its hit mask
# with the vehicle so tearing down that preview releases the resource.
var _opaque := BitMap.new()
var disabled := false
var _clock := 0.
var _pier_light := 0.
var _load := 0.
var _spin := 0.
var _last_speed := 0.
var _lean := 0.
var _wobble := 0.
var _flatten := Vector2.ZERO
var _flat := [false, false]
var _out := [false, false]
var _punctures := PackedVector2Array()
var _shattered := [Vector2.INF, Vector2.INF, Vector2.INF]
var _burning := false
var _ignition_time := 0.
var _plume_speed := 0.
var _vent := Vector2.ZERO
var _chassis := Node2D.new()
var _damage := Node2D.new()
var _exhaust := Node2D.new()
var _cab := Node2D.new()
var _paintwork: Sprite2D
var _taillight: Sprite2D
var _axles: Array[Node2D] = []
var _tires: Array[Sprite2D] = []
var _spokes: Array[Sprite2D] = []
var _rays: Array[Sprite2D] = []
var _lamps: Array[Sprite2D] = []
const AURA := preload("res://src/lighting/aura.png")
const HEAD_GLOW := preload("res://src/lighting/lantern.png")

func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	# A child CanvasItem keeps its display list until its geometry changes.
	# Bouncing on the suspension only updates one parent transform.
	_add_part(self, _chassis, "Suspension")
	_paintwork = _sprite(_chassis, "Body", BODY, Vector2(178.5,-69), Vector2(365,130))
	_paintwork.modulate = paint
	_paintwork.material = ShaderMaterial.new()
	_paintwork.material.shader = preload("res://src/vehicle/lacquer.gdshader")
	_add_part(_chassis, _cab, "Interior")
	_cab.draw.connect(_paint_cab)
	_add_part(_chassis, _damage, "Damage")
	_damage.draw.connect(_paint_damage)
	for i in 2:
		var at: Vector2 = LIGHTS[i]
		_rays.append(_sprite(_chassis, "Beam%d"%i, BEAM, at + Vector2(-141,40), Vector2(284,122)))
		var lens := _sprite(_chassis, "Light%d"%i, HEADLAMP, at, Vector2(96,72))
		_lamps.append(lens)
		# Inherit each lens's visibility and voltage ripple. Unlike the painted
		# chassis this warm scatter disappears with just that lamp.
		var haze := _sprite(lens, "Halo", HEAD_GLOW, Vector2.ZERO, Vector2(158,106)/lens.scale)
		haze.show_behind_parent = true
		haze.modulate.a = .52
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
	_taillight = _sprite(_chassis, "Brake", AURA, Vector2(346,-69), Vector2(66,54))
	_taillight.modulate = Color("ff462375")
	_add_part(self, _exhaust, "Plumes")
	_exhaust.draw.connect(_paint_plumes)
	# Retain seat backs, pillars and trim through every reset.
	_opaque.create_from_image_alpha(BODY.get_image(), .9)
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
	_shattered.fill(Vector2.INF)
	_clock = 0.
	_spin = 0.
	board(0.)
	_set_lights()
	_damage.queue_redraw()
	_exhaust.queue_redraw()
	_suspension(0.,0.)

## The far door is hidden behind the cabin. Only its courtesy light
## shows through the glass. The visible door, sill and handle stay shut.
func board(progress: float) -> void:
	# The suspension takes the weight as the carrier sits.
	_load = smoothstep(.46,.83,progress)
	var light := smoothstep(.21,.48,progress)*(1.-smoothstep(.79,1.,progress))
	_cab.visible = light > .001
	_cab.modulate.a = light

func _paint_cab() -> void:
	_cab.draw_colored_polygon(_points(PANES[1]),Color("ff9a361c"))
	_cab.draw_colored_polygon(_points(PANES[2]),Color("fb743511"))
	_cab.draw_colored_polygon(_points([152,-116,194,-117,194,-115,158,-113]),Color("ffd48d"))
	_cab.draw_line(Vector2(166,-117),Vector2(180,-117),Color("fff9ca"),2.,true)
	_cab.draw_texture_rect(AURA,Rect2(140,-132,72,46),false,Color("ffab4855"))
	_cab.draw_line(Vector2(146,-82),Vector2(194,-84),Color("ffe698"),1.25,true)

func reflect_lamp(at: Vector2, intensity: float) -> void:
	var local := (transform * _chassis.transform).affine_inverse() * at
	var factor := smoothstep(100.,300.,-local.y)
	_pier_light = intensity * factor * (1. - smoothstep(85., 335., absf(local.x - 48.)))
	_paintwork.material.set_shader_parameter("pier",Vector2(local.x + 174.,intensity*factor))

## Rear limit of the body artwork, including the bumper's paint margin.
func rear_edge() -> float:
	return (transform * _chassis.transform * Vector2(361.,-35.)).x

func headlight_power() -> float:
	return .5 * (float(_lamps[0].visible) + float(_lamps[1].visible))

# Stage position includes the pitch as a tyre goes flat and the body
# settling on the suspension. Each lens lights the road independently.
func headlight_at(index: int) -> Vector2:
	return transform * _chassis.transform * LIGHTS[index]


func headlight_lit(index: int) -> bool:
	return _lamps[index].visible


## Lens position, current output and the body's signed scale for each lamp.
## Output stays zero for a dark lens. A negative scale means the car faces
## left, so its beams reach toward smaller x.
func headlight_beam(index: int) -> Vector4:
	var at := headlight_at(index)
	var power := _rays[index].modulate.a if _lamps[index].visible else 0.
	var body := transform * _chassis.transform
	return Vector4(at.x, at.y, power, -body.x.x)


## Paint the haze of each lit lamp beyond the nose onto another canvas, in
## the same place as the car's own beam sprites. A stage that sets
## beams_elsewhere draws it under the cast, so a figure standing in the light
## keeps a solid profile.
func draw_beams(canvas: CanvasItem) -> void:
	var to_canvas := canvas.get_global_transform().affine_inverse() * _chassis.get_global_transform()
	for i in _rays.size():
		if not _lamps[i].visible:
			continue
		var tint := _rays[i].modulate
		var glare := _glare(i)
		canvas.draw_set_transform_matrix(to_canvas * Transform2D(0., LIGHTS[i]))
		# Everything ahead of the nose, then the strip below the bumper.
		canvas.draw_texture_rect_region(
			BEAM, Rect2(-283., -21., glare.position.x + 283., 122.),
			Rect2(Vector2.ZERO, _texels(Vector2(glare.position.x + 283., 122.))), tint
		)
		var below := Rect2(glare.position.x, glare.end.y, glare.size.x, 101. - glare.end.y)
		canvas.draw_texture_rect_region(
			BEAM, below, Rect2(_texels(below.position + Vector2(283., 21.)), _texels(below.size)), tint
		)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


# Part of a beam that the car body covers, in units around its lens: from
# the nose to the end of the artwork, and from the top down to the apron.
func _glare(index: int) -> Rect2:
	var lens: Vector2 = LIGHTS[index]
	return Rect2(NOSE - lens.x, -21., lens.x - NOSE + 1., APRON - lens.y + 21.)


# Beam artwork units to texture pixels. The SVG is imported above 1:1.
func _texels(units: Vector2) -> Vector2:
	return units * BEAM.get_size() / Vector2(284., 122.)


# With the haze painted elsewhere, a beam sprite keeps only the corner the
# car body covers. The lens stays at the same point.
func _crop_ray(index: int) -> void:
	var ray := _rays[index]
	ray.region_enabled = beams_elsewhere
	ray.region_filter_clip_enabled = beams_elsewhere
	ray.centered = not beams_elsewhere
	if beams_elsewhere:
		var glare := _glare(index)
		ray.region_rect = Rect2(_texels(glare.position + Vector2(283., 21.)), _texels(glare.size))
		ray.offset = _texels(glare.position)
		ray.position = LIGHTS[index]
	else:
		ray.offset = Vector2.ZERO
		ray.position = LIGHTS[index] + Vector2(-141, 40)


## Only the large masses survive in broken water. Keep the low-frequency
## shapes locked to the same suspension and tyre compression as the car.
func draw_reflection(canvas: Node2D, surface: Transform2D) -> void:
	canvas.draw_set_transform_matrix(surface * _chassis.transform * _paintwork.transform)
	var warmth := clampf(_pier_light + .35 * headlight_power(), 0., 1.)
	var tint := Color(.55, .67, 1.).lerp(Color.WHITE, warmth)
	canvas.draw_texture_rect(BODY, _paintwork.get_rect(), false, paint * tint)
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
	if _lamps.size() == 2:
		_paintwork.material.set_shader_parameter(
			"lenses", Vector2(float(_lamps[0].visible), float(_lamps[1].visible))
		)

func update_scene(time: float, speed: float) -> void:
	var dt := maxf(0.,time-_clock)
	_clock = time
	_spin = fposmod(_spin+speed*dt/(24.*scale.x),TAU)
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
	lift += _wobble*sin(_clock*24.) + 1.5*_load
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

func covers(p: Vector2) -> bool:
	if p.x < -8. or p.x > 367. or p.y < -146. or p.y > 4.: return false
	if _on_tire(p): return true
	var local := (_chassis.transform * _paintwork.transform).affine_inverse() * p
	var rect := _paintwork.get_rect()
	return rect.has_point(local) and _opaque.get_bitv(Vector2i(local - rect.position))

func _on_tire(p: Vector2) -> bool:
	var i := _nearest(p,AXLES)
	var tyre := (p - Vector2(AXLES[i]) - Vector2.DOWN*_flatten[i])/Vector2(25.,26.-_flatten[i])
	return tyre.length_squared() <= 1.

func hit(p: Vector2) -> String:
	# This also runs under the reticle. Reject distant probes before
	# constructing the individual panel contours.
	if p.x < -8. or p.x > 367. or p.y < -146. or p.y > 4.: return ""
	var local := _chassis.transform.affine_inverse()*p
	if _on_tire(p): return "wheel"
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
	draw_texture_rect(AURA,Rect2(-21,-26,431,47),false,Color("030521e7"))
	for axle in AXLES:
		draw_texture_rect(AURA,Rect2(axle.x-57,-7,104,16),false,Color("030419ff"))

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
		_damage.draw_colored_polygon(glass,Color("070a2053"))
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
			_exhaust.draw_texture_rect(AURA,Rect2(tailpipe+drift-size*.5,size),false,Color(.63,.65,.99,.2*(1.-u)))
	if not _burning: return
	var base := _chassis.transform*_vent
	_exhaust.draw_texture_rect(AURA,Rect2(base-Vector2(38,17),Vector2(76,34)),false,Color(1.,.34,.12,.64+.17*sin(19.*_clock)))
	var progress := (_clock-_ignition_time)*.55
	for i in 12:
		var u := fposmod(progress-i/12.,1.)
		if u>progress: continue
		var point := base+Vector2(42.*u+u*14.*sin(i+u*5.),-132.*u)
		var radius := Vector2.ONE*(12.+37.*u)
		var opacity := 1.-smoothstep(.1,1.,u)
		_exhaust.draw_texture_rect(AURA,Rect2(point-radius,radius*2.),false,Color(.044,.045,.16,.89*opacity))
		_exhaust.draw_texture_rect(AURA,Rect2(point-radius*1.21,radius*1.7),false,Color(.3,.28,.55,.36*opacity))
