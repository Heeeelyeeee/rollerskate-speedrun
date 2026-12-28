extends SkaterState
class_name StateWallRide

var wall_normal: Vector3 = Vector3.ZERO
var wall_collider: Object = null
var time_on_wall: float = 0.0
var side_sign: float = 1.0

func enter(previous_state_name: String) -> void:
	wall_normal = skater.pending_wall_normal
	skater.pending_wall_normal = Vector3.ZERO
	wall_collider = skater.pending_wall_collider
	skater.pending_wall_collider = null
	time_on_wall = 0.0
	var right: Vector3 = skater.global_transform.basis.x
	side_sign = 1.0 if right.dot(wall_normal) < 0.0 else -1.0
	# Catching from the ground needs a hop onto the wall, otherwise
	# is_on_floor() stays true and the exit check below bounces straight
	# back to Ground, which re-catches next frame (visible flicker).
	if previous_state_name == "Ground" or previous_state_name == "Drift":
		skater.velocity.y = max(skater.velocity.y, skater.tuning.wallride_ground_pop)
	skater.air_jumps_left = skater.tuning.air_jumps_max
	skater.play_animation("wallride")
	skater.start_wallride_streak(side_sign)
	ComboManager.notify_trick_started()

func exit() -> void:
	skater.last_wall = wall_collider
	skater.last_wall_cooldown = skater.tuning.wallride_reentry_cooldown
	skater.stop_wallride_streak()

func physics_update(delta: float) -> void:
	var t := skater.tuning
	time_on_wall += delta

	var updated_normal := skater.find_wallride_normal()
	if updated_normal != Vector3.ZERO:
		wall_normal = updated_normal

	skater.velocity -= wall_normal * skater.velocity.dot(wall_normal)
	skater.velocity.y = max(skater.velocity.y - t.gravity * t.wallride_gravity_factor * delta, -t.max_fall_speed)

	var horizontal := Vector3(skater.velocity.x, 0.0, skater.velocity.z)
	if horizontal.length() > 0.5:
		skater.set_yaw_from_direction(horizontal)

	skater.align_mesh_visual(Vector3.UP, delta, 35.0 * side_sign)
	# Feeds the camera's carve-roll with the same lean direction as the mesh.
	skater.turn_input_smoothed = -side_sign

	var should_exit := false
	var kicked_off := false
	if skater.consume_jump_buffer():
		skater.velocity += wall_normal * t.wallride_kick_push
		skater.velocity.y = t.wallride_kick_up
		skater.camera_pivot.add_trauma(0.2)
		skater.camera_pivot.hitstop()
		skater.audio.play_jump(1.15)
		should_exit = true
		kicked_off = true
	elif not Input.is_action_pressed("drift"):
		should_exit = true
	elif updated_normal == Vector3.ZERO:
		should_exit = true
	elif skater.velocity.length() < t.wallride_exit_speed:
		should_exit = true
	elif time_on_wall > t.wallride_max_time:
		should_exit = true
	elif skater.is_on_floor():
		should_exit = true

	if should_exit:
		if time_on_wall > 0.3:
			ComboManager.award_trick(int(time_on_wall * 80.0), "WALLRIDE")
		if not kicked_off and skater.is_on_floor():
			skater.state_machine.transition_to("Ground")
		else:
			skater.state_machine.transition_to("Air")
			# Air.enter plays the passive falling pose; a wall jump should
			# read as a jump, so override it with the tucked jump pose.
			if kicked_off:
				skater.play_animation("jump")
