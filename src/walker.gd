extends Node3D
const GOLD := "ffbd49"
const LINEN := "ffe8bb"
const GLOVES := "57332a"
const VEIL := "102139"
const DARK := "311c2a"
var torso: Node3D
var head: Node3D
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var sash: Node3D
var roll: Node3D
var step := 0.0
var speed := 0.0
var action := 0.0

func dress(m, coat := "047676", scarf := "ff682d", hero := true) -> void:
	m.shade(self,.9)
	torso = m.group(self,Vector3.ZERO)
	head = m.group(torso,Vector3(0,1.255,0))
	for i in [-1,1]:
		var leg: Node3D = m.group(self,Vector3(i*.146,.535,0))
		legs.append(leg)
		m.tube(leg,Vector3(0,-.19,0),.365,.093,.12,DARK)
		m.oval(leg,Vector3(0,-.407,.049),Vector3(.239,.224,.36),"492532")
		m.tube(leg,Vector3(0,-.317,0),.058,.11,.116,"bc673c")
		var arm: Node3D = m.group(torso,Vector3(i*.312,.97,0))
		arms.append(arm)
		m.oval(arm,Vector3(0,-.17,0),Vector3(.24,.49,.264),coat)
		m.tube(arm,Vector3(0,-.323,0),.076,.127,.129,GOLD)
		m.oval(arm,Vector3(0,-.449,.035),Vector3(.202,.225,.207),GLOVES)
	m.tube(torso,Vector3(0,.54,0),.263,.348,.247,coat)
	m.tube(torso,Vector3(0,.416,0),.045,.35,.35,GOLD)
	m.oval(torso,Vector3(0,.876,0),Vector3(.61,.636,.534),coat)
	m.tube(torso,Vector3(0,.694,0),.114,.284,.29,"642f2c")
	m.piece(torso,m.cube,Vector3(0,.697,.287),Vector3(.127,.11,.036),GOLD)
	m.oval(torso,Vector3(0,1.077,0),Vector3(.726,.272,.691),scarf)
	sash = m.group(torso,Vector3(-.17,1.085,-.21))
	m.oval(sash,Vector3(0,-.323,-.044),Vector3(.215,.74,.139),scarf)
	m.piece(sash,m.cube,Vector3(0,-.56,-.066),Vector3(.163,.039,.117),GOLD)
	# One unbroken fabric surface for every outfit and viewing angle.
	# Character identity comes from the wrap, sash, silhouette and gait.
	var veil: Node3D = m.tube(head,Vector3(0,.138,0),.492,.321,.359,VEIL)
	veil.scale.z *= .97
	var scarf_fold: Node3D = m.oval(head,Vector3(0,-.011,.003),Vector3(.728,.269,.724),coat)
	scarf_fold.rotation.z = -.168
	var drape: Node3D = m.oval(head,Vector3(0,.155,-.23),Vector3(.695,.649,.377),coat)
	drape.rotation.x = .15
	var wrap := LINEN if hero else scarf
	m.oval(head,Vector3(0,.464,-.028),Vector3(.826,.526,.829),wrap)
	var fold: Node3D = m.oval(head,Vector3(0,.401,0),Vector3(.886,.263,.855),wrap)
	fold.rotation.z = .173
	fold = m.oval(head,Vector3(0,.513,.017),Vector3(.854,.226,.824),wrap)
	fold.rotation.z = -.19
	if hero:
		fold = m.oval(head,Vector3(0,.432,.01),Vector3(.898,.126,.861),coat)
		fold.rotation.z = .173
		m.oval(head,Vector3(.06,.45,.423),Vector3(.162,.184,.087),GOLD)
		m.oval(head,Vector3(.06,.456,.455),Vector3(.082,.118,.056),scarf)
	roll = m.group(torso,Vector3(0,.8,.487))
	for i in range(3):
		var beam: Node3D = m.tube(roll,Vector3((i-1)*.018,i*.141,0),1.05-i*.044,.094,.094,"aa5836")
		beam.rotation.z = PI*.5
	for i in [-1,1]:
		m.piece(roll,m.cube,Vector3(.308*i,.126,0),Vector3(.06,.484,.21),LINEN)
	roll.hide()

func pose(delta:float, clock:float, movement:Vector2, holding:bool=false) -> void:
	var magnitude := movement.length()
	step += magnitude*delta*3.87
	speed = move_toward(speed,clampf(magnitude*.29,0,1),delta*9)
	if magnitude>.01:
		rotation.y = lerp_angle(rotation.y, atan2(movement.x, -movement.y),1-exp(-delta*17))
	roll.visible = holding
	var gait := sin(step)*speed
	torso.position.y = .084*abs(gait)+.019*sin(3.0*clock)
	torso.rotation.x = .105*speed
	torso.rotation.z = .042*gait
	head.rotation.y = .087*cos(clock*1.65)*(1-speed)
	head.rotation.x = -.16 + .055*sin(step*2)*speed
	action = maxf(0,action-delta*3)
	sash.rotation.x = .29 + .99*speed + .11*sin(step+clock)
	for i in range(2):
		var sign_i := 1.0 if i==0 else -1.0
		legs[i].rotation.x = .84*gait*sign_i
		legs[i].position.y = .535 + maxf(0,sign_i*cos(step))*.096*speed
		arms[i].rotation.x = -1.24 if holding else -.71*gait*sign_i-action*1.37
		arms[i].rotation.z = sign_i*(-.15 if not holding else .09)

