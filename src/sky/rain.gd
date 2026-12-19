@tool
extends "res://src/ink.gd"
## All motion uses mission time. Pause, seeking and replay leave no live timers.
## The falling banks are one batched mesh. Only a handful of close splashes
## and the banks of low mist need fresh drawing commands.

## Extra horizontal coverage is symmetric. Keep the light lookup and
## impacts in the original world coordinates so no source moves on resize.
const APRON := 352.
const Breeze := preload("res://src/air/breeze.gd")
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
		_redraw_impacts()
@export var far_edge := Vector2(1560,693):
	set(v):
		far_edge = v
		_redraw_impacts()
@export_range(0.,92.) var depth := 31.:
	set(v):
		depth = v
		_redraw_impacts()
@export_range(0,42) var ripples := 27:
	set(v):
		ripples = v
		_redraw_impacts()
@export var mist_centers := PackedVector2Array([Vector2(319,513), Vector2(653,297), Vector2(842,514)]):
	set(v):
		mist_centers = v
		queue_redraw()

# Keep the bank usable as an unlit standalone effect in the scene editor.
@export_group("Light catches")
@export_node_path("Node2D") var wharf := ^"../Rigging/Wharf"
@export_node_path("Marker2D") var gate := ^"../Company/People/Gate"
@export_node_path("Node2D") var sedan := ^"../Transport/Sedan"
@export_node_path("Node2D") var company := ^"../Company/People"
@onready var _car = get_node_or_null(sedan)
@onready var _suspension = _car.get_node_or_null("Suspension") if _car else null
@onready var _crowd = get_node_or_null(company)
@onready var _quay = get_node_or_null(wharf)
@onready var _gate = get_node_or_null(gate)
# Lamp centres, reciprocal range, power. The last slot is the open arch.
var _pools := PackedVector4Array([Vector4.ZERO,Vector4.ZERO,Vector4.ZERO,Vector4.ZERO])
@onready var bank:MeshInstance2D = $Streaks
@onready var _ground = $Impacts
# Every heel splash records its original wet-stone contact. Keeping it in
# stage coordinates lets the runner carry on without dragging the ripple.
var _steps := PackedVector4Array()
var _support := PackedByteArray()
var _clock := 0.
@onready var _harbor = get_node_or_null("../Waterfront/Harbor")
var _moon := Vector2(420.,177.)
var _light_map
var _drift := Vector2.ZERO
var _ramen := -1.
var _lenses := PackedVector4Array([Vector4.ZERO, Vector4.ZERO])


var _shop := Vector4.ZERO
var _ceiling := Vector3.ZERO
var _stairs := Vector4.ZERO


# Both vehicle lenses move in the same coordinate system as the rain.
# A broken lens still has a position, but contributes no light.
func headlamps(a: Vector2, b: Vector2, direction: float, energy: Vector2) -> void:
	_lenses[0] = Vector4(a.x, a.y, direction, energy.x)
	_lenses[1] = Vector4(b.x, b.y, direction, energy.y)
	bank.material.set_shader_parameter("lenses", _lenses)


func neon(
	ramen: float, lamp: Vector4, shop: Vector4, ceiling: Vector3, stairs: Vector4, blade: float
) -> void:
	# The road in Tokyo sits over the backdrop. Let the rings draw over
	# that plane, then keep them below the foreground footfalls.
	if _ramen < 0.:
		_ground.z_index = 0
	_ramen = ramen
	_shop = shop
	_ceiling = ceiling
	_stairs = stairs
	bank.material.set_shader_parameter("practicals", shop)
	bank.material.set_shader_parameter("counter", ceiling)
	bank.material.set_shader_parameter("stair_lights", stairs)
	bank.material.set_shader_parameter("neon_blade", blade)
	_pools[0] = lamp
	bank.material.set_shader_parameter("pools",_pools)
	bank.material.set_shader_parameter("ramen", ramen)
	var bleed := clampf((get_viewport_rect().size.y - extent.y)*.5,0.,350.)
	bank.material.set_shader_parameter("sky_bleed",bleed)


func _pool_ink(at:Vector2) -> Color:
	var color := Color("7292e2")
	# The red sign, counter tubes, pair of lanterns and vending machines
	# are independent. Only their footprints on the wet ground overlap.
	var x := at.x
	var warm := .58 * _stairs.z * (1. - smoothstep(10., 120., absf(x - 679.)))
	warm += .46 * _stairs.w * (1. - smoothstep(10., 104., absf(x - 813.)))
	for i in 3:
		warm += .68 * _ceiling[i] * (1. - smoothstep(31., 127., absf(x - 1018. - 120.*i)))
	var red := .75 * _ramen * (1. - smoothstep(12., 87., absf(x - 876.)))
	var blue := 0.
	for i in 2:
		red += .69 * _shop[i] * (1. - smoothstep(12., 99., absf(x - 965. - 365.*i)))
		blue += .85 * _shop[2 + i] * (1. - smoothstep(19., 101., absf(x - 1411. - 66.*i)))
	if x < 535.:
		# Ripples stay in road coordinates as the service passes.
		for light in _lenses:
			var spread := (x - light.x) * light.z
			var gain := 1. - smoothstep(9., 46., absf(spread))
			warm += .71 * light.w * gain * (1. - smoothstep(479., 534., x))
	var gold := 1. - smoothstep(19., 119., absf(x - _pools[0].x))
	color = color.lerp(Color("ffb171"), minf(1., warm))
	color = color.lerp(Color("ff8757"), minf(1., red))
	color = color.lerp(Color("ffc686"), _pools[0].w * gold)
	return color.lerp(Color("59dbff"), minf(1., blue))


func _ready() -> void:
	_ground.draw.connect(_impacts)
	_build()

func _redraw_impacts() -> void:
	if is_instance_valid(_ground):_ground.queue_redraw()

func begin_round() -> void:
	_steps.clear()
	_support.clear()
	_clock = 0.
	_ground.queue_redraw()

func _build() -> void:
	if not is_instance_valid(bank):return
	var sheet := ArrayMesh.new()
	if drops:
		var positions := PackedVector2Array()
		var uv := PackedVector2Array()
		var indices := PackedInt32Array()
		var rng := RandomNumberGenerator.new()
		rng.seed = 4731
		var spread := extent.x + 174. + 2.*APRON
		var density := ceili(drops * spread / (extent.x + 174.))
		for i in density:
			var origin := V(rng.randf()*spread,rng.randf()*extent.y)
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
		sheet.custom_aabb = AABB(Vector3(-95.-APRON,-95,-1),Vector3(extent.x+190.+2.*APRON,extent.y+190,2))
	bank.mesh = sheet
	bank.visible = drops>0
	_refresh()

func _refresh() -> void:
	if not is_instance_valid(bank):return
	var m := bank.material as ShaderMaterial
	m.set_shader_parameter("extent",extent)
	m.set_shader_parameter("apron",APRON)
	m.set_shader_parameter("ink",tint)
	m.set_shader_parameter("speed",speed)
	m.set_shader_parameter("breeze",wind)
	m.set_shader_parameter("strength",intensity)
	_redraw_impacts()
	queue_redraw()

func _light_pools() -> void:
	# Bounce is created by the stage after this child's _ready. Bind its
	# texture once, without copying its pixels or rebuilding the material.
	if not _light_map:
		var bounce := get_node_or_null("../Bounce")
		if bounce and "light_map" in bounce and bounce.light_map:
			_light_map = bounce.light_map
			bank.material.set_shader_parameter("stage_glow",_light_map.texture)
	if _harbor and _harbor.stars:
		_moon = _harbor.moon + _harbor.stars.position
		bank.material.set_shader_parameter("crescent",_moon)
	if _suspension:
		var lenses := Vector2(float(_car.headlight_lit(0)), float(_car.headlight_lit(1)))
		headlamps(_car.headlight_at(0), _car.headlight_at(1), -1., lenses * (.57 if _car.visible else 0.))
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
		var power := 0.
		for fixture in [_quay.market_lamp, _quay.gate_lamp]:
			if fixture and fixture.visible and not fixture.smashed:
				power += .5*(1.-_quay.obstruction)
		_pools[3] = Vector4(_gate.position.x,_gate.position.y-93.,1./203.,power*.73)
	bank.material.set_shader_parameter("pools",_pools)

func render_world(clock:float,drift:Vector2) -> void:
	# An impact can change a light before the next clock tick.
	_light_pools()
	_footfalls(clock)
	_clock = clock
	_drift = drift
	var m := bank.material as ShaderMaterial
	m.set_shader_parameter("clock",clock)
	m.set_shader_parameter("parallax",drift*Vector2(19.,7.))
	_ground.queue_redraw()
	queue_redraw()

func _footfalls(clock:float) -> void:
	if not _crowd:return
	var restart:bool = _support.size() != _crowd.actors.size() or clock < _clock or clock - _clock > .21
	if restart:
		_support.resize(_crowd.actors.size())
		_steps.clear()
	while not _steps.is_empty() and clock - _steps[0].z >= .39:
		_steps.remove_at(0)
	for i in _crowd.actors.size():
		var actor = _crowd.actors[i]
		# The rig plants foot one at the start of the cycle, zero at halfway.
		var foot := 1 - floori(actor.stride*2.) % 2
		var changed := _support[i] != foot
		_support[i] = foot
		if restart or not changed or not actor.visible or actor.position.y < 655.:
			continue
		if actor.action not in ["carry","walk","run","sprint"]:
			continue
		var at: Vector2 = actor.transform * actor.rig.sole(foot)
		var power:float = _crowd.outdoors(actor)
		if at.x >= _crowd.floor_limit(actor) or power < .15:
			continue
		var size := 1.36 if actor.action in ["run","sprint"] else .79
		_steps.append(Vector4(at.x,at.y,clock,size*power))

func _draw() -> void:
	if intensity < .001:return
	_haze()
	if _suspension and _car.visible and _car.position.x > -490.:
		_car_spray()

func _impacts() -> void:
	if intensity < .001:return
	# This layer sits under the sedan. A ring cannot appear on a door
	# when a pedestrian passes behind it or the car drives over a puddle.
	for step in _steps:
		_splash(V(step.x,step.y),maxf(0.,_clock-step.z),step.w)
	if _quay:
		_runoff()
	for i in ripples:
		var rate := .64+.094*(i%4)
		var phase := _clock*speed*rate + i*.3984
		var age := (fposmod(phase+.29,1.)-.29)/rate
		if age>.39 or age<-.29:continue
		# Deterministic shifts between passes avoid an obvious repeated pattern.
		var wave := floorf(phase+.29)
		var u := fposmod(float(i)*.61803+wave*.2437,1.)
		var site := wet_edge.lerp(far_edge,u)
		if _ramen >= 0.:
			site.y = 844. + 46.*sin(i*2.7+wave*19.15)
		else:
			site.y += depth*sin(i*2.7+wave*19.15)
			site.y = minf(site.y,776.-site.x*.053)
		_splash(site,age,.79+.22*sin(i*2.34))

func _haze() -> void:
	for i in mist_centers.size():
		var phase := _clock*.39 + i*4.7
		var u := fposmod(-Breeze.drift(_clock)*.119 + float(i)*.619,1.)
		var at := mist_centers[i] + V(148.-296.*u, cos(phase)*9.) + _drift*V(14,4)
		var density := (.083+.03*sin(phase))*intensity*smoothstep(0.,.19,u)*(1.-smoothstep(.81,1.,u))
		if _ramen >= 0.:
			at.y = 838. + sin(phase)*15.
			draw_set_transform(at,0.)
			glow(Vector2.ZERO,345.,Color(_pool_ink(at),density*1.4),.095)
			continue
		draw_set_transform(at,-.049-.016*sin(phase))
		glow(Vector2.ZERO,372.,Color(tint,density),.12)
		glow(V(91.,-14.),281.,Color(tint,density*.54),.078)
	draw_set_transform(Vector2.ZERO)

# Match falling beads to their bank. A disturbed surface still throws
# a wave in shade, but an incoming drop needs light to be seen.
func _drop_light(at: Vector2) -> float:
	var lit := 0.
	if _light_map:
		var c: Color = _light_map.sample(at)
		lit = smoothstep(.055,.35,c.r-.67*c.b)
	var dx := at.x - _moon.x
	var arc := smoothstep(-384.,-210.,dx)*(1.-smoothstep(355.,555.,dx))
	return maxf(lit,arc*(1.-smoothstep(770.,898.,at.x)))


func _spray_color(at:Vector2) -> Color:
	var warm := 0.
	for pool in _pools:
		var delta := (at-V(pool.x,pool.y))*V(1.,.39)*pool.z
		warm += pool.w*(1.-smoothstep(.03,.87,delta.length_squared()))
	if _light_map:
		# The moving spotlight stain and the broken lattice illuminate a
		# heel splash at its real contact, even after the foot moves on.
		var sample: Color = _light_map.sample(at)
		warm = maxf(warm, sample.r - .67 * sample.b)
	return tint.lerp(Color("ffbd5c"),smoothstep(0.,.65,warm))

func _runoff() -> void:
	# Water gathers on low points of the scalloped market canopy, stretches
	# to a bead and drops. The shorter tail follows it under gravity.
	for panel in 5:
		var start := V(789.+37.*panel,470.-8.8*panel)
		var period := 1.16+fposmod(panel*.37,.91)
		var t := fposmod(_clock*speed + panel*.71,period)
		if t > .59:continue
		var ink := _spray_color(start).lerp(Color.WHITE,.32)
		var fraction := smoothstep(.0,.23,t) * (1.-smoothstep(.23,.28,t))
		if fraction > .01:
			var glint := Color(ink,.78*intensity*fraction)
			_ground.draw_line(start-V(7,3),start+V(4,-1),Color(ink,glint.a*.5),1.2,true)
			_ground.draw_line(start,start+V(0,6*fraction),glint,1.5,true)
			_ground.dot(glint,start.x,start.y+5*fraction,1.7*fraction)
		if t < .23:continue
		var fall := t-.23
		var drop := start+V(wind*79.,711.)*fall*fall+V(0.,6.+13.*fall)
		var shade := Color(ink,.78*intensity*(1.-smoothstep(.21,.36,fall))*_drop_light(drop))
		_ground.draw_line(drop-V(wind*.16,1.)*(2.+fall*29.),drop,shade,1.12,true)
		_ground.dot(shade,drop.x,drop.y,1.35)
		if fall > .08:
			_ground.dot(shade,drop.x,drop.y-5.-fall*37.,.96)

func _car_spray() -> void:
	# These three ranges follow the drawn top edges of bonnet, roof and
	# boot in suspension space, including chassis pitch on a flat tyre.
	var pose: Transform2D = _car.transform * _suspension.transform
	var speed_x: float = _car._last_speed
	for i in 13:
		var rate := speed*(1.33+i*.052)
		var phase := _clock*rate + .382*i
		var t := fposmod(phase+.14,1.)-.14
		if t > .26:continue
		var part := fposmod(float(i)*.618+floorf(phase+.14)*.447,1.)
		var x := lerpf(115.,227.,part)
		var y := -129.+6.1*(part-.5)*(part-.5)
		if i%4==1:
			x = lerpf(14.,75.,part)
			y = -78.-8.*part
		elif i%4==2:
			x = lerpf(281.,345.,part)
			y = -87.-2.*part
		var at: Vector2 = pose * V(x,y)
		var color := _spray_color(at).lerp(Color.WHITE,.37)
		if t < 0.:
			# Lead the bonnet by its travel during the remaining fall time.
			var travel := V(wind*482.-speed_x/rate,482.)*t
			var streak := at+travel
			draw_line(streak-V(wind,1.)*9.,streak,Color(color,.56*intensity*smoothstep(-.14,-.03,t)*_drop_light(streak)),1.2,true)
		else:
			var age := t/.26
			var fade := (1.-age)*intensity
			var slip := age*(wind*1.8-speed_x*.014)
			var high := 4.*age*(1.-age)
			draw_line(at-V(8*age,0),at+V(8*age,0),Color(color,.75*fade),1.3,true)
			glow(at,17.,Color(color,.5*fade),.17)
			for side in [-1.,1.]:
				var arc := at+V(slip+side*8.*age,-high*(6.+2.*side))
				draw_line(arc,arc+V(side*1.17,1.91*(2.*age-1.)),Color(color,fade),1.28,true)
	var motion := smoothstep(25.,235.,absf(speed_x))
	if motion < .01:return
	var direction := -signf(speed_x)
	for axle in _car.AXLES:
		var contact:Vector2 = _car.transform * V(axle.x,0.)
		var base := contact+V(direction*15.,0.)
		var shade := _spray_color(base).lerp(Color.WHITE,.29)
		glow(base,58.,Color(shade,motion*.57*intensity),.12)
		# Offset the two fans of backwash. Beads break away from a sheet
		# then follow a shallow arc back down to the road.
		for i in 10:
			var t := fposmod(_clock*(3.48+.31*(i%3))+.383*i+axle.x*.018,1.)
			var span := V(direction*(31.+7.3*i)*motion, -(24.+23.*(i%5))*motion)
			var tip := base+V(t,t*(1.-t))*span
			var start := maxf(0.,t-.073-.027*(i%2))
			var tail := base+V(start,start*(1.-start))*span
			var opacity := motion*smoothstep(0.,.09,t)*(1.-t)*intensity
			draw_line(tail,tip,Color(shade,opacity*.64),1.46,true)
			if i%3==1:dot(Color(shade,opacity),tip.x,tip.y,1.58)

func _splash(at:Vector2,age:float,size:float) -> void:
	var strength := intensity*size
	# Skim the same pools at ankle height. The lamp high on the pier casts
	# a more diffuse patch on the street than the lantern beside the gate.
	var lean := -wind * Breeze.flow(_clock, at.x) / .75
	var lead := at+V(lean,1.)*minf(age,0.)*902.
	var spray := _spray_color(lead)
	if _ramen >= 0.:
		# The main drops already cover the street. Avoid a second
		# foreground pass over pedestrians and reflected lamps.
		if age < 0.:return
		spray = _pool_ink(at)
		strength *= .77
	if age<0.:
		# Drops near the ground and their expanding wavelets share a landing point.
		var visible_amount := smoothstep(-.29,-.17,age)*_drop_light(lead)
		_ground.draw_line(lead-V(lean,1.)*14.,lead,Color(spray,strength*.58*visible_amount),1.34,true)
		return
	var t := age/.39
	var r := lerpf(2.,26.,1.-(1.-t)*(1.-t))*size
	var fade := (1.-t)*(1.-.49*t)*minf(1.,strength)
	# The ellipse is built in local space. The line keeps the same weight at
	# the narrow ends as along the broad arc, even through a 4x scope.
	var front := PackedVector2Array()
	var back := PackedVector2Array()
	for k in 11:
		var unit := Vector2.from_angle(.19+2.75*k/10.)*V(r,r*.21)
		front.append(at+unit)
		back.append(at-unit)
	_ground.draw_polyline(front, Color(spray,fade*.98),1.11,true)
	_ground.draw_polyline(back, Color(spray,fade*.62),1.05,true)
	if t>.09 and size>.87:
		var arc := PackedVector2Array()
		for k in range(2,9):
			arc.append(at + (front[k]-at)*.62)
		_ground.draw_polyline(arc,Color(spray,fade*.62*smoothstep(.09,.22,t)),1.,true)
	if t<.51:
		var hop := t/.51
		var shade := spray.lerp(Color.WHITE,.53)
		var shine := Color(shade,fade*.96)
		var height := -5.5*hop*(1.-hop)*size
		_ground.draw_line(at-V(6.,0.),at+V(5.,0.),shine,1.22,true)
		if t<.24:_ground.glow(at,27.,Color(spray,fade*.76*(1.-t/.24)),.27)
		for side in [-1.,1.]:
			var pos := at+V((side*11.+lean*7.)*hop,height*(7.+side*2.))
			_ground.draw_line(pos,pos+V(side*1.32,-2.+3.3*hop),shine,1.48,true)
