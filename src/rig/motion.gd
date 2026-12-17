@tool
extends RefCounted
## Continuous pose channels in actor space. A local positive X points forward.
## Each gait is distance driven, so replay speed and terrain speed needn't
## agree with a fixed-length clip. A unit gait cycle spans two footfalls.

const WALK_STEP := 112.
const RUN_STEP := 144.
const FADE := .22
const RELAX := 1
const PINCH := 0
const PALM := 2
const GRIP := 3
const OPEN := 4

var hip := Vector2.ZERO
var lean := 0.
var nod := 0.
var trim := 0.
var flutter := 0.
var skirt := Vector2.ONE
var gust := 0.
var spread := 13.
var hand_shape := RELAX
var rear_shape := RELAX
var hands := PackedVector2Array([Vector2.ZERO,Vector2.ZERO])
var palms := PackedFloat32Array([0.,0.])
var soles := PackedVector2Array([Vector2.ZERO,Vector2.ZERO])
var rolls := PackedFloat32Array([0.,0.])
var fold := 0.
var tuck := 0.
var dropped := 0.

func blend_from(last:RefCounted, weight:float) -> void:
	hip = last.hip.lerp(hip,weight)
	lean = lerpf(last.lean,lean,weight)
	nod = lerpf(last.nod,nod,weight)
	trim = lerpf(last.trim,trim,weight)
	flutter = lerpf(last.flutter,flutter,weight)
	skirt = last.skirt.lerp(skirt,weight)
	gust = lerpf(last.gust,gust,weight)
	spread = lerpf(last.spread,spread,weight)
	fold = lerpf(last.fold,fold,weight)
	tuck = lerpf(last.tuck,tuck,weight)
	dropped = lerpf(last.dropped,dropped,weight)
	if weight < .44:
		hand_shape = last.hand_shape
		rear_shape = last.rear_shape
	for i in 2:
		hands[i] = last.hands[i].lerp(hands[i],weight)
		palms[i] = lerp_angle(last.palms[i],palms[i],weight)
		soles[i] = last.soles[i].lerp(soles[i],weight)
		rolls[i] = lerp_angle(last.rolls[i],rolls[i],weight)

func sample(role:String, action:String, t:float, p:float, phase:float, span:=WALK_STEP, slope:=0.) -> void:
	# Keep the rhythm of breathing separate from the slower transfer
	# of weight. Each character has their own tempo during long holds.
	var breath := t*(2.29+.26*cos(phase))+phase
	var air := sin(breath)
	var wind := sin(t*2.13+phase)
	var shift := sin(.91*t+phase)+.29*sin(1.63*t-phase)
	var glance := smoothstep(.31,.98,cos(1.65*t+phase))
	var u := smoothstep(0.,1.,p)
	hip = Vector2(0.,-97.8+.36*air)
	lean = .015+.008*air
	nod = .024*air
	trim = .022*wind
	flutter = 0.
	gust = 0.
	spread = 13.
	skirt = Vector2.ONE
	soles[0] = Vector2(-14,-6)
	soles[1] = Vector2(17,-6)
	rolls.fill(0.)
	hands[0] = hip+Vector2(-7,-9+.42*air)
	hands[1] = hip+Vector2(32+1.3*air,17.)
	palms[0] = .15
	palms[1] = 1.24+.03*air
	hand_shape = RELAX
	rear_shape = RELAX
	fold = 0.
	tuck = 0.
	dropped = 0.
	if action in ["idle","look","wait","offer","receive"]:
		hip += Vector2(1.7*shift,.54*air)
		lean += .023*shift+.009*sin(breath-.49)
		nod += .029*sin(breath-.71)
		trim -= .014*shift
		hands[0] += Vector2(2.1*shift,.7*sin(breath-.59))
		hands[1] += Vector2(2.5*shift,1.1*sin(breath-.74))
		palms[1] += .052*sin(breath-1.07)
		if role=="guard":
			nod -= .112*glance
			lean -= .027*glance
		elif role=="sailor" or role=="porter":
			lean += .041
			nod += .048+.062*glance
	match action:
		"look":
			nod -= .24*u
			lean -= .08*u
			# A lookout checks the skyline. The buyer adjusts his cuff,
			# while the crew rest a hand on the sash between shifts.
			var high := role=="courier"
			var mark := Vector2(34,-163) if high else Vector2(16,-119 if role=="buyer" else -101)
			hands[1] = hands[1].lerp(mark + Vector2(16.*sin(PI*u),0.),u)
			palms[1] = lerpf(1.24,-1.33 if high else .35,u)
			if role=="buyer":
				# His gaze falls before the wrist comes up. The free
				# hand catches the cuff, then pulls it into place.
				var reach := smoothstep(.03,.65,p)
				var adjust := smoothstep(.47,.75,p)
				nod += .48*smoothstep(.01,.72,p)
				lean += .10*u
				hands[1] += Vector2(18,-8)*u
				var cuff := hands[1]-Vector2.RIGHT.rotated(palms[1])*(11.+6.*adjust)
				hands[0] = hands[0].lerp(cuff+Vector2.UP*7.,reach)
				palms[0] = lerpf(.15,-.4,reach)
				if adjust>.2: rear_shape = PINCH
		"wait":
			hands[1] = hip+Vector2(20,-10)
			palms[1] = 1.7
			hip.x -= 2.
			nod += .16+.04*wind
		"walk","run","carry","sprint":
			_stride(action,p,span,slope)
		"offer","receive":
			# Glance down first. Counterbalance at the hip before
			# committing to the reach, keeping both feet planted.
			var draw := sin(PI*u)
			var inspect := smoothstep(.16,.68,p)
			hip.x += 4.*u-2.8*draw
			hip.y += 1.2*draw
			spread = 10.+2.*u
			lean += .112*u-.032*draw
			nod += .049+.211*inspect-.071*u
			trim -= .045*draw
			hands[0] += Vector2(-4.,3.)*draw
			if action=="receive":
				nod += .056*inspect
				hands[0] -= Vector2(2.,6.)*u
			soles[0].x -= 3.
			soles[1].x += 4.
			hands[1] = Vector2(16,-105).lerp(Vector2(91,-112),u)
			hands[1].y -= 42.*u*(1.-u)
			palms[1] = -.1+.16*u
			hand_shape = PINCH
		"startle":
			var flinch := sin(PI*u)
			hip += Vector2(-6,7)*u+Vector2(-1.,3.)*flinch
			lean -= .208*u+.08*flinch
			nod += .31*u+.16*flinch
			trim += .11*u-.054*flinch
			soles[0].x -= 13.*u
			hands[0] = hands[0].lerp(Vector2(-58,-96),u)
			hands[1] = hands[1].lerp(Vector2(49,-165),u)
			palms[0] = lerpf(.15,1.4,u)
			palms[1] = lerpf(1.24,-.73,u)
			hand_shape = OPEN
			rear_shape = OPEN
		"duck":
			hip = hip.lerp(Vector2(-20,-47),u)
			lean = lerpf(lean,.98,u)
			nod = lerpf(nod,1.25,u)
			soles[0].x -= 30.*u
			soles[1].x += 8.*u
			hands[0] = hands[0].lerp(Vector2(-12,-9),u)
			hands[1] = hands[1].lerp(Vector2(50,-105),u)
			palms[1] = lerpf(1.24,-1.85,u)
			trim -= .34*u
			skirt = Vector2(1.-.32*u,1.-.55*u)
			fold = u
			hand_shape = OPEN
		"retrieve":
			# Brace on the rear palm, reach down, grip, then stand back up.
			var reach := smoothstep(0.,.50,p)
			var lift := smoothstep(.525,1.,p)
			var low := 1.-lift
			hip = hip.lerp(Vector2(-20.+reach*5.,-47.),low)
			lean = lerpf(.98+.14*reach,.21,lift)
			nod = lerpf(1.25+.13*reach,.32,lift)
			soles[0].x -= 30.*low
			soles[1].x += 8.*low
			hands[0] = hands[0].lerp(Vector2(-12,-9),low)
			hands[1] = Vector2(50,-105).lerp(Vector2(30,-10),reach).lerp(Vector2(60,-106),lift)
			palms[1] = lerpf(-1.85,1.04,reach)-1.14*lift
			trim -= .34*low
			skirt = Vector2(1.-.32*low,1.-.55*low)
			fold = low
			hand_shape = OPEN if p < .5 else PINCH
		"board", "slump":
			if action == "slump": p = 1.
			# Reach the door latch with the free hand. Keep the letter
			# close to the chest as the carrier lowers into the seat.
			var latch := smoothstep(.0,.45,p)
			var seat := smoothstep(.40,.82,p)
			var bend := sin(smoothstep(.13,.91,p) * PI)
			hip = hip.lerp(Vector2(-5,-9),seat) + Vector2(-5.,6.) * bend
			lean = .68*bend+.11*seat
			nod = 1.05*bend+.12*seat
			hands[0] = hands[0].lerp(Vector2(22,-79),latch).lerp(Vector2(54,-64),seat)
			palms[0] = .1+.69*bend
			hands[1] = hip + Vector2(31.+6.*bend,-24.-5.*seat)
			palms[1] = -.4*seat
			soles[1] = soles[1].lerp(Vector2(48,-45),smoothstep(.4,.68,p))
			soles[0] = soles[0].lerp(Vector2(36,-45),smoothstep(.53,.78,p))
			hand_shape = PINCH
			rear_shape = GRIP
			fold = .66*seat
			tuck = smoothstep(.52,.74,p)
			skirt = Vector2(1.-.67*tuck,1.-.72*seat-.18*tuck)
			if action == "slump":
				# Fold into the seat instead of standing up inside the sedan.
				lean += 1.28*u
				nod += 1.72*u
				hands[0] = hands[0].lerp(Vector2(36,-21),u)
				hands[1] = hands[1].lerp(Vector2(18,-13),u)
		"down":
			hip = hip.lerp(Vector2(-10,-17),u)
			lean = lerpf(lean,-1.54,u)
			nod = lerpf(nod,-1.73,u)
			soles[0] = soles[0].lerp(Vector2(67,-6),u)
			soles[1] = soles[1].lerp(Vector2(86,-6),u)
			hands[0] = hands[0].lerp(Vector2(-117,-8),u)
			hands[1] = hands[1].lerp(Vector2(-18,-7),u)
			palms[0] = lerpf(.31,PI,u)
			palms[1] = lerpf(1.24,.06,u)
			trim = lerpf(trim,-1.36,u)
			skirt = Vector2(1.-.76*u,1.-.23*u)
			dropped = u
	if role=="guard" and action in ["idle","walk","look","wait"]:
		hands[1] = Vector2(46,-104)
		palms[1] = -.19
		hand_shape = GRIP

func _stride(action:String,cycle:float,span:float,slope:float) -> void:
	var running := action=="run" or action=="sprint"
	var stride := RUN_STEP if running else span
	var pace := clampf(stride/WALK_STEP,.45,1.)
	var support := .405 if running else .58
	var half := stride*support*.5
	var swing := cos((cycle-.038)*TAU)
	# Load after the heel strike. A runner leaves the ground before
	# the next contact, a walker rises over the planted ankle.
	var beat := 2.*TAU*cycle
	var impact := .5+.5*cos(beat-(1.65 if running else .96))
	hip.x = (.91 if running else 1.6)*sin(beat-1.51)
	hip.y = -100.4+11.1*impact if running else -98.4+(1.6+3.*pace)*impact
	lean += (.331 if running else .044)+(.036 if running else .021)*sin(TAU*(cycle-.05))
	lean += (.033 if running else .014)*sin(beat-.46)
	nod += (.15 if running else .054)+(.045 if running else .028)*sin(beat-1.23)
	trim += (.372 if running else .066) + (.087 if running else .052)*sin(TAU*(cycle-.17))
	flutter = (.98 if running else .37*pace)*sin(beat-2.2)
	trim += .054*flutter
	skirt.x += .21 if running else .06
	gust = 1. if running else .16
	spread = (3.-11.*swing) if running else (5.-6.*swing*pace)
	var body := Transform2D(lean,hip)
	for i in 2:
		var f := fposmod(cycle+.5*(1-i),1.)
		var foot := Vector2(half-stride*f,-6)
		if f>support:
			var u := (f-support)/(1.-support)
			# The swing begins and ends at the same ground speed as the
			# support sweep. The trailing ankle lifts ahead of the toe.
			var lift := sin(PI*u)
			# The knee drives ahead after toe-off. Delay the heel until
			# passing, then reach for the next contact before touchdown.
			foot.x += stride*smoothstep(.0,1.,u)
			if running:
				foot.x -= 19.*sin(TAU*u)*lift
			foot.y -= lift*((68.-58.*u) if running else (18.-12.*u)*(.54+.48*pace))
			rolls[i] = lift*((2.06-3.15*u) if running else (1.02-1.68*u))
			# The toe is the low point until the trailing boot lifts clear.
			foot.y = minf(foot.y,-6.-21.*sin(maxf(rolls[i],0.)))
		# Slope moves a supporting sole along screen Y by exactly the
		# inverse of the root motion, including the perspective of the quay.
		foot.y += foot.x*slope
		soles[i] = foot
		var wave := swing*(1. if i==0 else -1.)
		var swivel := (i*2.-1.)
		var joint := body*Vector2(spread*swivel,-54.)
		# An arm trails the opposite heel. Set the natural swing in
		# shoulder space and let the arm solver recover the same wrist
		# while it blends between gestures and locomotion.
		var a := (-.35+1.06*wave) if running else (-.29+.66*wave*pace)
		# Elbow leads the returning hand, with a smaller arc on
		# the back swing to keep the bent-arm silhouette clear.
		var trail := cos(TAU*(cycle-.072+.5*i))
		var b := (-.01-1.02*trail) if running else (1.19-.62*trail*pace)
		palms[i] = b
		var elbow := joint + Vector2(sin(a),cos(a))*34.7
		hands[i] = elbow + Vector2.RIGHT.rotated(b)*48.7
		# Fingers follow the forearm with a delay, softening the reversal.
		if running:
			palms[i] += .115*sin(TAU*(cycle-.06+.5*i))
		else:
			palms[i] += .15*sin(TAU*(cycle+.5*i))+.14
	if running:
		hand_shape = RELAX
		rear_shape = RELAX
	if action=="carry" or action=="sprint":
		hands[1] = Vector2((65. if running else 50.)+1.6*swing,-109.+(hip.y+96.)*.52)
		palms[1] = -.13
		hand_shape = PINCH
