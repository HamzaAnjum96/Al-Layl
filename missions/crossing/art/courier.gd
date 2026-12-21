@tool
extends "res://src/cast.gd"
## This courier has to read a sweeping beam. The quay courier shares the
## silhouette and IK, but has no equivalent sight line or wet-roof brace.

const Dispatch := preload("res://missions/crossing/art/dispatch.gd")

class RooftopMotion extends "res://src/rig/motion.gd":
	var cue := ""
	var gaze := 0.
	var ready := 0.
	var after_light := 0.
	var launch_phase := 0.
	var hold := 0.
	var swing := 0.

	func sample(role:String, action:String, t:float, p:float, phase:float,
			span:=WALK_STEP, slope:=0.) -> void:
		super(role, action, t, p, phase, span, slope)
		cue = action
		hold = 0.
		swing = .044 * sin(t*3.)
		match action:
			"look":
				# Check the upper gallery. Drop the wrist and gather over the
				# leading knee a fraction before the first step.
				var scan := 1. - ready
				hip += Vector2(6.,7.) * ready
				lean += .29 * ready
				nod += -.16 * scan + .34 * ready
				hands[1] = hands[1].lerp(Vector2(13.,-187.), scan)
				palms[1] = lerpf(palms[1], -2.61, scan)
				hands[0] += Vector2(-30., -12.) * ready
				# Check the clasp on the way out of the doorway. The gaze
				# drops first and returns to the tower ahead of the hand.
				var check := smoothstep(.11,.52,launch_phase) - smoothstep(.62,.91,launch_phase)
				nod += .77 * check
				lean += .105 * check
				var reach := smoothstep(.08,.61,launch_phase)
				var free := smoothstep(.76,1.,launch_phase)
				hold = reach - free
				var latch := Dispatch.fastening(hip,lean) * Dispatch.STUD
				var arc := sin(reach * PI)
				# Keep the elbow outside the shoulder on the downward arc.
				hands[1] = hands[1].lerp(latch,reach) + Vector2(43.,6.) * arc
				palms[1] = lerp_angle(palms[1], 2.45, reach)
				hands[1] = hands[1].lerp(hip + Vector2(19.,8.),free)
				palms[1] = lerp_angle(palms[1], 1.23, free)
				hands[0] += Vector2(-9., -13.) * check
				hand_shape = OPEN if hold < .75 else PALM
			"run":
				# Counter-rotate the upper body as the lead boot comes down.
				# Keep palms in shoulder space through the head turn.
				var beat := TAU * p
				var twist := sin(beat - .62)
				swing = .29 + .19 * sin(beat - .97) - .115 * cos(2. * beat - .41)
				var lean_delta := .075 + .047 * twist - .18 * gaze + .115 * after_light
				var step := .5 + .5 * cos(2. * beat - 1.65)
				var lift := (1. - step) * 2.1
				var position_delta := Vector2(1.2 * twist, -lift + 5.4 * after_light)
				nod += -.51 * gaze + .074 * after_light - .045 * twist
				for i in 2:
					var side := 2. * i - 1.
					var shoulder := Vector2(spread * side,-54.).rotated(lean)
					hands[i] += shoulder.rotated(lean_delta) - shoulder + position_delta
					var pump := side * cos(beat - .43)
					hands[i] += Vector2(-5. * pump, 2. + 4. * pump)
					palms[i] += .095 * side * sin(beat - .95)
				hip += position_delta
				lean += lean_delta
				trim += .115 + .063 * sin(beat - 1.3)
				skirt.x += .055
			"duck":
				# The fingers shield the brow before the hips sink. The
				# second hand opens, sweeps forward and catches the weight.
				swing = .12 + .46 * sin(PI * smoothstep(.02, .93, p))
				var grab := smoothstep(.01,.30,p)
				var low := smoothstep(.36,.90,p)
				var brace := smoothstep(.30,.85,p)
				var tuck_head := grab * (1. - low)
				var settle := sin(PI * smoothstep(.67,1.,p))
				lean -= .16 * tuck_head
				nod -= .49 * tuck_head
				hip += Vector2(-3.,3.) * settle
				var brow := hip + Vector2(3.,-68.).rotated(lean)
				hands[1] = hands[1].lerp(brow + Vector2(26.,-14.).rotated(nod - .66), tuck_head)
				palms[1] = lerpf(palms[1], -1.95, tuck_head)
				hands[0] = hands[0].lerp(Vector2(71.,-3.6),brace)
				hands[0].x += 14. * sin(PI * brace)
				palms[0] = lerp_angle(palms[0], .11, brace)

	func blend_from(last:RefCounted, weight:float) -> void:
		super(last, weight)
		hold = lerpf(last.hold, hold, weight)
		swing = lerpf(last.swing, swing, weight)
		if cue != "run" or last.cue != "duck":
			return
		# On release the eyes lift first. Let the near elbow sweep down
		# outside the ribs while the far palm pushes off the slate.
		var push: float = sin(PI * weight) * last.kneel
		hip += Vector2(3.8, 9.5) * push
		lean += .23 * push
		nod -= .41 * push
		hands[1] += Vector2(25.,-8.) * push
		hands[0] += Vector2(9.,17.) * push
		trim -= .155 * push

var spring := 0.
var dispatch := Dispatch.new()


func _assemble(dt:float, velocity_x:float) -> void:
	super(dt,velocity_x)
	dispatch.pose(_hip, _stance.lean, _bone[_coat], _stance.swing, _stance.hold)


# Insert the pouch over the skirt but behind the waist, arm and fingers.
# The same draw slot serves the mirrored coat and both cast shadows.
func _draw_coat(layer:Node2D, colors:PackedColorArray) -> void:
	super(layer, colors)
	dispatch.draw(layer, colors)


func hit(local:Vector2) -> bool:
	return super(local) or (_role == 0 and dispatch.hit(local * Vector2(_facing,1.)))


func _init() -> void:
	super()
	_stance = RooftopMotion.new()
	_last = RooftopMotion.new()


func respond(gaze:float, ready:float, launch:float, phase := 0.) -> void:
	spring = launch
	# The rig swaps the two buffers whenever a new action begins.
	for sample in [_stance,_last]:
		sample.gaze = gaze
		sample.ready = ready
		sample.after_light = launch
		sample.launch_phase = phase


func _wind(knot:Vector2,dt:float,velocity_x:float) -> void:
	super(knot,dt,velocity_x)
	# A narrow woven border rides the same strip as the red silk.
	# The fold hangs low once the trailing knee hits, then whips up
	# an instant after the body springs away.
	for i in TAIL:
		var j := 2 * TAIL - 1 - i
		var u := float(i) / (TAIL - 1)
		var gather := _stance.kneel * u
		var sag := gather * (15. * u - 18. * sin(PI * u))
		var reach := 45. * gather
		var lift := 18. * spring * sin(5.8 * u - 4.2 * spring) * u
		for k in 2:
			var side := i if k == 0 else j
			_silk[side] += Vector2(-reach, sag - lift)
			_under[side] += Vector2(-.83 * reach, 1.4 * sag - .57 * lift)
		_welt[i] = _silk[i]
		_welt[j] = _silk[i].lerp(_silk[j], .145)
		_light[i] = _light[i].lerp(Color("ffd38a"),.58)
		if i == 15 or i == 17:
			_welt[j] = _silk[i].lerp(_silk[j], .84)
			_light[j] = Color("ffb352")


func palm_at() -> Vector2:
	# The far, unarmed hand sits between the upper arm and cuff.
	return _bone[1] * Vector2(14.,3.5)
