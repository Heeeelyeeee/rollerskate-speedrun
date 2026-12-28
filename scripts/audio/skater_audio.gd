extends Node
class_name SkaterAudio

## All sound is synthesized at load into AudioStreamWAV clips -- no asset
## files. Loops (roll/grind/drift/wind) play continuously and are
## volume-gated by the state machine each frame; one-shots fire on events.

const RATE := 22050

@onready var _skater: Skater = get_parent()

var _roll: AudioStreamPlayer
var _grind: AudioStreamPlayer
var _drift: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _jump: AudioStreamPlayer
var _land: AudioStreamPlayer
var _impact: AudioStreamPlayer

func _ready() -> void:
	_roll = _loop_player(_gen_roll())
	_grind = _loop_player(_gen_grind())
	_drift = _loop_player(_gen_drift())
	_wind = _loop_player(_gen_wind())
	_jump = _shot_player(_gen_sweep(300.0, 620.0, 0.16))
	_land = _shot_player(_gen_thud())
	_impact = _shot_player(_gen_impact())

func play_jump(pitch: float = 1.0) -> void:
	_jump.pitch_scale = pitch
	_jump.play()

func play_land(fall_speed: float) -> void:
	_land.volume_db = lerp(-20.0, -6.0, clamp(fall_speed / 30.0, 0.0, 1.0))
	_land.play()

func play_impact() -> void:
	_impact.play()

func _process(delta: float) -> void:
	if _skater == null or _skater.state_machine == null or _skater.tuning == null:
		return
	var state := ""
	if _skater.state_machine.current_state:
		state = String(_skater.state_machine.current_state.name)
	var speed_ratio: float = clamp(Vector3(_skater.velocity.x, 0.0, _skater.velocity.z).length() / _skater.tuning.max_speed, 0.0, 1.0)
	var k: float = clamp(12.0 * delta, 0.0, 1.0)

	var rolling := (state == "Ground" or state == "Drift") and speed_ratio > 0.02
	_roll.volume_db = lerp(_roll.volume_db, lerp(-32.0, -14.0, speed_ratio) if rolling else -60.0, k)
	_roll.pitch_scale = lerp(0.85, 1.5, speed_ratio)

	_grind.volume_db = lerp(_grind.volume_db, -12.0 if state == "Grind" else -60.0, k)
	_grind.pitch_scale = lerp(0.9, 1.3, speed_ratio)

	# Handbrake reuses the drift screech, but only while it's actually doing
	# something -- state check keeps a stale is_handbraking (set by Ground/
	# Drift, never reset on transition) from bleeding into Air/Grind/WallRide.
	var handbrake_screech := _skater.is_handbraking and (state == "Ground" or state == "Drift")
	_drift.volume_db = lerp(_drift.volume_db, -15.0 if state == "Drift" or state == "WallRide" or handbrake_screech else -60.0, k)

	_wind.volume_db = lerp(_wind.volume_db, lerp(-50.0, -18.0, speed_ratio * speed_ratio), k)

func _loop_player(stream: AudioStreamWAV) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = -60.0
	add_child(p)
	p.play()
	return p

func _shot_player(stream: AudioStreamWAV) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = -10.0
	add_child(p)
	return p

func _make_wav(data: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		bytes.encode_s16(i * 2, int(clamp(data[i], -1.0, 1.0) * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = data.size()
	return wav

# Blends the loop's tail into its head so the seam doesn't click.
func _crossfade_loop(data: PackedFloat32Array, fade: int = 512) -> PackedFloat32Array:
	var n := data.size()
	for i in fade:
		var t := float(i) / float(fade)
		data[n - fade + i] = lerp(data[n - fade + i], data[i] * t + data[n - fade + i] * 0.0, t)
	return data

func _gen_roll() -> AudioStreamWAV:
	# Wheels on asphalt: heavily lowpassed noise rumble.
	var n := int(RATE * 0.6)
	var data := PackedFloat32Array()
	data.resize(n)
	var lp := 0.0
	for i in n:
		lp += 0.08 * (randf_range(-1.0, 1.0) - lp)
		data[i] = lp * 2.4
	return _make_wav(_crossfade_loop(data), true)

func _gen_grind() -> AudioStreamWAV:
	# Metal scrape: raspy mid noise plus a jittery metallic ring.
	var n := int(RATE * 0.45)
	var data := PackedFloat32Array()
	data.resize(n)
	var lp := 0.0
	for i in n:
		lp += 0.4 * (randf_range(-1.0, 1.0) - lp)
		var ring := sin(TAU * 760.0 * float(i) / RATE) * (0.55 + 0.45 * randf())
		data[i] = lp * 0.5 + ring * 0.22
	return _make_wav(_crossfade_loop(data), true)

func _gen_drift() -> AudioStreamWAV:
	# Screech: band-passed noise (bright lowpass minus dull lowpass).
	var n := int(RATE * 0.5)
	var data := PackedFloat32Array()
	data.resize(n)
	var lp_hi := 0.0
	var lp_lo := 0.0
	for i in n:
		var w := randf_range(-1.0, 1.0)
		lp_hi += 0.5 * (w - lp_hi)
		lp_lo += 0.06 * (w - lp_lo)
		data[i] = (lp_hi - lp_lo) * 1.1
	return _make_wav(_crossfade_loop(data), true)

func _gen_wind() -> AudioStreamWAV:
	var n := int(RATE * 0.8)
	var data := PackedFloat32Array()
	data.resize(n)
	var lp := 0.0
	for i in n:
		lp += 0.03 * (randf_range(-1.0, 1.0) - lp)
		data[i] = lp * 4.0
	return _make_wav(_crossfade_loop(data), true)

func _gen_sweep(f0: float, f1: float, dur: float) -> AudioStreamWAV:
	var n := int(RATE * dur)
	var data := PackedFloat32Array()
	data.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / float(n)
		phase += TAU * lerp(f0, f1, t) / RATE
		data[i] = sin(phase) * exp(-3.0 * t) * 0.7
	return _make_wav(data, false)

func _gen_thud() -> AudioStreamWAV:
	var n := int(RATE * 0.22)
	var data := PackedFloat32Array()
	data.resize(n)
	for i in n:
		var t := float(i) / RATE
		data[i] = sin(TAU * 78.0 * t) * exp(-18.0 * t) * 0.9 + randf_range(-1.0, 1.0) * exp(-70.0 * t) * 0.4
	return _make_wav(data, false)

func _gen_impact() -> AudioStreamWAV:
	var n := int(RATE * 0.3)
	var data := PackedFloat32Array()
	data.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		lp += 0.3 * (randf_range(-1.0, 1.0) - lp)
		data[i] = lp * exp(-12.0 * t) * 1.6 + sin(TAU * 55.0 * t) * exp(-10.0 * t) * 0.6
	return _make_wav(data, false)

