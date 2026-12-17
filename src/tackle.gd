@tool
extends "res://src/ink.gd"
## Props are placed as scene instances in wharf.tscn. Hanging loads own
## their physics and art; the wharf relays impact events to the mission.
const Projections = preload("res://src/props/lantern.gd")
const Load = preload("res://src/props/load.gd")
const Pot = preload("res://src/props/pot.gd")
const Pane = preload("res://src/props/pane.gd")
signal landed(where:Vector2,kind:String)
signal spilled(at:Vector2)
@export_node_path("Node2D") var lit_archway: NodePath
@onready var architecture = get_node_or_null(lit_archway)
@onready var market_lamp = get_node_or_null("MarketLight")
@onready var gate_lamp = get_node_or_null("GateLight")
var light_layer:Projections
var power := Vector2.ONE
var loads:Array = []
var jars:Array = []
var panes:Array = []
var marks:Array[Dictionary] = []
var broken_windows := {}
var clock := 0.
var gate_blocked := false
var obstruction := 0.
var falling := false
var spill_origin := Vector2.ZERO
var spill_age := -1.

func _ready() -> void:
	if Engine.is_editor_hint():return
	for prop in get_children():
		if prop is Load:
			loads.append(prop)
			prop.landed.connect(_landed)
		elif prop is Pot:jars.append(prop)
		elif prop is Pane:panes.append(prop)
	light_layer = Projections.new()
	light_layer.name = "Projections"
	add_child(light_layer)
	move_child(light_layer,0)
	light_layer.setup(loads,panes,jars)
	reset()

func reset() -> void:
	gate_blocked = false
	falling = false
	clock = 0.
	power = Vector2.ONE
	obstruction = 0.
	if architecture:
		_light_props()
		architecture.set_obstruction(0.)
	marks.clear()
	broken_windows.clear()
	spill_origin = Vector2.ZERO
	spill_age = -1.
	for group in [loads,jars,panes]:
		for prop in group:prop.reset()
	light_layer.update(0.)
	queue_redraw()

func unsettled() -> bool:
	for load_item in loads:
		if load_item.visible and (load_item.cut or load_item.smashed) and not load_item.rest:
			return true
	return false

func spill(at:Vector2) -> void:
	spill_origin = at
	spill_age = 0.
	spilled.emit(at)
	queue_redraw()

func _landed(at:Vector2,kind:String) -> void:
	if kind=="crate":
		gate_blocked = true
		falling = false
	if kind=="fruit":spill(at)
	landed.emit(at,kind)

func update_scene(dt:float,t:float) -> void:
	clock = t
	for item in loads:
		var falling_crate: bool = item.kind=="cargo" and item.cut and not item.rest
		item.update_scene(dt,t)
		if falling_crate and architecture:
			var clearance: float = item.floor_y-item.at.y
			obstruction = 1.-smoothstep(0.,109.,clearance)
			architecture.set_obstruction(obstruction)
	light_layer.update(t)
	if architecture and market_lamp and gate_lamp:
		var target := Vector2(0. if market_lamp.smashed else 1.,0. if gate_lamp.smashed else 1.)
		if power!=target:
			power = power.move_toward(target,dt*4.2)
			_light_props()
	if spill_age>=0. and spill_age<1.7:
		spill_age += dt
		queue_redraw()

func _light_props() -> void:
	architecture.set_power(power.x,power.y)
	# The same illumination reaches nearby scenery in proportion to the
	# distance along the quay between the two fixtures.
	if not market_lamp or not gate_lamp:return
	for prop in loads+jars:
		if prop==market_lamp or prop==gate_lamp:continue
		var side := smoothstep(market_lamp.position.x,gate_lamp.position.x,prop.position.x)
		var strength := lerpf(power.x,power.y,side)
		var influence := smoothstep(market_lamp.position.x-240.,market_lamp.position.x,prop.position.x)
		prop.modulate = Color.WHITE.lerp(Color("856cbe"),influence*(1.-strength))

func strike(at:Vector2) -> String:
	for obj in loads:
		if not obj.visible: continue
		var hit:String = obj.strike(at)
		if hit=="":continue
		if hit=="rope" and obj.kind=="cargo":falling = true
		if hit=="lamp":light_layer.update(clock)
		return hit
	for jar in jars:
		if jar.visible and jar.strike(at)!="":
			light_layer.update(clock)
			return "pot"
	for i in panes.size():
		if panes[i].visible and panes[i].strike(at)!="":
			broken_windows[i] = true
			light_layer.update(clock)
			return "glass"
	return ""

func scar(at:Vector2,kind:String) -> void:
	marks.append({"at":at,"kind":kind})
	queue_redraw()

func _draw() -> void:
	for m in marks:
		draw_circle(m.at,5.,Color("a18c9f"))
		draw_circle(m.at+V(1,-1),4.,Color("0d1035"))
		for i in 3:
			var ray := Vector2.UP.rotated(2.23*i+m.at.x)
			draw_line(m.at+ray*4.,m.at+ray*(11.-i*2.),Color("151636"),1.4,true)
	if spill_age<0.:return
	# Each orange bounces to a different stop, then stays on the quay.
	for i in 12:
		var t := maxf(0.,spill_age-.021*(i%4))
		var u := 1.-pow(1.-minf(1.,t/(.72+.07*(i%7))),2.)
		var offset := V(14.*(i-5.5),sin(i*8.)*15.)*u
		var height := (34.+8.*(i%4))*absf(sin(t*(9.+i%3)))*pow(1.-clampf(t/.89,0.,1.),2.)
		var ground := spill_origin+offset
		glow(ground,16,"1a1233db",.3)
		draw_set_transform(ground-V(0,height+6),u*(i-5)*1.5)
		dot("9e352b",0,0,8)
		dot("ff872e",-1,-1,6.8)
		dot("ffdd72",-3,-4,1.9)
		p("385255",[-3,-7,1,-12,6,-12,3,-8])
		draw_set_transform(Vector2.ZERO)
