extends SkaterState
class_name StateGrind

var rail: Node3D
var offset: float = 0.0
var direction_sign: float = 1.0
var speed: float = 0.0
var _enter_t: float = 0.0
var _enter_offset: float = 0.0

func uses_move_and_slide() -> bool:
	return false

func enter(_previous_state_name: String) -> void:
	rail = skater.pending_rail
	skater.pending_rail = null
	speed = max(Vector3(skater.velocity.x, 0.0, skater.velocity.z).length(), skater.tuning.grind_min_speed)
	offset = rail.get_closest_offset(skater.global_position)

	var xform: Transform3D = rail.get_transform_at(offset)
	var tangent_flat: Vector3 = _flatten(-xform.basis.z)
	var vel_flat: Vector3 = Vector3(skater.velocity.x, 0.0, skater.velocity.z)
	direction_sign = 1.0 if vel_flat.dot(tangent_flat) >= 0.0 else -1.0

	skater.play_animation("grind")
	skater.start_grind_sparks()
	skater.air_jumps_left = skater.tuning.air_jumps_max
	skater.camera_pivot.add_trauma(0.1)
	skater.camera_pivot.hitstop(0.03, 0.2) # lighter/quicker than a wall ram -- grinds are frequent, not a hard hit
	_enter_t = 0.0
	_enter_offset = offset
	ComboManager.notify_trick_started()
	_snap(xform, 0.0)

func exit() -> void:
	rail = null
	skater.stop_grind_sparks()

func physics_update(delta: float) -> void:
	if rail == null or not is_instance_valid(rail):
		skater.state_machine.transition_to("Air")
		return

	var t := skater.tuning
	# Grinding doesn't lean the mesh either -- decay the lean/camera-roll
	# signal so it doesn't stay pinned from whatever carve caught the rail.
	skater.update_turn(0.0, delta)
	var input := skater.get_move_input()
	if -input.y > 0.01:
		speed = move_toward(speed, t.max_speed, t.grind_accel * delta)
	elif -input.y < -0.01:
		speed = move_toward(speed, t.grind_min_speed, t.brake_deceleration * delta)
	else:
		speed = move_toward(speed, t.grind_min_speed, t.grind_friction * delta)

	var length: float = rail.get_curve_length()
	offset += direction_sign * speed * delta

	if not is_finite(offset) or offset < 0.0 or offset > length:
		_eject(false)
		return

	var xform: Transform3D = rail.get_transform_at(offset)
	_enter_t += delta
	var blend: float = clamp(_enter_t / t.grind_snap_time, 0.0, 1.0)
	_snap(xform, blend)

	if skater.consume_jump_buffer():
		_eject(true)
		return

	if not skater.is_touching_rail(rail):
		skater.last_rail = rail
		skater.last_rail_cooldown = 0.3
		skater.state_machine.transition_to("Air")

func _snap(xform: Transform3D, blend: float = 1.0) -> void:
	var hover: Vector3 = Vector3.UP * skater.tuning.grind_hover_height
	var target_pos: Vector3 = xform.origin + hover
	skater.global_position = skater.global_position.lerp(target_pos, blend)
	var tangent: Vector3 = _flatten(-xform.basis.z) * direction_sign
	if tangent.length() > 0.001:
		skater.set_yaw_from_direction(tangent)
	skater.velocity = tangent.normalized() * speed if tangent.length() > 0.001 else skater.velocity

func _eject(jumped: bool) -> void:
	var distance := absf(offset - _enter_offset)
	if distance > 3.0:
		ComboManager.award_trick(int(distance * 3.0), "GRIND")
	var forward: Vector3 = -skater.global_transform.basis.z
	skater.velocity = forward * speed
	if jumped:
		skater.velocity.y = skater.tuning.grind_pop_velocity
		skater.audio.play_jump(1.1)
	skater.last_rail = rail
	skater.last_rail_cooldown = 0.3
	skater.state_machine.transition_to("Air")

func _flatten(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
