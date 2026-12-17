extends Node2D
## Input, camera and the round state machine. All strikes are resolved in
## plate coordinates. The scope never changes a prop's hit shape.
const MID = Vector2(800,450)
const SIZE = MID*2.
const CAR_START = Vector2(286,687)
const RATE := .62
var stage := Node2D.new()
var harbor := preload("res://src/harbor.gd").new()
var quay := preload("res://src/quay.gd").new()
var tackle := preload("res://src/tackle.gd").new()
var car := preload("res://src/motor.gd").new()
var crowd := preload("res://src/crowd.gd").new()
var fx := preload("res://src/fx.gd").new()
var front := preload("res://src/foreground.gd").new()
var sound := preload("res://src/sound.gd").new()
var hud := preload("res://src/hud.gd").new()
var film := ShaderMaterial.new()
var time := 0.
var aim := MID
var zoom := 1.
var power := 1
var rounds := 3
var paused := false
var muted := false
var result := ""
var finish := 0.
var shake := 0.
var cooldown := 0.
var empty_delay := 0.
var message := ""
var message_time := 0.
var finger := -1
var down := Vector2.ZERO
var before := Vector2.ZERO
var held := ""
var moved := false
var last_impact := Vector2.ZERO
var last_kind := ""
var took_action := false
var solutions:Dictionary = {}

func _ready() -> void:
	add_child(stage)
	for layer in [harbor,quay,tackle,car,crowd,fx]:stage.add_child(layer)
	add_child(front)
	var grade := ColorRect.new()
	grade.size = SIZE
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	film.shader = preload("res://src/film.gdshader")
	grade.material = film
	add_child(grade)
	add_child(sound)
	hud.game = self
	add_child(hud)
	tackle.landed.connect(_land)
	reset()

func reset() -> void:
	time = 0.
	finish = 0.
	result = ""
	paused = false
	rounds = 3
	zoom = 1.
	power = 1
	aim = MID
	shake = 0.
	cooldown = 0.
	empty_delay = 0.
	last_kind = ""
	message_time = 0.
	took_action = false
	clear_input()
	harbor.reset()
	sound.reset()
	fx.reset()
	tackle.reset()
	car.reset()
	car.position = CAR_START
	crowd.reset()
	_process(0.)

func _land(at:Vector2,kind:String) -> void:
	fx.burst(at,kind)
	sound.play("crate" if kind=="crate" else "glass" if kind=="lamp" else "wood",at.x/800.-1.)
	if kind=="crate" and OS.get_name()=="Android":Input.vibrate_handheld(28)

func _outcome(value:String) -> void:
	if not result.is_empty():return
	result = value
	if won():solutions[value] = true
	finish = 0.
	message_time = 0.
	clear_input()
	sound.play("win" if won() else "lose")
	if OS.get_name()=="Android":Input.vibrate_handheld(48)

func won() -> bool:
	return result=="trapped" or result=="paper"

func note(text:String) -> void:
	message = text
	message_time = 1.35

func _resolve(at:Vector2) -> String:
	var who := crowd.target(at)
	if who==5:
		crowd.visible_letter = false
		return "paper"
	if who>=0:
		crowd.injured = who
		return "body"
	if crowd.spear_at(at):return "metal"
	var local := at-car.position
	var part := car.hit(local)
	if part!="":
		car.damage(local,part)
		return "headlight" if part=="lamp" else part
	var prop := tackle.strike(at)
	if prop!="":return prop
	if harbor.boat_hit(at):
		var prior := harbor.cuts.size()
		harbor.strike(at)
		return "sail" if harbor.cuts.size()>prior else "boat"
	if at.x<810. and at.y>502. and at.y<622.:return "water"
	if (at.x<44 and at.y>175.) or Rect2(876,145,639,57).has_point(at) or Rect2(1410,165,63,496).has_point(at):
		tackle.scar(at,"wood")
		return "wood"
	if at.y>618. or (at.x>1040. and at.y>156.) or (at.x>810. and at.y>420.) or at.x>1350.:
		tackle.scar(at,"stone")
		return "stone"
	return "air"

func fire(at:Vector2) -> String:
	if paused or result!="" or cooldown>0. or rounds<=0:return ""
	took_action = true
	rounds -= 1
	shake = 1.
	cooldown = RATE
	empty_delay = .93 if rounds==0 else 0.
	sound.play("shot")
	if OS.get_name()=="Android":Input.vibrate_handheld(23)
	var kind := _resolve(at)
	last_impact = at
	last_kind = kind
	var material := kind
	match kind:
		"wheel","engine":material = "metal"
		"boat","sail","fruit":material = "wood" if kind=="boat" else "rope" if kind=="sail" else "fruit"
		"lamp","headlight":material = "glass"
		"air":material = "air"
	sound.play("wood" if material=="fruit" else material,at.x/800.-1.)
	fx.burst(at,"lamp" if kind=="lamp" else material)
	if crowd.panic<0.:
		sound.chase(true)
		sound.play("alert",.31)
	harbor.alarm()
	crowd.alarm(at)
	match kind:
		"body":_outcome("innocent")
		"paper":_outcome("paper")
		"rope":
			if tackle.falling:note("Cargo released")
			else:note("Line cut")
		"wheel","engine":note("Car disabled")
		"lamp","headlight":note("Light out")
		"sail":note("Sail dropped")
		"pot","glass":note("Shattered")
		"fruit":note("Basket broken")
		_:note("The buyer is running")
	return kind

func _process(delta:float) -> void:
	if paused or finish>=1.86:return
	var dt := minf(delta,.066667)
	time += dt
	var was_bolt := cooldown>.346
	cooldown = maxf(0.,cooldown-dt)
	if was_bolt and cooldown<=.346 and rounds>0 and result=="":sound.play("bolt")
	shake = maxf(0.,shake-dt*3.42)
	message_time = maxf(0.,message_time-dt)
	if result!="":
		finish += dt
		if finish>.48:power = 1
	var was_car := car.position.x
	tackle.update_scene(dt,time)
	crowd.update_scene(dt,time,tackle.gate_blocked or tackle.falling,car)
	car.update_scene(time,(car.position.x-was_car)/maxf(dt,.001))
	if result=="":
		if car.disabled and tackle.gate_blocked:_outcome("trapped")
		elif crowd.escaped:_outcome("escaped")
		elif rounds==0:
			empty_delay -= dt
			if empty_delay<=0. and not tackle.falling:_outcome("empty")
		var arrows := Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		if not arrows.is_zero_approx():
			aim = (aim+arrows*dt*451./zoom).clamp(Vector2.ZERO,SIZE)
	fx.update_scene(dt,time)
	zoom = lerpf(zoom,float(power),1.-exp(-dt*18.))
	if absf(zoom-power)<.002:zoom = power
	refresh()

func refresh() -> void:
	var drift := (aim-MID)/MID
	harbor.update_scene(time,drift)
	var bound := MID/zoom
	var centre := aim.clamp(bound,SIZE-bound)
	stage.scale = Vector2.ONE*zoom
	stage.position = MID-centre*zoom+Vector2(sin(shake*13.)*6.,9.+4.*cos(shake*22.))*shake*shake
	front.update_scene(time,drift,shake,zoom)
	film.set_shader_parameter("scope",smoothstep(1.05,1.58,zoom))
	film.set_shader_parameter("flash",smoothstep(.72,1.,shake))
	film.set_shader_parameter("centre",screen(aim))
	hud.queue_redraw()

func screen(at:Vector2) -> Vector2:
	return stage.transform*at

func unproject(pixel:Vector2) -> Vector2:
	return (stage.transform.affine_inverse()*pixel).clamp(Vector2.ZERO,SIZE)

func change_power(dir:=1) -> void:
	if paused or result!="":return
	if dir>0:power = 1 if power==4 else power*2
	else:power = maxi(1,power/2)
	took_action = true
	sound.play("scope")
	hud.queue_redraw()

func pause(value:bool) -> void:
	if result!="":return
	clear_input()
	paused = value
	sound.pause_scene(value)
	hud.queue_redraw()

func clear_input() -> void:
	finger = -1
	held = ""

func _notification(what:int) -> void:
	if not is_node_ready():return
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		pause(true)
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if result!="":reset()
		else:pause(not paused)

func _command(cmd:String) -> void:
	match cmd:
		"pause":pause(not paused)
		"replay":reset()
		"zoom":change_power()
		"fire":fire(aim)
		"mute":
			muted = not muted
			sound.mute(muted)
			hud.queue_redraw()
	if cmd in ["pause","replay","mute"]:sound.play("click")

func _input(event:InputEvent) -> void:
	if event.device==InputEvent.DEVICE_ID_EMULATION:return
	if event is InputEventKey and event.pressed and not event.echo:
		sound.unseal()
		match event.keycode:
			KEY_ESCAPE,KEY_P:_command("pause")
			KEY_SPACE,KEY_ENTER:
				if finish>1.2:reset()
				elif paused:pause(false)
				else:fire(aim)
			KEY_Z,KEY_SHIFT:change_power()
			KEY_R:reset()
			KEY_M:_command("mute")
		return
	if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT:
		if event.pressed:
			sound.unseal()
			if event.button_index==MOUSE_BUTTON_RIGHT:change_power()
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN and power>1:change_power(-1)
			elif event.button_index==MOUSE_BUTTON_WHEEL_UP and power<4:change_power()
		return
	if not (event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag):return
	var mouse := event is InputEventMouse
	var id:int = -2 if mouse else event.index
	var pixel:Vector2 = event.position
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if id==finger and held=="aim":
			if down.distance_to(pixel)>6.:moved = true
			if moved:
				aim = unproject(pixel) if power==1 else (before+(pixel-down)/float(power)).clamp(Vector2.ZERO,SIZE)
				refresh()
		return
	if event.pressed:
		sound.unseal()
		var button:String = hud.button_at(pixel)
		if id!=finger and finger!=-1:
			if button=="fire" and held=="aim":fire(aim)
			return
		finger = id
		held = button
		down = pixel
		before = aim
		moved = false
		if held=="aim":
			took_action = true
			if power==1:
				aim = unproject(pixel)
				refresh()
		hud.queue_redraw()
	elif id==finger:
		var cmd := held
		clear_input()
		if not event.canceled:
			if cmd=="aim":
				if not moved and power!=1:aim = unproject(pixel)
				refresh()
			elif hud.button_at(pixel)==cmd:_command(cmd)
		hud.queue_redraw()
