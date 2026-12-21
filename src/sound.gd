extends Node
## The continuous score, location ambience, rain and pursuit pulse run independently.
## A local bus limits simultaneous impacts without changing the master mix.
const OUD := preload("res://audio/oud.ogg")
const WIND := preload("res://audio/wind.ogg")
const HARBOR := preload("res://audio/harbor.ogg")
const CITY := preload("res://audio/city.ogg")
const PURSUIT := preload("res://audio/pursuit.ogg")
const RAIN := preload("res://audio/rain.ogg")
const TOKYO := preload("res://audio/tokyo.ogg")
const JET := preload("res://audio/tokyo_jet.ogg")
const Airliner = preload("res://missions/tokyo/airliner.gd")
const JET_LAG := 1.65
const RECORD := preload("res://audio/tokyo_record.ogg")
const NEON := preload("res://audio/neon.ogg")
const BREATH := preload("res://audio/breath.ogg")
const CRACKS := [
	preload("res://audio/report_a.ogg"),
	preload("res://audio/report_b.ogg"),
	preload("res://audio/report_c.ogg")
]
const TAILS := {
	HARBOR: preload("res://audio/report_port.ogg"),
	WIND: preload("res://audio/report_roof.ogg"),
	CITY: preload("res://audio/report_city.ogg"),
	TOKYO: preload("res://audio/report_tokyo.ogg"),
}
const CUES := {
	"vent": preload("res://audio/tokyo_vent.ogg"),
	"broth": preload("res://audio/tokyo_broth.ogg"),
	"needle": preload("res://audio/tokyo_needle.ogg"),
	"soda": preload("res://audio/tokyo_soda.ogg"),
	"puddle": preload("res://audio/tokyo_puddle.ogg"),
	"crows": preload("res://audio/tokyo_crows.ogg"),
	"chime_a": preload("res://audio/tokyo_chime_a.ogg"),
	"chime_b": preload("res://audio/tokyo_chime_b.ogg"),
	"thunder": preload("res://audio/tokyo_thunder.ogg"),
	# A stray round landing across the bay: steel rings, glass breaks.
	"tink": preload("res://audio/tokyo_tink.ogg"),
	"pop": preload("res://audio/tokyo_pop.ogg"),
	"crossing": preload("res://audio/crossing.ogg"),
	"hounds": preload("res://audio/hounds.ogg"),
	"pigeons": preload("res://audio/pigeons.ogg"),
	"ladder": preload("res://audio/ladder.ogg"),
	"puncture": preload("res://audio/puncture.ogg"),
	"radiator": preload("res://audio/radiator.ogg"),
	"wicker": preload("res://audio/wicker.ogg"),
	"orange": preload("res://audio/orange.ogg"),
	"rail": preload("res://audio/rail.ogg"),
	"ring": preload("res://audio/ring.ogg"),
	"watch_bell": preload("res://audio/watch_bell.ogg"),
	"match": preload("res://audio/match.ogg"),
	"breaker": preload("res://audio/breaker.ogg"),
	"ready": preload("res://audio/ready.ogg"),
	"seal": preload("res://audio/seal.ogg"),
	"detected": preload("res://audio/detected.ogg"),
	"blackout": preload("res://audio/blackout.ogg"),
	"step": preload("res://audio/step.ogg"),
	"engine": preload("res://audio/engine.ogg"),
	"spill": preload("res://audio/spill.ogg"),
	"cloth": preload("res://audio/cloth.ogg"),
	"fade": preload("res://audio/fade.ogg"),
	"shot": CRACKS[0],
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
	"prop_case": preload("res://audio/prop_case.ogg"),
	"prop_news": preload("res://audio/prop_news.ogg"),
	"prop_tea": preload("res://audio/prop_tea.ogg"),
}
const STEPS := [CUES["step"], preload("res://audio/step2.ogg"), preload("res://audio/step3.ogg")]
const VOICES := 8
const FOOT_VOICES := 3
# One dedicated channel lets the ending ring underneath controls and debris.
const RESULT_VOICE := VOICES + FOOT_VOICES
# A passing train takes five seconds. Keep the wheel rhythm under ricochets.
const RAIL_VOICE := RESULT_VOICE + 1
# Keep overlapping initial cracks and their tails away from the impact pool.
const SHOT_VOICE := RAIL_VOICE + 1
const SHOT_VOICES := 4
# The radiator vents over several shots. Impacts cannot steal its tail.
const RADIATOR_VOICE := SHOT_VOICE + SHOT_VOICES
const FIXED_PITCH := [
	"crossing", "win", "lose", "click", "scope", "fade", "ready", "seal", "detected", "rail", "ring", "watch_bell",
	"chime_a", "chime_b", "radiator"
]
const LEVELS := {
	"hounds": -1.5,
	"pigeons": 1.,
	"crows": .5,
	"chime_a": -6.,
	"chime_b": -6.,
	"thunder": -1.,
	"puncture": 2.,
	"radiator": -1.,
	"wicker": 1.,
	"orange": 1.5,
	"rail": 2.,
	"ring": 1.,
	"match": 3.,
	"breaker": 1.,
	"glass": -2.,
	"crate": -1.5,
	"pot": -1.,
	"bolt": 2.,
	"scope": 2.,
	"engine": 2.,
	"cloth": 2.,
	"seal": 1.5,
	"click": 2.,
	"water": -1.5,
	"fade": -2.
}

var _bus: StringName
var _weather: StringName
var _shop: StringName
var _panner := AudioEffectPanner.new()
var _record_alive := true
var _record_volume := 1.
var _record_pan := 0.
var _shelf := AudioEffectHighShelfFilter.new()
var _breath: AudioStreamPlayer
var _chest: StringName
var _pulse_filter: AudioEffectLowPassFilter
var _hum: AudioStreamPlayer
var _jets: Array[AudioStreamPlayer2D] = []
var _jet_gain := PackedFloat32Array()
var _jet_quiet := 0.
var _neon := 1.
var _glow := 1.
var _focus := 0.
var _distance := 0.
var _rate := 1.
var _shots: Array[AudioStreamSynchronized] = []
var _last_crack := -1
var _shot_voice := 0
var _music: AudioStreamPlayer
var _location: AudioStreamPlayer
var _drums: AudioStreamPlayer
var _rain: AudioStreamPlayer
var _rain_level := 0.
var _wet := false
var _effects: Array[AudioStreamPlayer2D] = []
var _next := 0
var _step := 0
var _unlocked := false
var _started := false
var _muted := false
var _paused := false
var _ended := false
var _pursuit := false
var _fade := 0.
var _tension := 0.
var _duck := 0.
var _entry := 0.
var _resolve := 0.
var _pulse_bar := 0
var _last_sole := -1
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
	# Only sounds in the street (including the shop record) pass through the lens.
	_weather = "Weather %d" % get_instance_id()
	index = AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(index, _weather)
	AudioServer.set_bus_send(index, _bus)
	_shelf.cutoff_hz = 1380.
	_shelf.gain = 1.
	AudioServer.add_bus_effect(index, _shelf)
	_shop = "Shop %d" % get_instance_id()
	index = AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(index, _shop)
	AudioServer.set_bus_send(index, _weather)
	AudioServer.add_bus_effect(index, _panner)
	_music = _bed(OUD)
	_music.bus = _shop
	_location = _bed(HARBOR, true)
	_drums = _bed(PURSUIT)
	_rain = _bed(RAIN, true)
	_hum = _bed(NEON, true)
	_breath = _bed(BREATH)
	_load_reports(HARBOR)
	# Frequent footsteps must never replace a shot tail or a result cue.
	for i in RADIATOR_VOICE + 1:
		_effects.append(_voice(_bus))
	set_process(false)


func _voice(bus: StringName) -> AudioStreamPlayer2D:
	var player := AudioStreamPlayer2D.new()
	player.attenuation = 0.
	player.max_distance = 32768.
	player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	player.bus = bus
	add_child(player)
	return player


# The two layers start on the same audio frame, even when the next
# rendered frame is late. Every location keeps its own early reflections.
func _load_reports(track: AudioStream) -> void:
	_shots.clear()
	for crack in CRACKS:
		var pair := AudioStreamSynchronized.new()
		pair.stream_count = 2
		pair.set_sync_stream(0, crack)
		pair.set_sync_stream(1, TAILS[track])
		_shots.append(pair)


func _bed(track: AudioStream, outside := false) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = track
	player.volume_db = -80.
	player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	player.bus = _weather if outside else _bus
	add_child(player)
	return player


# Release playback on the first gesture, including in a web build.
func unseal() -> void:
	# A gesture still grants audio access when a profile starts muted. Defer
	# opening Vorbis streams until the player actually turns the sound on.
	_unlocked = true
	if _started or _muted:
		return
	_started = true
	_open_beds()
	set_process(true)


func _open_beds() -> void:
	for bed in [_music, _location]:
		if not bed.playing:
			bed.play()
		bed.stream_paused = _paused or _muted
	if _wet:
		_rain.play()
		_rain.stream_paused = _paused or _muted
	if _location.stream == TOKYO:
		_hum.play()
		_hum.stream_paused = _paused or _muted


## A location change reuses the same ambient voice and never starts the score twice.
func set_rooftop(active: bool, city := false, tokyo := false) -> void:
	var track := TOKYO if tokyo else (CITY if city else (WIND if active else HARBOR))
	# reset() temporarily restores the harbor ambience. Choose the score
	# separately so replays in Tokyo keep spinning the same record.
	var score := RECORD if tokyo else OUD
	if _music.stream != score:
		_music.stop()
		_music.volume_db = -80.
		_music.stream = score
		_fade = 0.
		if _started:
			_music.play()
			_music.stream_paused = _paused or _muted
	if _location.stream == track:
		return
	_location.stop()
	_location.volume_db = -80.
	_location.stream = track
	_load_reports(track)
	_hum.stop()
	_hum.volume_db = -80.
	_clear_sky()
	if track == TOKYO and _started:
		_hum.play()
		_hum.stream_paused = _paused or _muted
	_entry = 0.
	if _started:
		_location.play()
		_location.stream_paused = _paused or _muted


## A mission can request rain before the browser's first touch unlocks audio.
func set_rain(enabled: bool, strength := 1.) -> void:
	# Moving between rainy contracts changes the mix without restarting
	# the bed or interrupting the current bar.
	_rain_level = clampf((strength - 1.) * 16., -9., 2.)
	_rain.pitch_scale = clampf(1. + (strength - 1.) * .43, .87, 1.1)
	if enabled == _wet:
		return
	_wet = enabled
	if not _started:
		return
	if enabled:
		_rain.play()
		_rain.stream_paused = _paused or _muted
	else:
		_rain.stop()
		_rain.volume_db = -80.


func neon(level: float) -> void:
	_neon = clampf(level, 0., 1.)


# Use the stage timetable delayed by the travel of sound across the bay.
# A late start, a replay or a slow scope move needs no delayed callbacks.
func aircraft(t: float, to_screen: Transform2D, active: bool) -> void:
	if not active or _ended or _location.stream != TOKYO:
		_clear_sky()
		return
	if not _started or _muted or _paused:
		return
	var heard := t - JET_LAG
	var centre := get_viewport().get_visible_rect().get_center()
	_jet_gain.fill(0.)
	for leg in Airliner.flights(heard):
		var nose: Vector2 = leg.nose
		var offset := (to_screen * nose - centre) / centre
		var edge := maxf(absf(offset.x), absf(offset.y))
		# Let a little sound reach past the frame and the stair tower.
		var level := (1. - smoothstep(.72, 1.22, edge)) * (1. - smoothstep(478., 590., nose.x))
		var service: int = leg.service
		var plan: Array = Airliner.SERVICES[service]
		var age := fposmod(heard - float(plan[4]), Airliner.PERIOD)
		var duration: float = plan[0].distance_to(plan[1]) / plan[3]
		level *= smoothstep(0., 7., minf(age, duration - age))
		level *= float(leg.scale) * (.34 + .66 * exp(-pow((nose.x - 265.) / 172., 2.)))
		if level < .001:
			continue
		if _jets.is_empty():
			for i in Airliner.SERVICES.size():
				var voice := _voice(_weather)
				voice.stream = JET
				_jets.append(voice)
				_jet_gain.append(0.)
		_jet_gain[service] = level
		var jet := _jets[service]
		var x := centre.x * (1. + .55 * clampf(offset.x, -1., 1.))
		jet.global_position = jet.get_canvas_transform().affine_inverse() * Vector2(x, centre.y)
		# The departure runs hotter. Each service drops gently in pitch as it passes.
		var along: float = (nose.x - 265.) * leg.heading.x
		jet.pitch_scale = (.98 if leg.arriving else 1.08) - .07 * smoothstep(-115., 115., along)
		if not jet.playing:
			jet.volume_db = -80.
			jet.play(fposmod(age + service * 3.17, JET.get_length()))
	for i in _jets.size():
		if _jet_gain[i] == 0. and _jets[i].playing:
			_jets[i].stop()


func _clear_sky() -> void:
	_jet_quiet = 0.
	_jet_gain.fill(0.)
	for jet in _jets:
		if jet.playing:
			jet.stop()


func radio(alive: bool, pan: float) -> void:
	_record_alive = alive
	_record_pan = clampf(pan, -1., 1.)


func focus(zoom: float, held := 0.) -> void:
	# Equal changes per octave, driven by the moving lens, not the zoom button.
	_distance = log(clampf(zoom, 1., 4.)) / log(4.)
	_rate = lerpf(1., .62, clampf((zoom - 1.) / 3., 0., 1.))
	# The scope recording already contains a two-part heartbeat at 83 and
	# 112 Hz. Roll off the air above it without restarting that pulse.
	if held > 0. and not _pulse_filter:
		_chest = "Pulse %d" % get_instance_id()
		var index := AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(index, _chest)
		AudioServer.set_bus_send(index, _bus)
		_pulse_filter = AudioEffectLowPassFilter.new()
		_pulse_filter.db = AudioEffectFilter.FILTER_24DB
		AudioServer.add_bus_effect(index, _pulse_filter)
		_breath.bus = _chest
	if _pulse_filter:
		_pulse_filter.cutoff_hz = 20000. * pow(.011, held)


func _listen(delta: float) -> void:
	# Gain is unity at 1x. Keep the filter fitted while its response glides
	# to avoid bus routing changes or a discontinuity on rapid zoom reversals.
	var target := 0. if _ended else _distance
	if target == _focus:
		return
	var quiet := _focus == 0.
	_focus = move_toward(_focus, target, minf(delta, .05) * 4.5)
	_shelf.gain = db_to_linear(-14. * _focus)
	if _focus == 0.:
		_breath.volume_db = -80.
		_breath.stream_paused = true
	elif quiet:
		if _breath.stream_paused:
			_breath.stream_paused = false
		else:
			_breath.play()


func _process(delta: float) -> void:
	if _paused or _muted:
		return
	_listen(delta)
	_fade = move_toward(_fade, 1., delta * 2.8)
	_entry = move_toward(_entry, 1., delta * 2.3)
	_resolve = move_toward(_resolve, 1. if _ended else 0., delta * 4.7)
	if _ended:
		# Preserve the impact if it ended the round, then retire the long
		# pressure wash beneath the result phrase.
		var vent := _effects[RADIATOR_VOICE]
		if vent.playing:
			vent.volume_db -= delta * 63.
			if vent.volume_db < -36.:
				vent.stop()
				vent.stream = null
	_duck = move_toward(_duck, 0., delta * 1.23)
	var run := _pursuit and not _ended
	if run and not _drums.playing:
		# Start on a different stable two-bar phrase each pursuit (8 × 220 ms).
		_drums.play(_pulse_bar * 1.76)
		_pulse_bar = (_pulse_bar + 2) % 8
	_tension = move_toward(_tension, 1. if run else 0., delta * (3.3 if run else 3.8))
	if _tension == 0. and _drums.playing:
		_drums.stop()
	# Leave a short gap in the music for the report and its first returns.
	var gain := linear_to_db(maxf(_fade, .0001))
	_music.volume_db = gain - 17. * _tension - 7. * _duck - 16. * _resolve
	# Leave space for the muted brass phrase baked into the street ambience.
	if _location.stream == CITY:
		_music.volume_db -= 4.
	var ambient := linear_to_db(maxf(_entry, .0001)) - 2. * _tension - 4. * _duck - 3. * _resolve
	ambient -= 6. * _focus
	if _focus > 0.:
		_breath.volume_db = linear_to_db(maxf(.0001, _focus * _fade)) + 1.5 - 6. * _duck
	# Only the source in the scene goes quiet. The weather, pursuit
	# percussion and timed reactions must survive a broken set.
	_record_volume = move_toward(_record_volume, float(_record_alive), delta * 6.)
	_panner.pan = move_toward(_panner.pan, _record_pan * .57, delta * 4.)
	_music.volume_db += linear_to_db(maxf(.0001, _record_volume)) - 5. * _focus
	if _record_volume == 0. and _music.playing:
		_music.stop()
	if _location.stream == TOKYO:
		_glow = move_toward(_glow, _neon, delta * 6.)
		_hum.volume_db = ambient + linear_to_db(maxf(_glow, .0001))
		# Both engines together stay beneath the rain. Leave extra space for
		# the entire platform phrase or thunder roll and ease back in.
		_jet_quiet = maxf(0., _jet_quiet - delta)
		var sky := ambient + _rain_level - 5.5 - 11. * smoothstep(0., .85, _jet_quiet)
		for i in _jets.size():
			if _jet_gain[i] > 0.:
				_jets[i].volume_db = sky + linear_to_db(_jet_gain[i])
	_location.volume_db = ambient - (4. if _wet else 1.)
	if _wet:
		_rain.volume_db = ambient + .6 + _rain_level
	_drums.volume_db = linear_to_db(maxf(_tension * _fade, .0001)) - 1.7 - 4. * _duck


func play(cue: String, pan := 0.) -> void:
	if not _unlocked or not CUES.has(cue):
		return
	if _ended and cue in [
		"hounds", "pigeons", "crows", "prop_case", "prop_news", "prop_tea",
		"radiator", "wicker", "orange", "spill", "tink", "pop"
	]:
		return
	if cue == "shot":
		_duck = 1.
	elif cue == "detected":
		_duck = maxf(_duck, .63)
	elif cue == "win" or cue == "lose":
		_ended = true
		_pursuit = false
		_clear_sky()
	if _muted or (_paused and cue != "click"):
		return
	var voice := _next
	var sample: AudioStream = CUES[cue]
	if cue in ["chime_a", "chime_b", "thunder"]:
		_jet_quiet = maxf(_jet_quiet, sample.get_length() + .65)
	if cue == "shot":
		voice = SHOT_VOICE + _shot_voice
		_shot_voice = (_shot_voice + 1) % SHOT_VOICES
		_last_crack = (_last_crack + _rng.randi_range(1, CRACKS.size() - 1)) % CRACKS.size()
		sample = _shots[_last_crack]
	elif cue in ["win", "lose"]:
		voice = RESULT_VOICE
	elif cue == "rail":
		voice = RAIL_VOICE
	elif cue == "radiator":
		voice = RADIATOR_VOICE
	elif cue == "step" or cue == "puddle":
		if _ended:
			return
		voice = VOICES + _step % FOOT_VOICES
		if cue == "step":
			_last_sole = (_last_sole + _rng.randi_range(1, STEPS.size() - 1)) % STEPS.size()
			sample = STEPS[_last_sole]
		_step += 1
	else:
		_next = (_next + 1) % VOICES
	var player := _effects[voice]
	# Use the listener's viewport as the panning reference even while zoomed.
	var view := get_viewport().get_visible_rect()
	var p := view.get_center() + Vector2.RIGHT * clampf(pan, -1., 1.) * view.size.x * .46
	player.global_position = player.get_canvas_transform().affine_inverse() * p
	player.stream = sample
	# Centre-panned 2D voices lose 6 dB versus the stereo beds.
	player.volume_db = 4.25 + float(LEVELS.get(cue, 0.))
	if cue == "step":
		player.volume_db = _rng.randf_range(4.2, 6.5)
	player.pitch_scale = 1. if cue in FIXED_PITCH else _rng.randf_range(.96, 1.045)
	if cue == "puddle":
		player.pitch_scale = _rng.randf_range(.85, 1.16)
	if cue == "bolt":
		player.pitch_scale = _rate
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
		if not active and _unlocked and not _started:
			unseal()
		_hold()


func _hold() -> void:
	if not _started:
		return
	for bed in [_music, _location, _drums, _rain, _hum]:
		bed.stream_paused = _paused or _muted
	for jet in _jets:
		jet.stream_paused = _paused or _muted
	if _focus > 0.:
		_breath.stream_paused = _paused or _muted
	for player in _effects:
		if _muted:
			player.stop()
			player.stream = null
		else:
			player.stream_paused = _paused


func _stop_tracks(keep_score := false) -> void:
	_clear_sky()
	for bed in [_music, _location, _drums, _rain, _hum, _breath]:
		if keep_score and bed == _music:
			continue
		bed.stop()
		bed.stream_paused = false
		bed.volume_db = -80.
	for player in _effects:
		player.stop()
		player.stream_paused = false
		player.stream = null


func reset() -> void:
	# Replays continue through the score instead of repeating its first phrase.
	_stop_tracks(true)
	_location.stream = HARBOR
	_load_reports(HARBOR)
	_neon = 1.
	_glow = 1.
	_record_alive = true
	_record_volume = 1.
	_record_pan = 0.
	_panner.pan = 0.
	_shelf.gain = 1.
	_focus = 0.
	_distance = 0.
	_rate = 1.
	_entry = 0.
	_wet = false
	_paused = false
	_pursuit = false
	_ended = false
	_duck = 0.
	_tension = 0.
	_next = 0
	_step = 0
	if _started:
		_open_beds()


func _exit_tree() -> void:
	_stop_tracks()
	if _pulse_filter:
		var index := AudioServer.get_bus_index(_chest)
		if index > 0:
			AudioServer.remove_bus(index)
	var shop := AudioServer.get_bus_index(_shop)
	if shop > 0:
		AudioServer.remove_bus(shop)
	var outside := AudioServer.get_bus_index(_weather)
	if outside > 0:
		AudioServer.remove_bus(outside)
	var bus_id := AudioServer.get_bus_index(_bus)
	if bus_id > 0:
		AudioServer.remove_bus(bus_id)
