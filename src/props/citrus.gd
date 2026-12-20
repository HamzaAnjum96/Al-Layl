extends "res://src/ink.gd"
## One entry per orange, in paint order. Packed centres, radius and leaf
## travel with the sling until it opens. All subsequent motion is on the quay.
const PACK := [
	Vector4(-6,-33,10,1), Vector4(12,-30,9,0), Vector4(-24,-26,10,1),
	Vector4(28,-26,10,1), Vector4(-38,-21,9,0), Vector4(-18,-18,10,0),
	Vector4(0,-22,11,1), Vector4(21,-18,10,0), Vector4(40,-20,9,0)
]
const GRAVITY := 1296.
const ROAD := [9., -10., -8., 8., 3., 12., -4., -5., 1.]
const THROW := [-23., 39., -64., 78., -111., -53., 5., 60., 121.]
const DRAG := .57
var age := 0.
var _missing := 0
var _start := PackedVector2Array()
var _flight := PackedFloat32Array()
var _launch := PackedVector2Array()
var _lane := PackedFloat32Array()
var _bounce := PackedFloat32Array()
var _size := 1.
var _direct := false
var _origin := Vector2.ZERO
var _turn := 0.
var _drift := Vector2.ZERO
var wet := false


func reset() -> void:
	hide()
	age = 0.
	_missing = 0
	_start.clear()
	_flight.clear()
	_launch.clear()
	_lane.clear()
	_bounce.clear()


func release(rig) -> void:
	reset()
	# Cancel the static suspension mount. The impact and moving oranges
	# then share the same coordinate system as the mission's shot picker.
	transform = rig.transform.affine_inverse()
	_origin = rig.at
	_turn = rig.angle
	_drift = rig.speed
	_size = rig.scale.x
	_direct = not rig.rest
	for i in PACK.size():
		var slot: Vector4 = PACK[i]
		var start := _origin + V(slot.x,slot.y).rotated(_turn)*_size
		var lane: float = rig.floor_y + ROAD[i]
		start.y = minf(start.y,lane-slot.z*_size)
		var rise := -46. - 92.*sin(i*6.9)
		if _direct:
			rise += _drift.y
		else:
			rise = -205. - 19.*(i%5)
		var speed := sqrt(rise*rise + 2.*GRAVITY*maxf(0.,lane-start.y-slot.z*_size))
		var flight := (speed-rise)/GRAVITY
		# Each orange retains the basket's horizontal motion, then
		# loses its remaining speed to friction once it first lands.
		var vx: float = _drift.x + THROW[i] / (flight+.5*DRAG)
		_start.append(start)
		_lane.append(lane)
		_flight.append(flight)
		_launch.append(V(vx,rise))
		_bounce.append(speed*(.26+.045*(i%4)))
	show()
	queue_redraw()


func advance(dt: float) -> void:
	if not visible or age >= 2.: return
	age += dt
	queue_redraw()


func point(i: int) -> Vector2:
	var t := minf(age,_flight[i])
	var v := _launch[i]
	var at := _start[i]+v*t+V(0.,.5*GRAVITY*t*t)
	var elapsed := age-_flight[i]
	if elapsed < 0.: return at
	var roll := minf(elapsed,DRAG)
	at.x += v.x*roll*(1.-.5*roll/DRAG)
	at.y = _lane[i] - PACK[i].z*_size
	var speed := _bounce[i]
	for hop in 3:
		var span := 2.*speed/GRAVITY
		if elapsed < span:
			at.y -= elapsed*(speed-.5*GRAVITY*elapsed)
			break
		elapsed -= span
		speed *= .43
	return at


func strike(at: Vector2) -> bool:
	if not visible: return false
	for i in range(PACK.size()-1,-1,-1):
		if _missing & (1<<i): continue
		if at.distance_to(point(i)) <= PACK[i].z*_size+1.:
			_missing |= 1<<i
			queue_redraw()
			return true
	return false


func _draw() -> void:
	if not visible: return
	for i in PACK.size():
		if _missing & (1<<i): continue
		var at := point(i)
		var ground := V(at.x,_lane[i])
		var clearance: float = ground.y-at.y-PACK[i].z*_size
		var contact := 1.-smoothstep(0.,80.,clearance)
		if contact <= 0.: continue
		glow(ground,20.-6.*contact,Color("0c0d29",.88*contact),.31)
		if not wet: continue
		var mirror := ground+V(0.,(ground.y-at.y)*.52)
		glow(mirror,12.,Color("ec6226",.55*contact),.64)
		glass_glint(mirror+V(-1.,2.),8.,Color("ffb94b",.70*contact))
		var splash := (age-_flight[i])/.21
		if splash >= 0. and splash < 1.:
			draw_set_transform(ground,0.,V(1.,.24))
			draw_arc(Vector2.ZERO,9.+21.*splash,.2,PI-.06,14,Color("ffdfac",.67*(1.-splash)),2.,true)
			draw_set_transform(Vector2.ZERO)
			for j in [-1.,1.]:
				var fleck := ground+V(j*(8.+18.*splash),-61.*splash*(1.-splash))
				draw_line(fleck,fleck+V(1.,-2.),Color("c2deff",1.-splash),1.7,true)
	for i in PACK.size():
		if _missing & (1<<i): continue
		var slot: Vector4 = PACK[i]
		var at := point(i)
		var spin := _turn+(at.x-_start[i].x)/(slot.z*_size)
		var crush := .19*maxf(0.,1.-absf(age-_flight[i])/.056)
		draw_set_transform(at,0.,_size*V(1.+crush,1.-crush))
		# Highlights face the lamps while the stem and peel roll.
		dot("541633",0.,0.,slot.z)
		dot("b12c2c",-.5,-.7,slot.z*.91)
		dot("f06823",-1.5,-1.7,slot.z*.75)
		l("ffb343",[-5.,-3.,-2.,-6.],2.)
		dot("fff5aa",-4.,-4.,1.12)
		draw_set_transform(at,spin,Vector2.ONE*_size)
		dot("b13a29",3.,-4.,1.)
		if slot.w > 0.:
			p("173236",[-2.,-8.,3.,-12.,10.,-13.,7.,-8.,2.,-7.])
			p("70a95a",[-2.,-8.,3.,-12.,10.,-13.])
	draw_set_transform(Vector2.ZERO)
	if _direct: _rushes()


func _rushes() -> void:
	# The broken weave separates into opposite arcs while the bottom
	# of the basket drops into the debris left by the load.
	var centre := _origin + _drift*age + V(0.,.5*GRAVITY*age*age)
	if centre.y >= get_parent().floor_y: return
	for side in [-1.,1.]:
		var drift := V(side*(22.+age*92.),-62.*age+44.*age*age)
		draw_set_transform(centre+drift.rotated(_turn),_turn+side*age*4.8,V(side,1.)*_size)
		p("421830",[-18.,-16.,33.,-16.,15.,23.,-15.,28.,-8.,16.,-18.,13.,-12.,6.])
		for row in 5:
			var y := -9.+row*6.
			l("be6235",[-14.,y,28.-row*3.,y],4.)
			l("ffb752",[-14.,y-1.,15.-row*2.,y-1.],1.4)
		for rib in 4:
			var x := -14.+rib*11.
			l("753039",[x,-12.,x*.60,24.],2.)
		l("e89045",[-19.,-15.,32.,-15.],3.5)
	draw_set_transform(Vector2.ZERO)
