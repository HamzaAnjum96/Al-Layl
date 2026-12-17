extends Node
## The score, water and pursuit pulse have independent loop lengths.
## A local bus limits simultaneous impacts without changing the master mix.
const OUD := preload("res://audio/oud.ogg")
const HARBOR := preload("res://audio/harbor.ogg")
const PURSUIT := preload("res://audio/pursuit.ogg")
const CUES := {
	"shot": preload("res://audio/shot.ogg"),
	"bolt": preload("res://audio/bolt.ogg"),
	"scope": preload("res://audio/scope.ogg"),
	"metal": preload("res://audio/metal.ogg"),
	"pot": preload("res://audio/pot.ogg"),
	"rope": preload("res://audio/rope.ogg"),
	"crate": preload("res://audio/crate.ogg"),
	"water": preload("res://audio/water.ogg"),
	"glass": preload("res://audio/glass.ogg"),
	"stone": preload("res://audio/stone.ogg"),
	"wood": preload("res://audio/wood.ogg"),
	"alert": preload("res://audio/alert.ogg"),
	"paper": preload("res://audio/paper.ogg"),
	"win": preload("res://audio/win.ogg"),
	"lose": preload("res://audio/lose.ogg"),
	"body": preload("res://audio/body.ogg"),
	"click": preload("res://audio/click.ogg"),
}
const VOICES := 8

var _bus: StringName
var _music: AudioStreamPlayer
var _water: AudioStreamPlayer
var _drums: AudioStreamPlayer
var _effects: Array[AudioStreamPlayer2D] = []
var _next := 0
var _started := false
var _muted := false
var _paused := false
var _ended := false
var _pursuit := false
var _fade := 0.
var _tension := 0.
var _duck := 0.
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_bus = "Port %d" % get_instance_id()
	var index := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(index, _bus)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.25
	AudioServer.add_bus_effect(index, limiter)
	AudioServer.set_bus_mute(index, _muted)
	_music = _bed(OUD)
	_water = _bed(HARBOR)
	_drums = _bed(PURSUIT)
	for i in VOICES:
		var player := AudioStreamPlayer2D.new()
		player.attenuation = 0.
		player.max_distance = 32768.
		# Centre-panned 2D voices lose 6 dB versus the stereo beds.
		player.volume_db = 4.25
		player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		player.bus = _bus
		_effects.append(player)
		add_child(player)
	set_process(false)

func _bed(track: AudioStream) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = track
	player.volume_db = -80.
	player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	player.bus = _bus
	add_child(player)
	return player

# Release playback on the first gesture, including in a web build.
func unseal() -> void:
	if _started:
		return
	_started = true
	for bed in [_music, _water]:
		bed.play()
		bed.stream_paused = _paused or _muted
	set_process(true)

func _process(delta: float) -> void:
	if _paused or _muted:
		return
	_fade = move_toward(_fade, 1., delta * 2.8)
	_duck = move_toward(_duck, 0., delta * 1.23)
	var run := _pursuit and not _ended
	if run and not _drums.playing:
		_drums.play()
	_tension = move_toward(_tension, 1. if run else 0., delta * (2.25 if run else 1.4))
	if _tension == 0. and _drums.playing:
		_drums.stop()
	# Leave a short gap in the music for the report and its first returns.
	var gain := linear_to_db(maxf(_fade, .0001))
	_music.volume_db = gain - 21.*_tension - 6.*_duck - (15. if _ended else 0.)
	_water.volume_db = gain - 1. - 3.*_tension - 3.*_duck
	_drums.volume_db = linear_to_db(maxf(_tension*_fade, .0001)) - 1.7 - 4.*_duck

func play(cue: String, pan := 0.) -> void:
	if not _started or not CUES.has(cue):
		return
	if cue == "shot":
		_duck = 1.
	elif cue == "win" or cue == "lose":
		_ended = true
		_pursuit = false
	if _muted or (_paused and cue != "click"):
		return
	var player := _effects[_next]
	_next = (_next + 1) % VOICES
	# Use the listener's viewport as the panning reference even while zoomed.
	var view := get_viewport().get_visible_rect()
	var p := view.get_center() + Vector2.RIGHT * clampf(pan, -1., 1.) * view.size.x * .46
	player.global_position = player.get_canvas_transform().affine_inverse() * p
	player.stream = CUES[cue]
	player.pitch_scale = 1. if cue in ["win","lose","click","scope"] else _rng.randf_range(.96,1.045)
	player.stream_paused = false
	player.play()

func chase(active: bool) -> void:
	_pursuit = active

func pause_scene(active: bool) -> void:
	_paused = active
	_hold()

func mute(active: bool) -> void:
	_muted = active
	if is_node_ready():
		AudioServer.set_bus_mute(AudioServer.get_bus_index(_bus), active)
		_hold()

func _hold() -> void:
	if not _started:
		return
	for bed in [_music, _water, _drums]:
		bed.stream_paused = _paused or _muted
	for player in _effects:
		if _muted:
			player.stop()
		else:
			player.stream_paused = _paused

func reset() -> void:
	_pursuit = false
	_ended = false
	_duck = 0.
	_tension = 0.
	_drums.stop()
	_drums.volume_db = -80.
	for player in _effects:
		player.stop()
	pause_scene(false)

func _exit_tree() -> void:
	var bus_id := AudioServer.get_bus_index(_bus)
	if bus_id > 0:
		AudioServer.remove_bus(bus_id)
