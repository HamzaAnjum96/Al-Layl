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
var kneel := 0.
var tuck := 0.
var dropped := 0.
var staff_lift := 0.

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
	kneel = lerpf(last.kneel,kneel,weight)
	tuck = lerpf(last.tuck,tuck,weight)
	dropped = lerpf(last.dropped,dropped,weight)
	staff_lift = lerpf(last.staff_lift,staff_lift,weight)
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
	kneel = 0.
	tuck = 0.
	dropped = 0.
	staff_lift = 0.
	if action in ["idle","look","station","wait","offer","receive"]:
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
		"station":
			_at_post(role,p,air)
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
		"disarm":
			# The shaft kicks clear of the palm. Draw back the wrist,
			# shield the temple, then load the back leg to spring away.
			var shock := smoothstep(.01,.36,p)
			var shield := smoothstep(.20,.75,p)
			var gather := smoothstep(.56,1.,p)
			var plant := smoothstep(.09,.70,p)
			var recoil := sin(PI*smoothstep(.0,.86,p))
			hip += Vector2(-10.*plant+5.*gather,5.*plant+9.*gather)
			lean += -.31*recoil+.25*gather
			nod += -.16*shock+.74*shield-.34*gather
			soles[0] += Vector2(-20.*plant,-9.*sin(PI*plant))
			trim += .18*shock-.26*gather
			hands[1] = Vector2(48,-106).lerp(Vector2(43,-146),shock)
			hands[1] = hands[1].lerp(Vector2(9,-173),shield).lerp(Vector2(53,-140),gather)
			palms[1] = -.19-1.27*shock-.54*shield+1.12*gather
			hands[0] = hands[0].lerp(Vector2(-61,-85),plant)
			palms[0] = .15+1.55*plant
			hand_shape = OPEN
			rear_shape = OPEN
		"startle","protect":
			# The chin recoils first. Sink on the planted leg and catch
			# the weight on a short back step, then gather to push off.
			var recoil := smoothstep(0.,.57,p)
			var plant := smoothstep(.07,.84,p)
			var flinch := sin(PI*u)
			hip += Vector2(-8,9)*plant+Vector2(-2.,3.)*flinch
			lean -= .20*recoil-.13*u
			nod += .43*recoil-.23*u+.034*air
			trim += .11*u-.054*flinch
			soles[0] += Vector2(-16.*plant,-6.*sin(PI*plant))
			hands[0] = hands[0].lerp(Vector2(-56,-91),u)
			hands[1] = hands[1].lerp(Vector2(47,-157),u)
			hands[1] += Vector2(12.,-5.)*flinch
			palms[0] = lerpf(.15,1.4,u)
			palms[1] = lerpf(1.24,-.73,u)
			hand_shape = OPEN
			rear_shape = OPEN
			if role == "porter":
				# Bring the forearm across his head and twist away on the back foot.
				hands[1] += Vector2(-31.,-17.)*recoil
				palms[1] -= 1.37*recoil
				hands[0] += Vector2(16.,27.)*plant
				nod += .30*plant
				lean += .16*plant
			elif role == "sailor":
				hands[0] += Vector2(96.,-45.)*u
				palms[0] -= 2.2*u
				nod += .26*plant
			if action=="protect":
				# Catch the seal against the ribs. The empty hand opens,
				# the thumb and index finger keep the near edge pinched.
				var clutch := smoothstep(.08,.68,p)
				hands[1] = Vector2(52.,-112.).lerp(Vector2(27.,-128.),clutch)
				hands[1] += Vector2(7.,-4.)*sin(PI*clutch) + Vector2(8.,6.)*u
				palms[1] = -.06-.29*clutch+.21*u
				nod += .16*clutch
				hand_shape = PINCH
		"duck":
			_cover(p,air,sin(breath-.43))
		"recoil":
			_release_edge(p)
		"miss":
			_missed_seal(p,air)
		"skid":
			_skid(p,air)
		"retrieve":
			_retrieve(p,air)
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
		"collapse":
			_fall_from_cover(p)
		"down":
			# Knees yield before the back meets the ground. The rear
			# heel comes through while the other foot supports the drop.
			var sink := smoothstep(.03,.80,p)
			var turn := smoothstep(.06,.91,p)
			var back := smoothstep(.09,.76,p)
			var front := smoothstep(.29,.94,p)
			var settle := sin(PI*smoothstep(.81,1.,p))
			hip = hip.lerp(Vector2(-10,-17),sink)
			hip.y -= 2.2*settle
			lean = lerpf(lean,-1.54,turn) + .024*settle
			nod = lerpf(nod,-1.73,smoothstep(.04,.87,p))+.09*settle
			soles[0] = soles[0].lerp(Vector2(67,-6),back)
			soles[1] = soles[1].lerp(Vector2(86,-6),front)
			soles[0].y -= 12.*sin(PI*back)
			soles[1].y -= 5.*sin(PI*front)
			rolls[0] = -.36*sin(PI*back)
			rolls[1] = -.25*sin(PI*front)
			hands[0] = hands[0].lerp(Vector2(-117,-8),turn)
			hands[1] = hands[1].lerp(Vector2(-18,-7),u)
			palms[0] = lerpf(.31,PI,u)
			palms[1] = lerpf(1.24,.06,u)
			trim = lerpf(trim,-1.36,sink)
			skirt = Vector2(1.-.76*sink,1.-.23*sink)
			dropped = u
	if role=="guard" and action in ["idle","walk","look","wait"]:
		hands[1] = Vector2(46,-104)
		if action=="walk":
			# Cancel root travel for the planted part of each half-step.
			# The hand carries the shaft forward only once the butt lifts.
			var step := fposmod(2.*p,1.)
			var lift := smoothstep(.40,.96,step)
			staff_lift = 8.*sin(PI*lift)
			hands[1] += Vector2((.18+lift-step)*.5*span,-staff_lift)
		palms[1] = -.19
		hand_shape = GRIP

# A patrol stop is a one-way beat. The three jobs read differently at street
# size. Start and end at ease so a report can interrupt any part of the arc.
func _at_post(role:String, p:float, air:float) -> void:
	if role == "guard":
		# Plant the butt before drawing up the grip. The lower hand joins
		# only after the pole settles, then lets go before the upper slides.
		var raise := smoothstep(.03,.17,p)-smoothstep(.64,.77,p)
		var brace := smoothstep(.075,.22,p)-smoothstep(.54,.63,p)
		var scan := smoothstep(.105,.23,p)-smoothstep(.42,.60,p)
		hip += Vector2(3.,2.)*brace
		lean += .13*scan - .038*raise
		nod += .23*scan - .16*raise
		trim -= .07*scan
		hands[1] = Vector2(46.,-104.)+Vector2(1.,-40.+air)*raise
		palms[1] = -.19-.12*raise
		hand_shape = GRIP
		hands[0] = hands[0].lerp(hands[1]+Vector2(-4.,34.),brace)
		hands[0].y += 12.*sin(PI*brace)
		palms[0] = .15-.16*brace+.47*sin(PI*brace)
		if brace > .85: rear_shape = GRIP
		elif brace > .1: rear_shape = PALM
		return
	var reach := smoothstep(.09,.43,p)-smoothstep(.63,.95,p)
	var brace := smoothstep(.18,.50,p)-smoothstep(.67,.95,p)
	var glance := smoothstep(.07,.36,p)-smoothstep(.56,.81,p)
	var follow := smoothstep(.40,.64,p)-smoothstep(.73,.97,p)
	var porter := role=="porter"
	var sweep := sin(PI*reach)
	hip += Vector2(-5. if porter else 4.,3.)*brace
	lean += (.16 if porter else .22)*brace - .07*sweep
	nod += (-.18 if porter else -.36)*glance + .18*follow
	trim -= .11*follow
	# The porter sweeps the edge of his wrap, while the sailor cups a
	# call to the boat. Both sockets follow the head through the dip.
	var neck := hip+Vector2(3.,-68.).rotated(lean)
	var touch := Vector2(19.-9.*follow,-21.) if porter else Vector2(16.,-7.)
	hands[1] = hands[1].lerp(neck+touch.rotated(nod),reach)
	hands[1].x += 25.*sweep
	palms[1] = lerpf(palms[1],-2.16 if porter else -1.63,reach)
	if reach > .18: hand_shape = PALM if porter else OPEN
	hands[0] += Vector2(-21.,13.)*brace
	palms[0] += 1.48*brace


# The passing hand flies open as the edge slips through it. The free
# arm trails the recoil and the coat carries through into the turn.
func _release_edge(age:float) -> void:
	var back := smoothstep(.02,.24,age)
	var block := smoothstep(.1,.32,age)
	var plant := smoothstep(.08,.35,age)
	hip += Vector2(-12.,8.) * back
	lean -= .24 * back
	nod += .17 * block
	trim += .24 * block
	gust = back
	flutter = -.7 * block
	soles[0] += Vector2(-23. * plant,-9. * sin(PI * plant))
	soles[1].x += 4.
	hands[1] = Vector2(80.,-123.).lerp(Vector2(17.,-166.),block)
	hands[1].y -= 14. * sin(PI * block)
	palms[1] = -.23 - 1.44 * block
	hands[0] = Vector2(-12.,-103.).lerp(Vector2(-110.,-121.),back)
	palms[0] = .15 + 2.74 * back
	hand_shape = OPEN
	rear_shape = OPEN


# The carrier rocks back, tries to intercept the falling seal and
# braces on the wet ground when it bounces past. This is a single beat
# in seconds from the torn page, including the short slow-motion hold.
func _missed_seal(age:float,air:float) -> void:
	var kick := smoothstep(.0,.21,age)
	var look := smoothstep(.18,.45,age)
	var step := smoothstep(.08,.37,age)
	var sink := smoothstep(.24,.75,age)
	var buckle := sin(PI * smoothstep(.64,.91,age))
	var brace := smoothstep(.76,1.29,age)
	var check := smoothstep(.98,1.51,age)
	var rise := smoothstep(1.29,1.78,age)
	hip = Vector2(-11.*kick,-96.+5.*kick).lerp(Vector2(-6.,-45.+air),sink)
	hip += Vector2(4.,4.)*buckle + Vector2(-11.,-5.)*brace
	lean = -.23*kick + 1.36*sink + .075*buckle - .32*brace
	nod = -.10*kick + .71*look + .75*sink + .08*buckle - .62*check
	trim += .32*step - .69*sink + .13*brace
	skirt = Vector2(1.-.29*sink,1.-.53*sink)
	fold = sink
	kneel = sink
	flutter = .44*step - .74*sink
	rolls[0] = .91*sink
	soles[0] = Vector2(-17.,-6.).lerp(Vector2(-62.,-20.),step)
	soles[0].y -= 7.*sin(PI*step)
	soles[1].x = 21.
	# The first arm drops in a long arc, then draws back empty. Keep
	# the bracing palm still while the shoulder settles onto the elbow.
	var reach := smoothstep(.21,.72,age)
	hands[1] = Vector2(76.,-129.).lerp(Vector2(34.,-162.),kick)
	hands[1] = hands[1].lerp(Vector2(105.,-7.),reach)
	hands[1].x += 18.*sin(PI*reach)
	hands[1] = hands[1].lerp(Vector2(67.,-57.),brace)
	hands[1].x += 7.*sin(PI*brace)
	hands[1] += Vector2(-8.,-21.)*rise
	palms[1] = -.27 - .94*kick + 1.84*reach - 1.57*brace - .46*rise
	hand_shape = OPEN if brace < .89 else GRIP
	var catch := smoothstep(.22,.69,age)
	hands[0] = Vector2(42.,-110.).lerp(Vector2(-31.,-97.),kick)
	hands[0] = hands[0].lerp(Vector2(49.,-5.),catch)
	hands[0].y += 11.*sin(PI*catch)
	palms[0] = -.2 + 1.53*kick - .52*catch
	rear_shape = PALM


func _skid(p:float,air:float) -> void:
	# The boot runs away from the hips. The empty arm swings back, then
	# catches the body just beyond the letter. The near arm misses it.
	var slide := smoothstep(0.,.22,p)
	var catch := smoothstep(.21,.50,p)
	var step := smoothstep(.26,.47,p)
	var roll := smoothstep(.32,.53,p)
	var shock := sin(PI*smoothstep(.49,.75,p))
	var tuck_in := smoothstep(.55,.91,p)
	var seek := smoothstep(.67,1.,p)
	hip = Vector2(-7.*slide,-78.+15.*slide).lerp(Vector2(-14.,-46.+air),catch)
	hip += Vector2(4.,3.)*shock
	lean = -.33*slide+1.50*catch+.095*shock
	nod = .21-.22*slide+1.41*smoothstep(.23,.56,p)-.69*tuck_in+.36*seek
	spread = 9.+7.*slide-4.*catch
	rolls[0] = .91*roll
	rolls[1] = -.48*(slide-step)
	soles[0] = Vector2(-28,-6).lerp(Vector2(-62,-20),roll)
	soles[0].y -= 9.*sin(PI*roll)
	soles[1] = Vector2(18.+44.*slide-39.*step,-6.-1.3*(slide-step)-12.*sin(PI*step))
	kneel = catch
	fold = .66*catch
	trim = .33*slide-.76*catch-.14*shock
	skirt = Vector2(1.12-.45*catch,.87-.43*catch)
	gust = 1.-catch+.38*shock
	flutter = sin(PI*slide)-sin(PI*catch)
	hands[0] = Vector2(-114.,-102.).lerp(Vector2(77.,-6.),catch)
	hands[0].y += 20.*sin(PI*catch)
	palms[0] = lerpf(2.99,.44,catch)
	rear_shape = PALM if catch > .82 else OPEN
	hands[1] = Vector2(61.,-143.).lerp(Vector2(114.,-46.),catch)
	hands[1] = hands[1].lerp(Vector2(87.,-39.),tuck_in)
	hands[1].y += 8.*shock+7.*seek
	palms[1] = -.51+.84*catch+.64*tuck_in
	hand_shape = OPEN


func _retrieve(p:float,air:float) -> void:
	# Start from the braced pose. Follow the hand down, compress against
	# the planted arm and lead the push-off with the head.
	var reach := smoothstep(0.,.50,p)
	var lift := smoothstep(.525,1.,p)
	var push := smoothstep(.45,.92,p)
	var look := smoothstep(.38,.83,p)
	var weight := sin(PI*smoothstep(.26,.71,p))
	_skid(1.,air)
	hip += Vector2(4.,3.)*weight
	hip = hip.lerp(Vector2(0.,-98.),lift)
	lean = lerpf(lean+.08*weight,.24,push)
	nod = lerpf(nod+.24*reach,.16,look)
	trim = lerpf(trim,.26,lift)
	skirt = skirt.lerp(Vector2(1.18,1.),lift)
	kneel = 1.-lift
	fold *= 1.-push
	gust = push
	rolls[0] *= 1.-lift
	soles[0] = soles[0].lerp(Vector2(-25.,-6.),lift)
	soles[0].y -= 11.*sin(PI*lift)
	hands[0] = hands[0].lerp(Vector2(-62.,-112.),push)
	hands[0].y += 19.*sin(PI*push)
	palms[0] = lerpf(.44,2.74,push)
	rear_shape = OPEN if push > .15 else PALM
	hands[1] = hands[1].lerp(Vector2(30,-10),reach).lerp(Vector2(60,-106),lift)
	hands[1].x += 10.*sin(PI*reach)
	palms[1] = lerpf(.97,1.04,reach)-1.14*lift
	hand_shape = OPEN if p < .5 else PINCH


func _fall_from_cover(p:float) -> void:
	# Already on one knee. The far palm stays planted as the elbow
	# folds. The shoulder lands first and the trailing boot turns last.
	var catch := smoothstep(.03,.70,p)
	var tilt := smoothstep(.12,.78,p)
	var drag := smoothstep(.30,.94,p)
	var settle := sin(PI*smoothstep(.74,.99,p))
	hip = Vector2(-18.,-45.).lerp(Vector2(13.,-16.),catch)
	hip.y -= 1.8*settle
	lean = 1.22+.28*tilt-.025*settle
	nod = 1.32+.37*smoothstep(.23,.84,p)-.09*settle
	hands[0] = Vector2(53.+12.*drag,-6.)
	hands[1] = Vector2(62.,-96.).lerp(Vector2(125.,-9.),tilt)
	hands[1].x += 15.*sin(PI*tilt)
	palms[0] = .58-.52*drag
	palms[1] = -2.16+2.26*tilt
	rear_shape = PALM
	soles[0] = Vector2(-62.,-20.).lerp(Vector2(-41.,-6.),drag)
	soles[1] = Vector2(27.,-6.).lerp(Vector2(-13.,-6.),catch)
	rolls[0] = .91*(1.-drag)
	soles[0].y -= 6.*sin(PI*drag)
	soles[1].y -= 6.*sin(PI*catch)
	kneel = 1.-catch
	fold = 1.-.50*tilt
	dropped = .69*tilt
	trim = -.39-.91*catch
	skirt = Vector2(.69-.44*catch,.48+.22*catch)

func _cover(p:float,air:float,lag:float) -> void:
	# Feet lock before the body has finished compressing. A lookout
	# can peer up without dragging either foot or raising the back knee.
	var step := smoothstep(.02,.62,p)
	var plant := smoothstep(.04,.44,p)
	var sink := smoothstep(.07,.82,p)
	var shield := smoothstep(.0,.66,p)
	var bend := smoothstep(.0,.95,p)
	var low := smoothstep(.70,1.,p)
	hip = hip.lerp(Vector2(-21,-49+.92*air),sink)
	hip.y += 2.2*sin(PI*low)
	lean = lerpf(lean,1.12+.024*lag,bend)
	nod = lerpf(nod,1.36+.04*lag,shield)-.32*(1.-low)*sink
	# The trailing shoe balances on its toe. Its foreshortened shin
	# folds under the coat while the other shin remains nearly vertical.
	rolls[0] = .91*step
	soles[0] = soles[0].lerp(Vector2(-62,-20),step)
	soles[0].y -= 9.*sin(PI*step)
	soles[1] += Vector2(10.*plant,-3.*sin(PI*plant))
	hands[0] = hands[0].lerp(Vector2(53,-5),smoothstep(.13,.90,p))
	palms[0] = lerpf(.15,.72,sink)
	var neck := hip + Vector2(3.,-68.).rotated(lean)
	hands[1] = hands[1].lerp(neck+Vector2(23.,-22.).rotated(nod-1.36),shield)
	hands[1].x += 18.*sin(PI*shield)
	palms[1] = lerpf(1.24,-2.16,shield)
	trim -= .39*sink
	skirt = Vector2(1.-.31*sink,1.-.52*sink)
	fold = sink
	kneel = sink
	hand_shape = OPEN
	rear_shape = PALM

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
	hip.y = -100.4+9.2*impact if running else -98.4+(1.6+3.*pace)*impact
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
		# Roll around the heel on arrival and around the toe on release.
		# Removing the pivot displacement keeps the loaded end of the
		# shoe fixed in world space, including at a change of pace.
		var contact := f/support
		var heel := (1.-smoothstep(0.,.28,contact)) * (-.17 if running else -.11)
		var toe := smoothstep(.59,1.,contact) * (.78 if running else .48)
		if f>support:
			var u := (f-support)/(1.-support)
			var lift := sin(PI*u)
			foot.x += stride*smoothstep(.0,1.,u)
			if running:
				foot.x -= 15.*sin(TAU*u)*lift
			# Recover the heel before the knee passes the hip. Release
			# lift with zero vertical velocity at both contact points.
			foot.y -= lift*lift*((52.-37.*u) if running else (14.-6.*u)*(.54+.48*pace))
			toe *= 1.-smoothstep(.22,.76,u)
			heel = (-.17 if running else -.11)*smoothstep(.57,.88,u)
			rolls[i] += lift*lift*((.54-.74*u) if running else (.29-.38*u))
		rolls[i] += heel+toe
		# Both curves overlap in flight. Add their displacements
		# independently so the pivot never snaps from toe to heel.
		var tip := Vector2(21.,5.)
		var back := Vector2(-4.,6.)
		foot += tip-tip.rotated(toe)+back-back.rotated(heel)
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
		var a := (-.30+1.03*wave) if running else (-.29+.66*wave*pace)
		# Elbow leads the returning hand, with a smaller arc on
		# the back swing to keep the bent-arm silhouette clear.
		var trail := cos(TAU*(cycle-.072+.5*i))
		var b := (.15-1.01*trail) if running else (1.19-.62*trail*pace)
		palms[i] = b
		var elbow := joint + Vector2(sin(a),cos(a))*34.7
		hands[i] = elbow + Vector2.RIGHT.rotated(b)*48.7
		# Fingers follow the forearm with a delay, softening the reversal.
		if running:
			palms[i] += .115*sin(TAU*(cycle-.06+.5*i))
		else:
			palms[i] += .15*sin(TAU*(cycle+.5*i))+.14
	if running:
		hand_shape = GRIP
		rear_shape = GRIP
	if action=="carry" or action=="sprint":
		hands[1] = Vector2((65. if running else 50.)+1.6*swing,-109.+(hip.y+96.)*.52)
		palms[1] = -.13
		hand_shape = PINCH


# The hand carrying the paper stays on its solved edge. Stage the lift in
# the spine and the spare arm, with a short delay between look and touch.
func inspect_letter(action: String, phase: float) -> void:
	var attention := smoothstep(.23,.46,phase) - smoothstep(.63,.80,phase)
	var transfer := smoothstep(.36,.53,phase) - smoothstep(.67,.85,phase)
	var release := smoothstep(.66,.86,phase) - smoothstep(.88,1.,phase)
	if action == "receive":
		# The buyer steps his weight over the forward ankle and looks
		# down the length of the envelope before steadying the wrist.
		nod += .23*attention - .096*release
		lean += .087*transfer - .057*release
		hip += Vector2(4.,2.)*transfer - Vector2(5.,1.)*release
		var check := smoothstep(.32,.52,phase)-smoothstep(.70,.91,phase)
		var cradle := hands[1] - Vector2(17.,-10.)
		hands[0] = hands[0].lerp(cradle,check)
		hands[0].y += 9.*sin(PI*check)
		palms[0] = lerpf(.12,-.65,check) + .43*sin(PI*check)
		if check > .37: rear_shape = PALM
		if phase < .455: hand_shape = PALM
		palms[1] -= .29*(1.-smoothstep(.31,.49,phase))
		# The tails take a beat longer to settle than the shoulders.
		trim += .13*(smoothstep(.42,.59,phase)-smoothstep(.71,.93,phase))
	else:
		# The courier glances up at the buyer while he checks the seal,
		# holds the wrist still, then spreads his empty fingers and draws
		# them back. Neither foot leaves the plane.
		nod -= .23*attention
		lean -= .065*attention + .12*release
		hip -= Vector2(4.,-1.)*attention + Vector2(6.,1.)*release
		hands[0] += Vector2(-4.,10.)*transfer + Vector2(-11.,17.)*release
		palms[0] += .72*release
		if phase > .69:
			hand_shape = OPEN if phase < .93 else RELAX
			palms[1] -= .46*release
			hands[1] += Vector2(-5.,-8.)*release
		var tail := smoothstep(.70,.91,phase)-smoothstep(.92,1.,phase)
		trim -= .10*tail
		flutter += .73*tail
