extends Node
class_name SkaterStateMachine

var current_state: SkaterState
var states: Dictionary = {}

func setup(skater: Skater) -> void:
	for child in get_children():
		if child is SkaterState:
			child.skater = skater
			states[child.name] = child

func start(state_name: String) -> void:
	current_state = states[state_name]
	current_state.enter("")

func transition_to(state_name: String) -> void:
	if current_state and current_state.name == state_name:
		return
	var previous_name := ""
	if current_state:
		previous_name = current_state.name
		current_state.exit()
	current_state = states[state_name]
	current_state.enter(previous_name)

func physics_update(delta: float) -> void:
	if current_state:
		current_state.physics_update(delta)

func uses_move_and_slide() -> bool:
	return current_state == null or current_state.uses_move_and_slide()
