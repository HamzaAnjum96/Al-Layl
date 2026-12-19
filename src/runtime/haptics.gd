extends RefCounted
## Android plays each pattern on the vibrator clock. The two taps keep
## their spacing through scope slow motion and a missed render frame.
## Milliseconds, alternating rest and pulse, with no repeat.
const SHOT := [0, 22]
const HIT := [0, 22, 55, 13, 52, 13]
const LAND := [0, 29]
const RESULT := [0, 65]

var _motor
var enabled := true
var focused := true
var available: bool:
	get:
		return _motor != null


func _init() -> void:
	if not Engine.has_singleton("AndroidRuntime"):
		return
	var context = Engine.get_singleton("AndroidRuntime").getApplicationContext()
	if context:
		var motor = context.getSystemService("vibrator")
		if motor and motor.hasVibrator():
			_motor = motor


func play(pattern: Array) -> void:
	if available and enabled and focused:
		# Android's long[] overload works from the minimum supported API.
		_motor.vibrate(PackedInt64Array(pattern), -1)


func cancel() -> void:
	if available:
		_motor.cancel()
