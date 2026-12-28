extends MechanicAutopilot
class_name AutopilotDrift

## Builds speed above drift_min_speed, then holds drift + a turn so the final
## frame is a held powerslide with visible slide angle and lean.

func _run_sequence() -> void:
	_press("move_forward")
	await _wait(1.0)
	_press("move_right")
	_press("drift")
	await _wait(1.0)
	if not hold_pose:
		_release("drift")
		_release("move_right")
		_release("move_forward")
