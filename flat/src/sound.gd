extends Node
## The oud in the coffee house, the night round it, and whatever a round hits.
## Shared with the main game's sound, cut down to one street.
const OUD := preload("res://audio/oud.ogg")
const NIGHT := preload("res://audio/harbor.ogg")
const PURSUIT := preload("res://audio/pursuit.ogg")
const BREATH := preload("res://audio/breath.ogg")
const TAIL := preload("res://audio/report_port.ogg")
const CRACKS := [preload("res://audio/report_a.ogg"), preload("res://audio/report_b.ogg"), preload("res://audio/report_c.ogg")]
const STEPS := [preload("res://audio/step.ogg"), preload("res://audio/step2.ogg"), preload("res://audio/step3.ogg")]
## Cue: recording, level in decibels, pitch.
const CUES := {
	"shot": [CRACKS[0], 0., 1.],
	"bolt": [preload("res://audio/bolt.ogg"), 2., 1.],
	"scope": [preload("res://audio/scope.ogg"), 2., 1.],
	"click": [preload("res://audio/click.ogg"), 2., 1.],
	"cloth": [preload("res://audio/cloth.ogg"), 2., 1.],
	"hat": [preload("res://audio/cloth.ogg"), 1., 1.28],
	"crock": [preload("res://audio/pot.ogg"), -4., 1.36],
	"box": [preload("res://audio/wood.ogg"), -1., 1.12],
	"fade": [preload("res://audio/fade.ogg"), -2., 1.],
	"seal": [preload("res://audio/seal.ogg"), 1.5, 1.],
	"win": [preload("res://audio/win.ogg"), 0., 1.],
	"lose": [preload("res://audio/lose.ogg"), 0., 1.],
	"body": [preload("res://audio/body.ogg"), 0., 1.],
	"lamp": [preload("res://audio/glass.ogg"), -2., .88],
	"glass": [preload("res://audio/glass.ogg"), -7., 1.34],
	"pot": [preload("res://audio/pot.ogg"), -1., 1.],
	"letter": [preload("res://audio/paper.ogg"), 1., 1.],
	"rope": [preload("res://audio/rope.ogg"), 1., 1.],
	"wood": [preload("res://audio/wood.ogg"), 0., 1.],
	"crate": [preload("res://audio/wood.ogg"), 0., .84],
	"stone": [preload("res://audio/stone.ogg"), 0., 1.],
	"metal": [preload("res://audio/metal.ogg"), 0., 1.],
	"brass": [preload("res://audio/metal.ogg"), -5., 1.42],
	"clatter": [preload("res://audio/metal.ogg"), -8., 1.2],
	"crash": [preload("res://audio/crate.ogg"), -1., .92],
	"gate": [preload("res://audio/metal.ogg"), 2., .56],
	"thud": [preload("res://audio/crate.ogg"), -3., .66],
	"rattle": [preload("res://audio/metal.ogg"), -9., .80],
	"doves": [preload("res://audio/pigeons.ogg"), 1., 1.],
}
const STEADY := ["win", "lose", "click", "scope", "fade", "seal"]
const VOICES := 8
const FEET := 3
const RESULT := VOICES + FEET
const SHOT := RESULT + 1
const SHOTS := 4

var _bus: StringName
var _street: StringName
var _house: StringName
var _pan := AudioEffectPanner.new()
var _shelf := AudioEffectHighShelfFilter.new()
var _reports: Array[AudioStreamSynchronized] = []
var _oud: AudioStreamPlayer
var _night: AudioStreamPlayer
var _drums: AudioStreamPlayer
var _breath: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer2D] = []
var _next := 0
var _foot := 0
var _shot := 0
var _last_crack := 0
var _last_sole := 0
var _open := false
var _started := false
var _muted := false
var _paused := false
var _over := false
var _chase := false
var _fade := 0.
var _tension := 0.
var _duck := 0.
var _hush := 0.
var _far := 0.
var _focus := 0.
var _rate := 1.
var _where := 0.
var _bar := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_bus = _add_bus("Flat", &"Master")
	var limit := AudioEffectHardLimiter.new()
	limit.ceiling_db = -1.25
	AudioServer.add_bus_effect(AudioServer.get_bus_index(_bus), limit)
	# Only the street itself is heard through the lens.
	_street = _add_bus("Street", _bus)
	_shelf.cutoff_hz = 1380.
	_shelf.gain = 1.
	AudioServer.add_bus_effect(AudioServer.get_bus_index(_street), _shelf)
	_house = _add_bus("House", _street)
	AudioServer.add_bus_effect(AudioServer.get_bus_index(_house), _pan)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(_bus), _muted)
	_oud = _bed(OUD, _house)
	_night = _bed(NIGHT, _street)
	_drums = _bed(PURSUIT, _bus)
	_breath = _bed(BREATH, _bus)
	for crack in CRACKS:
		var pair := AudioStreamSynchronized.new()
		pair.stream_count = 2
		pair.set_sync_stream(0, crack)
		pair.set_sync_stream(1, TAIL)
		_reports.append(pair)
	for i in SHOT + SHOTS:
		var voice := AudioStreamPlayer2D.new()
		voice.attenuation = 0.
		voice.max_distance = 32768.
		voice.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		voice.bus = _bus
		add_child(voice)
		_voices.append(voice)
	set_process(false)


func _add_bus(called: String, into: StringName) -> StringName:
	var index := AudioServer.bus_count
	var id := StringName("%s %d" % [called, get_instance_id()])
	AudioServer.add_bus()
	AudioServer.set_bus_name(index, id)
	AudioServer.set_bus_send(index, into)
	return id


func _bed(track: AudioStream, bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = track
	player.volume_db = -80.
	player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	player.bus = bus
	add_child(player)
	return player


## Sound may only start on a touch, in a browser at least.
func unseal() -> void:
	_open = true
	if _started or _muted:
		return
	_started = true
	_oud.play()
	_night.play()
	_hold()
	set_process(true)


func reset() -> void:
	# The oud plays on from one round to the next.
	for voice in _voices:
		voice.stop()
		voice.stream_paused = false
	_drums.stop()
	_chase = false
	_over = false
	_paused = false
	_tension = 0.
	_duck = 0.
	_far = 0.
	_rate = 1.
	_hold()


## The lens brings the picture near and pushes the sound of the street away.
func focus(zoom: float, house: float) -> void:
	_far = log(clampf(zoom, 1., 4.)) / log(4.)
	_rate = lerpf(1., .62, clampf((zoom - 1.) / 3., 0., 1.))
	_where = clampf(house, -1., 1.)


func chase(on: bool) -> void:
	_chase = on


func pause(on: bool) -> void:
	_paused = on
	_hold()


func mute(on: bool) -> void:
	_muted = on
	if not is_node_ready():
		return
	AudioServer.set_bus_mute(AudioServer.get_bus_index(_bus), on)
	if not on and _open:
		unseal()
	_hold()


func _hold() -> void:
	if not _started:
		return
	for bed in [_oud, _night, _drums, _breath]:
		bed.stream_paused = _paused or _muted
	for voice in _voices:
		voice.stream_paused = _paused or _muted


func _process(dt: float) -> void:
	if _paused or _muted:
		return
	_fade = move_toward(_fade, 1., dt * 1.6)
	_duck = move_toward(_duck, 0., dt * 1.23)
	_hush = move_toward(_hush, float(_over), dt * 2.4)
	_focus = move_toward(_focus, 0. if _over else _far, dt * 4.5)
	_shelf.gain = db_to_linear(-14. * _focus)
	if _focus > 0. and not _breath.playing:
		_breath.play()
	_breath.volume_db = linear_to_db(maxf(.0001, _focus * _fade)) + 1.5 - 6. * _duck
	if _focus == 0. and _breath.playing:
		_breath.stop()
	var run := _chase and not _over
	if run and not _drums.playing:
		_drums.play(_bar * 1.76)
		_bar = (_bar + 2) % 8
	_tension = move_toward(_tension, float(run), dt * 3.4)
	if _tension == 0. and _drums.playing:
		_drums.stop()
	var full := linear_to_db(maxf(_fade, .0001))
	_pan.pan = move_toward(_pan.pan, _where * .6, dt * 4.)
	_oud.volume_db = full - 1.5 - 12. * _tension - 7. * _duck - 9. * _hush - 4. * _focus
	_night.volume_db = full - 3. - 2. * _tension - 4. * _duck - 3. * _hush - 6. * _focus
	_drums.volume_db = linear_to_db(maxf(_tension * _fade, .0001)) - 2.5 - 4. * _duck


## `pan` runs from -1 on the left to 1 on the right.
func play(cue: String, pan := 0., gain := 0., pitch := 1.) -> void:
	if not _open or _muted or (_paused and cue != "click"):
		return
	if cue == "win" or cue == "lose":
		_over = true
		_chase = false
	var row: Array = CUES.get(cue, CUES["stone"])
	var stream: AudioStream = row[0]
	var voice := _next
	match cue:
		"shot":
			_duck = 1.
			voice = SHOT + _shot
			_shot = (_shot + 1) % SHOTS
			_last_crack = (_last_crack + _rng.randi_range(1, CRACKS.size() - 1)) % CRACKS.size()
			stream = _reports[_last_crack]
		"win", "lose":
			voice = RESULT
		_:
			_next = (_next + 1) % VOICES
	_sound(voice, stream, pan, float(row[1]) + gain, float(row[2]) * pitch * (_rate if cue == "bolt" else 1. if cue in STEADY else _rng.randf_range(.96, 1.045)))


## A footfall. They keep to voices of their own, under everything else.
func step(pan: float, gain: float) -> void:
	if not _open or _muted or _paused or _over:
		return
	_last_sole = (_last_sole + _rng.randi_range(1, STEPS.size() - 1)) % STEPS.size()
	_foot = (_foot + 1) % FEET
	_sound(VOICES + _foot, STEPS[_last_sole], pan, gain + _rng.randf_range(-1.2, 1.2), _rng.randf_range(.94, 1.06))


func _sound(voice: int, stream: AudioStream, pan: float, gain: float, pitch: float) -> void:
	var player := _voices[voice]
	var view := get_viewport().get_visible_rect()
	player.global_position = player.get_canvas_transform().affine_inverse() * (view.get_center() + Vector2(clampf(pan, -1., 1.) * view.size.x * .46, 0.))
	player.stream = stream
	player.volume_db = 4.25 + gain
	player.pitch_scale = pitch
	player.stream_paused = false
	player.play()


func _exit_tree() -> void:
	for player in [_oud, _night, _drums, _breath] + _voices:
		player.stop()
		player.stream = null
	for id in [_house, _street, _bus]:
		var index := AudioServer.get_bus_index(id)
		if index > 0:
			AudioServer.remove_bus(index)
