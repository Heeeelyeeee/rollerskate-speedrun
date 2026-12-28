extends SkaterState
class_name StateDrift

func enter(_previous_state_name: String) -> void:
	skater.play_animation("drift")
	skater.start_drift_dust()
	ComboManager.notify_trick_started()

func exit() -> void:
	skater.stop_drift_dust()

func physics_update(delta: float) -> void:
	var t := skater.tuning
	var move_dir := skater.get_camera_relative_input()
	var has_input := move_dir.length() > 0.1

	var speed := Vector3(skater.velocity.x, 0.0, skater.velocity.z).length()
	var speed_ratio: float = clamp(speed / t.max_speed, 0.0, 1.0)

	var yaw_diff: float = 0.0
	if has_input:
		var turn_rate: float = t.turn_rate_base * t.drift_turn_rate_mult * lerp(1.0, t.turn_rate_min_factor, speed_ratio)
		yaw_diff = skater.steer_toward(move_dir, turn_rate, delta)

	var forward: Vector3 = -skater.global_transform.basis.z
	var accel_input: float = move_dir.length() if has_input else 0.0

	var handbraking := Input.is_action_pressed("handbrake") and speed > 0.05
	skater.is_handbraking = handbraking
	if Input.is_action_just_pressed("handbrake") and speed > t.handbrake_punch_min_speed:
		skater.spawn_handbrake_skid()

	var floor_normal: Vector3 = skater.get_floor_normal()
	# Much slower velocity catchup than Ground: the body can point well away
	# from the travel direction, which is the whole visual/physical point of
	# a powerslide, plus extra scrub friction so a drift bleeds real speed.
	# Handbrake overrides all of that for an explicit, much harder stop.
	var decel_override: float = t.handbrake_deceleration if handbraking else -1.0
	var target_speed := skater.compute_ground_target_speed(speed, accel_input, forward, delta, floor_normal, t.drift_friction, decel_override)
	var blend: float = clamp(t.drift_velocity_catchup_rate * delta, 0.0, 1.0)
	skater.apply_ground_velocity(speed, target_speed, forward, blend)

	var lean_signal: float = skater.update_turn(clamp(-yaw_diff * 1.6, -1.0, 1.0) if has_input else 0.0, delta)
	var turn_lean: float = -lean_signal * t.drift_lean_max_deg * lerp(0.5, 1.0, speed_ratio)
	skater.align_mesh_visual(floor_normal, delta, 0.0, turn_lean)

	if not skater.is_on_floor():
		skater.state_machine.transition_to("Air")
		return

	if skater.consume_jump_buffer():
		skater.velocity.y = t.jump_velocity
		skater.velocity += forward * t.jump_forward_boost
		skater.audio.play_jump()
		skater.state_machine.transition_to("Air")
		return

	var wall_normal := skater.find_catchable_wallride_normal()
	if wall_normal != Vector3.ZERO:
		skater.pending_wall_normal = wall_normal
		skater.state_machine.transition_to("WallRide")
		return

	var rail := skater.find_catchable_rail()
	if rail:
		skater.pending_rail = rail
		skater.state_machine.transition_to("Grind")
		return

	var still_drifting: bool = Input.is_action_pressed("drift") and speed > t.drift_min_speed * 0.6
	if not still_drifting:
		# Handbraking out of a drift should stay a stop, not a speed boost --
		# skip the release's re-acceleration but still credit the slide angle
		# that was built up before the button was pressed.
		var slide_amount := _release(forward, not handbraking)
		if slide_amount > 0.25:
			ComboManager.award_trick(int(slide_amount * 60.0), "DRIFT")
		skater.state_machine.transition_to("Ground")

# Snaps velocity back to facing with a speed boost scaled by how much slide
# angle was built up -- the reward for a well-held drift, resolved instantly
# instead of left to the slow Ground-state catchup to sort out. Returns the
# slide amount (0..1) so the caller can score the trick.
func _release(forward: Vector3, apply_boost: bool = true) -> float:
	var t := skater.tuning
	var vel_flat := Vector3(skater.velocity.x, 0.0, skater.velocity.z)
	var speed := vel_flat.length()
	if speed <= 0.01:
		return 0.0
	var align: float = forward.dot(vel_flat / speed)
	var slide_amount: float = clamp(1.0 - align, 0.0, 1.0)
	if apply_boost:
		var boosted_speed: float = speed + t.drift_release_boost * slide_amount
		skater.velocity.x = forward.x * boosted_speed
		skater.velocity.z = forward.z * boosted_speed
	return slide_amount
