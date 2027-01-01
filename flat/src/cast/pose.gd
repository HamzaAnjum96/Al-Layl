extends RefCounted
## Where a body wants to be, in body units and in the frame it faces:
## x ahead, y up, z to its own left. Angles are radians.

var hip := Vector3.ZERO         # offset from an easy stance
var pelvis := Vector3.ZERO      # yaw, pitch (forward), roll (left side up)
var chest := Vector3.ZERO
var head := Vector3.ZERO
var hands: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]   # left, right
var elbows := Vector2.ZERO      # swivel of each elbow outwards
var palms := Vector2.ZERO       # bend of each hand off its forearm
var poles: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]   # which way an elbow points, when it isn't left to itself
var grips := PackedInt32Array([0, 0])


func copy_from(o) -> void:
	hip = o.hip
	pelvis = o.pelvis
	chest = o.chest
	head = o.head
	hands[0] = o.hands[0]
	hands[1] = o.hands[1]
	elbows = o.elbows
	palms = o.palms
	poles[0] = o.poles[0]
	poles[1] = o.poles[1]
	grips[0] = o.grips[0]
	grips[1] = o.grips[1]
