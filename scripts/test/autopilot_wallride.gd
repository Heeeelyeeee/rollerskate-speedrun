extends MechanicAutopilot
class_name AutopilotWallride

## Rolls straight forward -- the wall ray's own reach (1.1m to the side)
## catches the test wall without needing any turn, since a straight path is
## already a glancing (perpendicular) approach angle -- and holds drift so
## the wall catches and the ride pose holds.

func _run_sequence() -> void:
	_press("move_forward")
	await _wait(0.5)
	_press("drift")
	await _wait_for_state("WallRide")
	await _wait(0.25)
	if not hold_pose:
		_release("drift")
		_release("move_forward")
