extends SkaterState
class_name StateGround

func enter(previous_state_name: String) -> void:
	skater.play_animation("skate")
	if previous_state_name == "Air":
		var fall_speed := -skater.velocity_y_before_slide
		skater.spawn_landing_dust(fall_speed)
		skater.audio.play_land(fall_speed)

func physics_update(delta: float) -> void:
	ComboManager.notify_grounded(delta)
	var t := skater.tuning
	var move_dir := skater.get_camera_relative_input()
	var has_input := move_dir.length() > 0.1

	var speed := Vector3(skater.velocity.x, 0.0, skater.velocity.z).length()
	var speed_ratio: float = clamp(speed / t.max_speed, 0.0, 1.0)

	# Steer the body toward the input direction: near-instant at a standstill,
	# easing down to a wide carve at max speed.
	var yaw_diff: float = 0.0
	if has_input:
		var turn_rate: float = t.turn_rate_base * lerp(1.0, t.turn_rate_min_factor, speed_ratio)
		yaw_diff = skater.steer_toward(move_dir, turn_rate, delta)

	var forward: Vector3 = -skater.global_transform.basis.z

	# Throttle comes from input strength; pulling hard against the current
	# motion reads as an intentional stop, so it brakes instead of steering
	# the carve -- once slowed, the near-instant low-speed turn takes over.
	var accel_input: float = 0.0
	if has_input:
		if speed > 2.0 and move_dir.normalized().dot(Vector3(skater.velocity.x, 0.0, skater.velocity.z) / speed) < t.reverse_brake_dot:
			accel_input = -1.0
		else:
			accel_input = move_dir.length()

	# Handbrake: a dedicated instant-stop button, separate from the reverse-
	# input brake above, so a hard stop doesn't require aiming backward first.
	var handbraking := Input.is_action_pressed("handbrake") and speed > 0.05
	skater.is_handbraking = handbraking
	if Input.is_action_just_pressed("handbrake") and speed > t.handbrake_punch_min_speed:
		skater.spawn_handbrake_skid()

	var floor_normal: Vector3 = skater.get_floor_normal()
	var decel_override: float = t.handbrake_deceleration if handbraking else -1.0
	var target_speed := skater.compute_ground_target_speed(speed, accel_input, forward, delta, floor_normal, 0.0, decel_override)
	var blend: float = clamp(t.velocity_catchup_rate * delta, 0.0, 1.0)
	skater.apply_ground_velocity(speed, target_speed, forward, blend)

	var lean_signal: float = skater.update_turn(clamp(-yaw_diff * 1.6, -1.0, 1.0) if has_input else 0.0, delta)
	var turn_lean: float = -lean_signal * t.turn_lean_max_deg * lerp(0.4, 1.0, speed_ratio)
	skater.align_mesh_visual(floor_normal, delta, 0.0, turn_lean)

	# Wall catch outranks drift: both live on the same held button, and
	# drifting into a wall should flow straight into riding it.
	var wall_normal := skater.find_catchable_wallride_normal()
	if wall_normal != Vector3.ZERO:
		skater.pending_wall_normal = wall_normal
		skater.state_machine.transition_to("WallRide")
		return

	if Input.is_action_pressed("drift") and speed > t.drift_min_speed:
		skater.state_machine.transition_to("Drift")
		return

	if skater.consume_jump_buffer():
		skater.velocity.y = t.jump_velocity
		skater.velocity += forward * t.jump_forward_boost
		skater.audio.play_jump()
		skater.state_machine.transition_to("Air")
		return

	if not skater.is_on_floor():
		skater.state_machine.transition_to("Air")
		return

	var rail := skater.find_catchable_rail()
	if rail:
		skater.pending_rail = rail
		skater.state_machine.transition_to("Grind")
