extends MechanicAutopilot
class_name AutopilotJump

## Rolls forward, jumps, then fires the mid-air double jump shortly after
## leaving the ground so the final held frame is airborne mid-arc.

func _run_sequence() -> void:
	_press("move_forward")
	await _wait(0.3)
	_press("jump")
	await _wait(0.05)
	_release("jump")
	await _wait(0.3)
	_press("jump")
	await _wait(0.05)
	_release("jump")
	await _wait(0.35)
	if not hold_pose:
		_release("move_forward")
