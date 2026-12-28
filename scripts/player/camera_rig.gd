extends Node3D
class_name CameraRig

const EYE_HEIGHT := 1.55
const PITCH_MIN := -80.0
const PITCH_MAX := 75.0
const SHAKE_MAX_ROLL := 0.035
const SHAKE_DECAY := 2.2

@onready var camera: Camera3D = $Camera3D
@onready var skater: Skater = get_parent()

# The camera's world yaw is owned by the player's mouse -- there is no body-yaw
# follow in first person, since the camera view *is* the player's facing.
var cam_yaw: float = 0.0
var look_pitch_deg: float = -12.0

var _trauma: float = 0.0
var _hitstop_active: bool = false
var _roll_smoothed: float = 0.0

# Safety net for hitstop(): if this node leaves the tree mid-await (scene
# reload, despawn) the coroutine past the await never resumes, which would
# otherwise leave Engine.time_scale stuck below 1.0 forever.
func _exit_tree() -> void:
	if _hitstop_active:
		Engine.time_scale = 1.0

func _ready() -> void:
	top_level = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Children are ready before their parent, so the skater's own @onready
	# mesh_root isn't set yet at this point.
	(skater.get_node("MeshRoot") as Node3D).visible = false
	camera.current = true
	cam_yaw = skater.rotation.y
	global_position = skater.global_position + Vector3.UP * EYE_HEIGHT
	rotation.y = cam_yaw
	look_pitch_deg = clamp(look_pitch_deg, PITCH_MIN, PITCH_MAX)

# Screenshake trauma: impacts add to it, it decays fast, and shake intensity
# is trauma squared so small bumps whisper while big hits slam.
func add_trauma(amount: float) -> void:
	_trauma = clamp(_trauma + amount, 0.0, 1.0)

# A few frames of near-frozen time right before the shake plays is what
# sells an impact as heavy rather than just wobbly. ignore_time_scale=true
# on the timer means this still resolves in real time while time_scale is
# down. Ignores overlapping calls rather than stacking/extending -- good
# enough for hits that land a frame or two apart.
func hitstop(duration: float = -1.0, scale: float = -1.0) -> void:
	if _hitstop_active or skater == null or skater.tuning == null:
		return
	var d: float = duration if duration > 0.0 else skater.tuning.hitstop_duration
	var s: float = scale if scale > 0.0 else skater.tuning.hitstop_scale
	_hitstop_active = true
	Engine.time_scale = s
	await get_tree().create_timer(d, true, false, true).timeout
	Engine.time_scale = 1.0
	_hitstop_active = false

func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	if event is InputEventMouseMotion:
		var sens: float = skater.tuning.camera_mouse_sensitivity if skater and skater.tuning else 0.0035
		cam_yaw -= event.relative.x * sens
		look_pitch_deg = clamp(look_pitch_deg - event.relative.y * sens * 60.0, PITCH_MIN, PITCH_MAX)

func _process(delta: float) -> void:
	rotation.y = cam_yaw
	global_position = skater.global_position + Vector3.UP * EYE_HEIGHT
	camera.rotation.x = deg_to_rad(look_pitch_deg)

	if skater and skater.tuning:
		var speed_ratio: float = clamp(skater.velocity.length() / skater.tuning.max_speed, 0.0, 1.0)
		camera.fov = lerp(skater.tuning.camera_base_fov, skater.tuning.camera_max_fov, speed_ratio)

	# Wall-ram impact feedback: hitstop plus a small roll kick. No positional
	# offset shake -- in first person that reads as motion sickness rather
	# than impact.
	_roll_smoothed = lerp(_roll_smoothed, 0.0, clamp(6.0 * delta, 0.0, 1.0))
	if _trauma > 0.0:
		_trauma = max(_trauma - SHAKE_DECAY * delta, 0.0)
		var shake: float = _trauma * _trauma
		camera.rotation.z = deg_to_rad(_roll_smoothed) + randf_range(-1.0, 1.0) * SHAKE_MAX_ROLL * shake
	else:
		camera.rotation.z = deg_to_rad(_roll_smoothed)
