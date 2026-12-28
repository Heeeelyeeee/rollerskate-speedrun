extends MechanicAutopilot
class_name AutopilotGrind

## Rolls straight forward into the test rail and stops right after the
## catch registers, so the screenshot lands mid-grind rather than after
## the skater has already ridden off the end and landed.

func _run_sequence() -> void:
	_press("move_forward")
	await _wait_for_state("Grind")
	await _wait(0.25)
	if not hold_pose:
		_release("move_forward")
