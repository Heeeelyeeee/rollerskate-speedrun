extends MechanicAutopilot
class_name AutopilotGround

## Rolls forward to build speed, then holds a turn so the final frame shows
## roll speed, turning, and the visual lean banking into it all at once.

func _run_sequence() -> void:
	_press("move_forward")
	await _wait(1.8)
	_press("move_right")
	await _wait(1.2)
	if not hold_pose:
		_release("move_forward")
		_release("move_right")
