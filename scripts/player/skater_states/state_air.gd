extends SkaterState
class_name StateAir

var _air_time: float = 0.0

func enter(previous_state_name: String) -> void:
	_air_time = 0.0
	ComboManager.notify_trick_started()
	if previous_state_name == "Ground" or previous_state_name == "Drift":
		skater.play_animation("jump")
	else:
		skater.play_animation("air")

func physics_update(delta: float) -> void:
	_air_time += delta
	var t := skater.tuning
	var move_dir := skater.get_camera_relative_input()
	var has_input := move_dir.length() > 0.1

	if has_input:
		skater.steer_toward(move_dir, t.turn_rate_base * t.air_turn_factor, delta)
		var desired: Vector3 = move_dir.normalized() * t.air_max_speed * move_dir.length()
		var horizontal_velocity := Vector3(skater.velocity.x, 0.0, skater.velocity.z)
		horizontal_velocity = horizontal_velocity.move_toward(desired, t.air_control * delta)
		skater.velocity.x = horizontal_velocity.x
		skater.velocity.z = horizontal_velocity.z

	var forward: Vector3 = -skater.global_transform.basis.z

	# Variable jump height: cutting the button short while still rising chops
	# the arc down, same button as a full-height jump held to the top.
	if Input.is_action_just_released("jump") and skater.velocity.y > 0.0:
		skater.velocity.y *= t.jump_cut_multiplier

	# Asymmetric gravity + a brief apex hang: full weight rising away from the
	# apex, a lighter touch right around it (room to read a rail/gap or line
	# up a double jump), then heavier on the way down for a snappy landing.
	var effective_gravity := t.gravity
	if absf(skater.velocity.y) < t.apex_threshold:
		effective_gravity *= t.apex_gravity_mult
	elif skater.velocity.y < 0.0:
		effective_gravity *= t.gravity_fall_mult
	skater.velocity.y = max(skater.velocity.y - effective_gravity * delta, -t.max_fall_speed)

	skater.align_mesh_visual(Vector3.UP, delta)
	# Air doesn't lean the mesh, so decay the lean/camera-roll signal back to
	# level here too -- otherwise a carve into a jump would leave the camera
	# visibly tilted for the entire airtime with nothing to justify it.
	skater.update_turn(0.0, delta)

	# Coyote-time jump (full strength shortly after leaving a ledge), falling
	# back to the mid-air double jump while charges remain.
	var can_coyote := skater.time_since_left_ground <= t.coyote_time
	if (can_coyote or skater.air_jumps_left > 0) and skater.consume_jump_buffer():
		if can_coyote:
			skater.velocity.y = t.jump_velocity
			skater.velocity += forward * t.jump_forward_boost
			skater.audio.play_jump()
		else:
			skater.air_jumps_left -= 1
			skater.velocity.y = t.air_jump_velocity
			skater.velocity += forward * t.jump_forward_boost * 0.5
			# Re-trigger the jump pose (play_state early-outs on same name).
			skater.play_animation("air")
			skater.play_animation("jump")
			skater.landing_dust.restart()
			skater.landing_dust.emitting = true
			skater.camera_pivot.add_trauma(0.12)
			skater.audio.play_jump(1.35)

	if skater.is_on_floor():
		if _air_time > 0.35:
			ComboManager.award_trick(int(_air_time * 60.0), "AIR")
		skater.state_machine.transition_to("Ground")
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
