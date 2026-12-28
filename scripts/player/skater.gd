extends CharacterBody3D
class_name Skater

@export var tuning: SkaterTuning

@onready var state_machine: SkaterStateMachine = $StateMachine
@onready var mesh_root: Node3D = $MeshRoot
@onready var grind_detector: Area3D = $GrindDetector
@onready var wall_ray_left: RayCast3D = $WallRayLeft
@onready var wall_ray_right: RayCast3D = $WallRayRight
@onready var animator: Node = get_node_or_null("MeshRoot/SkaterSkeleton/SkaterAnimator")
@onready var grind_sparks: GPUParticles3D = $VFX/GrindSparks
@onready var landing_dust: GPUParticles3D = $VFX/LandingDust
@onready var wallride_streak: GPUParticles3D = $VFX/WallSlideStreak
@onready var drift_dust: GPUParticles3D = $VFX/DriftDust
@onready var camera_pivot: Node3D = $CameraPivot
@onready var audio: SkaterAudio = $SkaterAudio

var pending_rail: Node3D = null
var pending_wall_normal: Vector3 = Vector3.ZERO

# Smoothed independently of state so a turn in progress doesn't reset when
# Ground and Air hand off to each other mid-turn.
var turn_input_smoothed: float = 0.0

var time_since_left_ground: float = 0.0
var time_since_jump_pressed: float = 999.0

# Set by Ground/Drift each physics frame; read by SkaterAudio to layer the
# drift screech under a hard stop too, not just an actual powerslide.
var is_handbraking: bool = false

# Mid-air jumps remaining; refilled by anything that counts as solid footing
# (floor, rail, wall) so grind pops and walljumps re-arm the double jump.
var air_jumps_left: int = 0

# Prevents instantly re-catching the rail you just ejected from: right at a
# rail's end, the eject velocity is still aligned with it and still inside
# its (deliberately generous) detection zone, which would otherwise catch
# again on the very next frame.
var last_rail: Node3D = null
var last_rail_cooldown: float = 0.0

# Same idea as last_rail_cooldown, but keyed per-collider rather than global:
# right after leaving a wall the rays still hit it, so re-catching the SAME
# wall next frame would flicker WallRide<->Ground/Air. A global cooldown also
# blocked catching a *different* wall (e.g. ping-ponging down an alley), so
# this only ever blocks re-catching the specific wall just left.
var last_wall: Object = null
var last_wall_cooldown: float = 0.0
var pending_wall_collider: Object = null

# move_and_slide() zeroes the colliding velocity component the instant it
# hits the floor -- one full frame before is_on_floor() flips and the state
# machine notices and transitions to Ground. Captured every frame right
# before move_and_slide() runs, so on the transition frame this still holds
# the real pre-impact value from the previous frame instead of the
# already-zeroed live velocity.
var velocity_y_before_slide: float = 0.0

const FALL_RESPAWN_Y: float = -15.0
var _spawn_transform: Transform3D

func _ready() -> void:
	_spawn_transform = global_transform
	state_machine.setup(self)
	state_machine.start("Ground")

# Called by the level-loading Main scene once the chosen level's PlayerSpawn
# marker is known -- must run after _ready() (which captures the scene's
# authored transform as a fallback) but before the first physics frame.
func set_spawn_transform(xform: Transform3D) -> void:
	_spawn_transform = xform
	global_transform = xform
	velocity = Vector3.ZERO

# Called by Checkpoint when the skater skates through it -- updates where a
# fall/restart-in-place resumes from, without teleporting like
# set_spawn_transform (which is only meant for initial level placement).
func update_checkpoint(xform: Transform3D) -> void:
	_spawn_transform = xform

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("respawn_checkpoint"):
		respawn_to_last_checkpoint()
		get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
	if global_position.y < FALL_RESPAWN_Y:
		_respawn()
		return
	_update_timers(delta)
	state_machine.physics_update(delta)
	velocity_y_before_slide = velocity.y
	var pre_slide_horizontal := Vector3(velocity.x, 0.0, velocity.z)
	if state_machine.uses_move_and_slide():
		move_and_slide()
		_check_wall_ram(pre_slide_horizontal)

# Ramming a wall used to just silently zero the velocity. Turn the lost speed
# into feedback instead: bounce a fraction of it back off the wall, kick up a
# dust puff, and shake the camera proportionally to the impact.
func _check_wall_ram(pre_slide_horizontal: Vector3) -> void:
	var state_name := ""
	if state_machine.current_state:
		state_name = String(state_machine.current_state.name)
	if state_name != "Ground" and state_name != "Air" and state_name != "Drift":
		return
	var post := Vector3(velocity.x, 0.0, velocity.z)
	var lost_speed := pre_slide_horizontal.length() - post.length()
	if lost_speed < tuning.ram_impact_threshold:
		return
	var collision := get_last_slide_collision()
	if collision == null:
		return
	var collider: Object = collision.get_collider()
	# The rail/wall just left can still be underfoot for a frame or two on
	# the way out and clip its own physical collider -- but this is scoped to
	# that SPECIFIC collider (reusing the same cooldowns that already gate
	# re-catching it), not a blanket window, so ramming a different wall
	# right after a trick still registers normally. Several level walls are
	# both wallrideable and legitimate ram targets, so a blanket suppression
	# would mask real hits on them.
	if last_rail_cooldown > 0.0 and last_rail != null and collider is Node and (collider as Node).get_parent() == last_rail:
		return
	if last_wall_cooldown > 0.0 and collider == last_wall:
		return
	var normal := collision.get_normal()
	if absf(normal.y) > 0.4:
		return
	velocity += normal * min(lost_speed * tuning.ram_bounce_factor, 8.0)
	velocity.y = max(velocity.y, 2.0)
	landing_dust.restart()
	landing_dust.emitting = true
	camera_pivot.add_trauma(clamp(lost_speed / 20.0, 0.15, 0.5))
	camera_pivot.hitstop()
	audio.play_impact()

# Perimeter walls are jumpable by design (they're skate obstacles, not hard
# boundaries), so a skater who clears one and overshoots the ledge beyond
# would otherwise fall forever with no way back in. Reset to spawn instead.
func _respawn() -> void:
	respawn_to_last_checkpoint()

# Also bindable directly (respawn_checkpoint action) so a botched line can be
# reset without waiting to fall off or reloading the whole level.
func respawn_to_last_checkpoint() -> void:
	global_transform = _spawn_transform
	velocity = Vector3.ZERO
	state_machine.transition_to("Air")
	ComboManager.notify_bail()

func _update_timers(delta: float) -> void:
	if Input.is_action_just_pressed("jump"):
		time_since_jump_pressed = 0.0
	else:
		time_since_jump_pressed += delta

	if is_on_floor():
		time_since_left_ground = 0.0
		air_jumps_left = tuning.air_jumps_max
	else:
		time_since_left_ground += delta

	if last_rail_cooldown > 0.0:
		last_rail_cooldown -= delta

	if last_wall_cooldown > 0.0:
		last_wall_cooldown -= delta

func consume_jump_buffer() -> bool:
	if time_since_jump_pressed <= tuning.jump_buffer_time:
		time_since_jump_pressed = 999.0
		return true
	return false

func get_move_input() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back")

func update_turn(input_x: float, delta: float) -> float:
	turn_input_smoothed = move_toward(turn_input_smoothed, input_x, tuning.turn_ease * delta)
	return turn_input_smoothed

# WASD as a world-space direction on the ground plane, rotated by the camera's
# yaw so "left" always means screen-left. Length 0..1.
func get_camera_relative_input() -> Vector3:
	var input := get_move_input()
	if input.length_squared() < 0.01:
		return Vector3.ZERO
	return Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, camera_pivot.rotation.y).limit_length(1.0)

# Rotates facing toward dir at up to turn_rate rad/s. Returns the remaining
# signed yaw error, which doubles as the lean/slide signal for visuals.
func steer_toward(dir: Vector3, turn_rate: float, delta: float) -> float:
	var target_yaw := atan2(-dir.x, -dir.z)
	var diff := wrapf(target_yaw - rotation.y, -PI, PI)
	var max_step := turn_rate * delta
	rotation.y += clamp(diff, -max_step, max_step)
	return diff

# Shared by Ground and Drift: speed-dependent accel/brake/friction ramp plus
# slope gravity. A flat accel rate makes every takeoff feel identical no
# matter the speed; ramping it down from launch_accel_mult as speed climbs
# gives a quick, punchy kick-off that tapers off, like a real push-stride.
func compute_ground_target_speed(speed: float, accel_input: float, forward: Vector3, delta: float, floor_normal: Vector3, extra_friction: float = 0.0, decel_override: float = -1.0) -> float:
	var t := tuning
	var target_speed := speed
	if decel_override > 0.0:
		# Handbrake: overrides accel/brake/friction entirely for an explicit,
		# much stronger stop than holding reverse ever gives you.
		target_speed = move_toward(speed, 0.0, decel_override * delta)
	elif accel_input > 0.01:
		var accel_curve: float = lerp(t.acceleration * t.launch_accel_mult, t.acceleration, clamp(speed / t.launch_speed_threshold, 0.0, 1.0))
		target_speed = move_toward(speed, t.max_speed, accel_curve * delta)
	elif accel_input < -0.01:
		target_speed = move_toward(speed, 0.0, t.brake_deceleration * delta)
	else:
		target_speed = move_toward(speed, 0.0, (t.friction + extra_friction) * delta)

	var gravity_vec: Vector3 = Vector3.DOWN * t.gravity
	var slope_gravity: Vector3 = gravity_vec - floor_normal * gravity_vec.dot(floor_normal)
	return max(target_speed + slope_gravity.dot(forward) * delta, 0.0)

func spawn_handbrake_skid() -> void:
	landing_dust.restart()
	landing_dust.emitting = true
	camera_pivot.add_trauma(0.1)

# Blends velocity toward target_speed/forward at `blend`, sliding direction
# and speed independently so a sharp turn can't chord-cut the magnitude down
# (lerping x/z components directly would do exactly that).
func apply_ground_velocity(speed: float, target_speed: float, forward: Vector3, blend: float) -> void:
	var old_dir: Vector3 = Vector3(velocity.x, 0.0, velocity.z)
	var new_dir: Vector3 = forward
	if old_dir.length() > 0.01:
		new_dir = old_dir.normalized().slerp(forward, blend)
	var new_speed: float = lerp(speed, target_speed, blend)
	velocity.x = new_dir.x * new_speed
	velocity.z = new_dir.z * new_speed
	velocity.y = -1.0

func set_yaw_from_direction(dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() > 0.001:
		look_at(global_position + flat, Vector3.UP)

func find_catchable_rail() -> Node3D:
	var areas := grind_detector.get_overlapping_areas()
	if areas.is_empty():
		return null
	if Vector3(velocity.x, 0.0, velocity.z).length() < tuning.grind_min_speed:
		return null

	var best: Node3D = null
	var best_dist := INF
	for area in areas:
		var rail: Node3D = area.get_parent()
		if rail == null or not rail.is_in_group("grindable"):
			continue
		if rail == last_rail and last_rail_cooldown > 0.0:
			continue
		var offset: float = rail.get_closest_offset(global_position)
		var xform: Transform3D = rail.get_transform_at(offset)
		var tangent: Vector3 = Vector3((-xform.basis.z).x, 0.0, (-xform.basis.z).z).normalized()
		var vel_dir: Vector3 = Vector3(velocity.x, 0.0, velocity.z).normalized()
		var align: float = absf(vel_dir.dot(tangent))
		if align < tuning.grind_catch_dot:
			continue
		var dist: float = global_position.distance_to(xform.origin)
		if dist < best_dist:
			best_dist = dist
			best = rail
	return best

func is_touching_rail(rail: Node3D) -> bool:
	for area in grind_detector.get_overlapping_areas():
		if area.get_parent() == rail:
			return true
	return false

func find_wallride_normal() -> Vector3:
	for ray in [wall_ray_left, wall_ray_right]:
		if ray.is_colliding():
			return ray.get_collision_normal()
	return Vector3.ZERO

func _find_wallride_collider() -> Object:
	for ray in [wall_ray_left, wall_ray_right]:
		if ray.is_colliding():
			return ray.get_collider()
	return null

# Full catch test shared by the states: wallriding is deliberate -- it only
# engages while the drift button is held, which is also why the remaining
# gates (cooldown, speed, verticality, approach angle) can stay generous.
# Side effect: stashes the collider in pending_wall_collider so the caller
# can hand it to StateWallRide without a second raycast pass.
func find_catchable_wallride_normal() -> Vector3:
	if not Input.is_action_pressed("drift"):
		return Vector3.ZERO
	var normal := find_wallride_normal()
	if normal == Vector3.ZERO or absf(normal.y) > 0.3:
		return Vector3.ZERO
	var collider := _find_wallride_collider()
	if collider == last_wall and last_wall_cooldown > 0.0:
		return Vector3.ZERO
	var flat_vel := Vector3(velocity.x, 0.0, velocity.z)
	if flat_vel.length() < tuning.wallride_min_speed:
		return Vector3.ZERO
	var normal_flat := Vector3(normal.x, 0.0, normal.z).normalized()
	if absf(flat_vel.normalized().dot(normal_flat)) > tuning.wallride_max_approach_dot:
		return Vector3.ZERO
	pending_wall_collider = collider
	return normal

func align_mesh_visual(floor_normal_world: Vector3, delta: float, wall_lean_deg: float = 0.0, turn_lean_deg: float = 0.0) -> void:
	var target_basis: Basis
	if wall_lean_deg != 0.0:
		target_basis = Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(wall_lean_deg)).orthonormalized()
	else:
		var raw_up: Vector3 = global_transform.basis.inverse() * floor_normal_world
		var local_up: Vector3 = raw_up.normalized() if raw_up.length() > 0.001 else Vector3.UP
		var right: Vector3 = Vector3.FORWARD.cross(local_up)
		if right.length() < 0.001:
			right = Vector3.RIGHT
		right = right.normalized()
		var fwd: Vector3 = local_up.cross(right).normalized()
		target_basis = Basis(right, local_up, -fwd).orthonormalized()
		if turn_lean_deg != 0.0:
			target_basis = (target_basis * Basis(Vector3(0.0, 0.0, 1.0), deg_to_rad(turn_lean_deg))).orthonormalized()
	var current_basis: Basis = mesh_root.transform.basis.orthonormalized()
	mesh_root.transform.basis = current_basis.slerp(target_basis, clamp(8.0 * delta, 0.0, 1.0)).orthonormalized()

func play_animation(state_name: String) -> void:
	if animator and animator.has_method("play_state"):
		animator.play_state(state_name)

func start_grind_sparks() -> void:
	grind_sparks.emitting = true

func stop_grind_sparks() -> void:
	grind_sparks.emitting = false

func spawn_landing_dust(fall_speed: float) -> void:
	if fall_speed < tuning.landing_dust_min_fall_speed:
		return
	landing_dust.restart()
	landing_dust.emitting = true
	camera_pivot.add_trauma(clamp((fall_speed - tuning.landing_dust_min_fall_speed) / 25.0 + 0.15, 0.15, 0.5))
	camera_pivot.hitstop()
	_squash_landing()

# Pure juice: a quick vertical compress that pops back out, same threshold as
# the dust puff. mesh_root's basis is already owned by align_mesh_visual, so
# this only ever touches scale, never rotation.
var _squash_tween: Tween = null

func _squash_landing() -> void:
	if _squash_tween and _squash_tween.is_valid():
		_squash_tween.kill()
	var squash := 0.18
	mesh_root.scale = Vector3(1.0 + squash * 0.5, 1.0 - squash, 1.0 + squash * 0.5)
	_squash_tween = create_tween()
	_squash_tween.tween_property(mesh_root, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func start_wallride_streak(side_sign: float) -> void:
	wallride_streak.position.x = 0.35 * side_sign
	wallride_streak.emitting = true

func stop_wallride_streak() -> void:
	wallride_streak.emitting = false

func start_drift_dust() -> void:
	drift_dust.emitting = true

func stop_drift_dust() -> void:
	drift_dust.emitting = false
