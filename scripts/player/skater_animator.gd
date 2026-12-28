extends Node
class_name SkaterAnimator

@onready var skeleton: Skeleton3D = get_parent().get_node("Skeleton3D")

var current_state: String = "idle"
var state_time: float = 0.0
var skater: Node = null

var _bone_cache: Dictionary = {}
var _head_yaw: float = 0.0
var _head_pitch: float = 0.0

# Smoothed rotation per bone, and the blend rate each pose function is fed
# through _set_rot instead of writing the skeleton directly. Without this,
# swapping animation states (or even a state's own frame-to-frame targets)
# snaps the rig instantly, which reads as stiff/robotic. Blending toward the
# target every frame gives poses momentum and follow-through instead.
var _current_rot: Dictionary = {}
var _frame_delta: float = 0.0
const _BLEND_RATE := 14.0

func _ready() -> void:
	var p := get_parent()
	while p != null and not (p is CharacterBody3D):
		p = p.get_parent()
	skater = p

func play_state(state_name: String) -> void:
	if current_state == state_name:
		return
	current_state = state_name
	state_time = 0.0

func _process(delta: float) -> void:
	_frame_delta = delta
	state_time += delta
	var speed_ratio: float = 0.0
	if skater and skater.tuning:
		speed_ratio = clamp(skater.velocity.length() / skater.tuning.max_speed, 0.0, 1.0)

	match current_state:
		"skate":
			_pose_skate(speed_ratio)
		"jump":
			_pose_jump()
		"air":
			_pose_air()
		"grind":
			_pose_grind()
		"wallride":
			_pose_wallride()
		"drift":
			_pose_drift(speed_ratio)
		_:
			_pose_idle()

	_apply_head_look(delta)

func _bone(bone_name: String) -> int:
	if not _bone_cache.has(bone_name):
		_bone_cache[bone_name] = skeleton.find_bone(bone_name)
	return _bone_cache[bone_name]

func _set_rot(bone_name: String, euler: Vector3) -> void:
	var idx := _bone(bone_name)
	if idx < 0:
		return
	var target := Quaternion.from_euler(euler)
	var current: Quaternion = _current_rot.get(bone_name, target)
	var blend: float = clamp(_BLEND_RATE * _frame_delta, 0.0, 1.0)
	var smoothed := current.slerp(target, blend)
	_current_rot[bone_name] = smoothed
	skeleton.set_bone_pose_rotation(idx, smoothed)

# Runs after the pose so the head always wins: it turns toward wherever the
# camera is pointing, clamped to a believable neck range and smoothed so
# camera flicks read as deliberate glances.
func _apply_head_look(delta: float) -> void:
	if skater == null or skater.camera_pivot == null:
		return
	var rig: Node3D = skater.camera_pivot
	var target_yaw: float = clamp(wrapf(rig.rotation.y - skater.rotation.y, -PI, PI), -1.2, 1.2)
	var target_pitch: float = clamp(-deg_to_rad(rig.look_pitch_deg) * 0.7, -0.6, 0.55)
	var blend: float = clamp(10.0 * delta, 0.0, 1.0)
	_head_yaw = lerp_angle(_head_yaw, target_yaw, blend)
	_head_pitch = lerp(_head_pitch, target_pitch, blend)
	_set_rot("Head", Vector3(_head_pitch, _head_yaw, 0))

func _pose_idle() -> void:
	var sway: float = sin(state_time * 1.2) * 0.04
	var breathe: float = sin(state_time * 2.1) * 0.02
	# Slow weight shift from foot to foot -- a static idle with only breathing
	# reads as a mannequin; this is the same trick real skaters do standing
	# still (balancing over one skate, then the other).
	var shift: float = sin(state_time * 0.5)
	_set_rot("Hips", Vector3(0, 0, shift * 0.035))
	_set_rot("Chest", Vector3(breathe, 0, sway - shift * 0.02))
	_set_rot("UpperArmL", Vector3(0, 0, 0.15 + sway * 0.3))
	_set_rot("UpperArmR", Vector3(0, 0, -0.15 - sway * 0.3))
	_set_rot("ThighL", Vector3(0, 0, 0.05 + shift * 0.05))
	_set_rot("ThighR", Vector3(0, 0, -0.05 - shift * 0.05))
	_set_rot("ShinL", Vector3(0, 0, 0))
	_set_rot("ShinR", Vector3(0, 0, 0))

func _pose_skate(speed_ratio: float) -> void:
	var freq: float = lerp(1.2, 3.2, speed_ratio)
	var t: float = state_time * freq
	var stride: float = sin(t) * lerp(0.16, 0.3, speed_ratio)
	var push: float = cos(t) * lerp(0.1, 0.2, speed_ratio)
	# The whole body tucks lower and leans further forward with speed --
	# a speed-skater's aero crouch, and the clearest "I'm going FAST" cue.
	var tuck: float = lerp(0.0, 0.4, speed_ratio)
	_set_rot("ThighL", Vector3(stride - tuck, 0, 0.14 + push))
	_set_rot("ThighR", Vector3(-stride - tuck, 0, -0.14 + push))
	_set_rot("ShinL", Vector3(max(-stride, 0.0) * 0.5 + tuck * 1.3, 0, 0))
	_set_rot("ShinR", Vector3(max(stride, 0.0) * 0.5 + tuck * 1.3, 0, 0))
	_set_rot("Chest", Vector3(lerp(0.08, 0.42, speed_ratio), 0, sin(t) * 0.06))
	# Arms swing low at a cruise, sweep back like a speed skater at full tuck.
	var arm_back: float = lerp(0.0, 0.5, speed_ratio)
	_set_rot("UpperArmL", Vector3(-stride * 0.4 + arm_back, 0, 0.25 - push * 0.3))
	_set_rot("UpperArmR", Vector3(stride * 0.4 + arm_back, 0, -0.25 - push * 0.3))

func _pose_jump() -> void:
	var k: float = clamp(state_time / 0.2, 0.0, 1.0)
	_set_rot("ThighL", Vector3(lerp(0.0, -0.9, k), 0, 0))
	_set_rot("ThighR", Vector3(lerp(0.0, -0.9, k), 0, 0))
	_set_rot("ShinL", Vector3(lerp(0.0, 1.1, k), 0, 0))
	_set_rot("ShinR", Vector3(lerp(0.0, 1.1, k), 0, 0))
	_set_rot("Chest", Vector3(lerp(0.0, 0.25, k), 0, 0))
	_set_rot("UpperArmL", Vector3(0, 0, lerp(0.15, 0.6, k)))
	_set_rot("UpperArmR", Vector3(0, 0, lerp(-0.15, -0.6, k)))

func _pose_air() -> void:
	var flail: float = sin(state_time * 5.0) * 0.12
	_set_rot("ThighL", Vector3(-0.5 + flail, 0, 0.08))
	_set_rot("ThighR", Vector3(-0.5 - flail, 0, -0.08))
	_set_rot("ShinL", Vector3(0.7, 0, 0))
	_set_rot("ShinR", Vector3(0.7, 0, 0))
	_set_rot("Chest", Vector3(0.1, 0, flail * 0.4))
	_set_rot("UpperArmL", Vector3(flail * 0.8, 0, 0.7))
	_set_rot("UpperArmR", Vector3(-flail * 0.8, 0, -0.7))

func _pose_grind() -> void:
	var wobble: float = sin(state_time * 3.0) * 0.05
	var balance: float = sin(state_time * 1.7) * 0.18
	_set_rot("ThighL", Vector3(-0.3 + wobble, 0, 0.1))
	_set_rot("ThighR", Vector3(-0.3 - wobble, 0, -0.1))
	_set_rot("ShinL", Vector3(0.5, 0, 0))
	_set_rot("ShinR", Vector3(0.5, 0, 0))
	_set_rot("Chest", Vector3(0.05, 0, 0.1 + wobble + balance * 0.3))
	# Arms out like a tightrope walker, seesawing against the chest sway.
	_set_rot("UpperArmL", Vector3(balance, 0, 0.9 + balance * 0.5))
	_set_rot("UpperArmR", Vector3(-balance, 0, -0.9 + balance * 0.5))

func _pose_drift(speed_ratio: float) -> void:
	# Crouched parallel-slide stance: both feet kick out to the same side
	# (unlike the alternating skate stride) and the torso counter-twists
	# over the shoulder into the slide, like a hockey stop. The crouch
	# deepens with speed -- dropping the center of gravity sells velocity.
	var crouch: float = lerp(0.45, 1.0, speed_ratio)
	var slide: float = 0.0
	if skater:
		slide = skater.turn_input_smoothed
	var wobble: float = sin(state_time * 4.0) * 0.04
	_set_rot("ThighL", Vector3(-crouch + wobble, slide * 0.5, 0.3))
	_set_rot("ThighR", Vector3(-crouch - wobble, slide * 0.5, -0.3))
	_set_rot("ShinL", Vector3(crouch * 1.35, 0, 0))
	_set_rot("ShinR", Vector3(crouch * 1.35, 0, 0))
	_set_rot("Chest", Vector3(lerp(0.05, 0.3, speed_ratio), -slide * 0.6, 0.12))
	var arm_spread: float = lerp(0.7, 1.1, speed_ratio)
	_set_rot("UpperArmL", Vector3(0, 0, arm_spread - slide * 0.2))
	_set_rot("UpperArmR", Vector3(0, 0, -arm_spread - slide * 0.2))

func _pose_wallride() -> void:
	_set_rot("Chest", Vector3(0, 0, 0.4))
	_set_rot("ThighL", Vector3(-0.2, 0, 0.2))
	_set_rot("ThighR", Vector3(-0.2, 0, -0.2))
	_set_rot("ShinL", Vector3(0.3, 0, 0))
	_set_rot("ShinR", Vector3(0.3, 0, 0))
	_set_rot("UpperArmL", Vector3(0, 0, 1.0))
	_set_rot("UpperArmR", Vector3(0, 0, -0.3))
