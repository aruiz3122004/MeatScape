class_name ChaseAudio
extends Node
## Procedural suspense & chase music controller.
## Plays a low tense drone/heartbeat when enemies investigate/search,
## and fades in an urgent pounding chase track whenever any enemy chases the player.

static var _chase_cache: AudioStreamWAV = null
static var _tension_cache: AudioStreamWAV = null
static var _dread_cache: AudioStreamWAV = null

var _chase_player: AudioStreamPlayer = null
var _tension_player: AudioStreamPlayer = null
var _dread_player: AudioStreamPlayer = null
var _check_timer: float = 0.0
var _chase_vol_target: float = -40.0
var _tension_vol_target: float = -40.0
var _dread_vol_target: float = -40.0
var _chase_vol: float = -40.0
var _tension_vol: float = -40.0
var _dread_vol: float = -40.0

static func warm_cache() -> void:
	if _chase_cache == null:
		_chase_cache = _build_chase_loop()
	if _tension_cache == null:
		_tension_cache = _build_tension_loop()
	if _dread_cache == null:
		_dread_cache = _build_dread_loop()

func _ready() -> void:
	warm_cache()
	_chase_player = AudioStreamPlayer.new()
	_chase_player.name = "ChaseTrack"
	_chase_player.stream = _chase_cache
	_chase_player.volume_db = -40.0
	add_child(_chase_player)

	_tension_player = AudioStreamPlayer.new()
	_tension_player.name = "TensionTrack"
	_tension_player.stream = _tension_cache
	_tension_player.volume_db = -40.0
	add_child(_tension_player)

	_dread_player = AudioStreamPlayer.new()
	_dread_player.name = "DreadTrack"
	_dread_player.stream = _dread_cache
	_dread_player.volume_db = -40.0
	add_child(_dread_player)

	_tension_player.play()
	_chase_player.play()
	_dread_player.play()

func _process(delta: float) -> void:
	_check_timer -= delta
	if _check_timer <= 0.0:
		_check_timer = 0.25
		var any_chasing: bool = false
		var any_investigating: bool = false
		for node: Node in get_tree().get_nodes_in_group("enemies"):
			if node is EnemyBase:
				var e: EnemyBase = node as EnemyBase
				if not e.is_alive():
					continue
				if e.state == EnemyBase.State.CHASE:
					any_chasing = true
					break
				elif e.state == EnemyBase.State.INVESTIGATE or e.state == EnemyBase.State.INSISTENT_SEARCH or e.state == EnemyBase.State.CHECK_HIDING:
					any_investigating = true
		if GameManager.current_state == GameManager.GameState.CAUGHT or GameManager.current_state == GameManager.GameState.ESCAPED:
			_chase_vol_target = -40.0
			_tension_vol_target = -40.0
			_dread_vol_target = -40.0
		elif GameManager.drose_enraged_chase:
			_dread_vol_target = -3.0
			_chase_vol_target = -12.0
			_tension_vol_target = -18.0
		elif any_chasing:
			_dread_vol_target = -40.0
			_chase_vol_target = -5.5
			_tension_vol_target = -14.0
		elif any_investigating:
			_dread_vol_target = -40.0
			_chase_vol_target = -40.0
			_tension_vol_target = -13.0
		else:
			_dread_vol_target = -40.0
			_chase_vol_target = -40.0
			_tension_vol_target = -40.0

	var k: float = 1.0 - exp(-2.8 * delta)
	_chase_vol = lerpf(_chase_vol, _chase_vol_target, k)
	_tension_vol = lerpf(_tension_vol, _tension_vol_target, k)
	_dread_vol = lerpf(_dread_vol, _dread_vol_target, k)
	_chase_player.volume_db = _chase_vol
	_tension_player.volume_db = _tension_vol
	_dread_player.volume_db = _dread_vol

static func _build_chase_loop() -> AudioStreamWAV:
	# ~1.74 s loop (4 beats at ~138 BPM): pounding heartbeat kick + dissonant horror strings pulse
	var sr: int = 22050
	var duration: float = 1.74
	var total: int = int(sr * duration)
	var data: PackedByteArray = PackedByteArray()
	data.resize(total * 2)
	var beat_len: float = duration / 4.0
	var lp: float = 0.0
	for i: int in range(total):
		var t: float = float(i) / float(sr)
		var bt: float = fmod(t, beat_len)
		# Deep urgent double kick / heartbeat
		var kick_env: float = exp(-bt * 16.0)
		var kick: float = sin(TAU * (58.0 * (1.0 - bt * 1.4)) * bt) * kick_env * 0.58
		var bt2: float = fmod(t + beat_len * 0.5, beat_len)
		var off_env: float = exp(-bt2 * 24.0)
		var off_kick: float = sin(TAU * 48.0 * bt2) * off_env * 0.28
		# Dissonant minor-second string tremolo (horror tension)
		var trem: float = 0.65 + 0.35 * sin(TAU * 9.2 * t)
		var s1: float = sin(TAU * 110.0 * t)
		var s2: float = sin(TAU * 116.54 * t)
		var s3: float = sin(TAU * 233.08 * t) * 0.35
		var scrape: float = (randf() * 2.0 - 1.0) * 0.14 * off_env
		lp = lerpf(lp, scrape, 0.28)
		var sample_f: float = clampf((kick + off_kick + (s1 + s2 + s3) * 0.13 * trem + lp), -1.0, 1.0)
		data.encode_s16(i * 2, int(sample_f * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total
	wav.data = data
	return wav

static func _build_tension_loop() -> AudioStreamWAV:
	# ~3.0 s slow eerie bass drone + slow pulse
	var sr: int = 22050
	var duration: float = 3.0
	var total: int = int(sr * duration)
	var data: PackedByteArray = PackedByteArray()
	data.resize(total * 2)
	for i: int in range(total):
		var t: float = float(i) / float(sr)
		var env: float = 0.6 + 0.4 * sin(TAU * t / duration)
		var d1: float = sin(TAU * 55.0 * t) * 0.36
		var d2: float = sin(TAU * 58.27 * t) * 0.22
		var sub: float = sin(TAU * 36.7 * t) * 0.25 * env
		var sample_f: float = clampf((d1 + d2) * env + sub, -1.0, 1.0)
		data.encode_s16(i * 2, int(sample_f * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total
	wav.data = data
	return wav

static func _build_dread_loop() -> AudioStreamWAV:
	# ~2.0 s eerie final chase track: sub-bass tremor, tritone metal screech & frantic heartbeat
	var sr: int = 22050
	var duration: float = 2.0
	var total: int = int(sr * duration)
	var data: PackedByteArray = PackedByteArray()
	data.resize(total * 2)
	var beat: float = 0.333
	var lp: float = 0.0
	for i: int in range(total):
		var t: float = float(i) / float(sr)
		var bt: float = fmod(t, beat)
		# Deep erratic pounding heartbeat
		var kick: float = sin(TAU * (46.0 * (1.0 - bt * 1.2)) * bt) * exp(-bt * 12.0) * 0.62
		var bt2: float = fmod(t + 0.13, beat)
		var kick2: float = sin(TAU * 39.0 * bt2) * exp(-bt2 * 22.0) * 0.38
		# Ominous sub-bass rumble (shaking house feel)
		var sub: float = sin(TAU * 32.7 * t) * 0.34 * (0.75 + 0.25 * sin(TAU * 4.5 * t))
		# Dissonant tritone shriek (A2 + D#3 + B4 pulsing)
		var shriek_env: float = 0.55 + 0.45 * sin(TAU * 6.8 * t)
		var d1: float = sin(TAU * 110.0 * t)
		var d2: float = sin(TAU * 155.56 * t)
		var d3: float = sin(TAU * 493.88 * t + sin(TAU * 11.0 * t) * 0.6) * 0.22
		lp = lerpf(lp, (randf() * 2.0 - 1.0) * 0.16, 0.18)
		var sample_f: float = clampf(kick + kick2 + sub + (d1 + d2 + d3) * 0.15 * shriek_env + lp, -1.0, 1.0)
		data.encode_s16(i * 2, int(sample_f * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sr
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = total
	wav.data = data
	return wav
