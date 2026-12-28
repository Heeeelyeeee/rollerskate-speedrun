extends Node
class_name SkaterState

var skater: Skater

func enter(_previous_state_name: String) -> void:
	pass

func exit() -> void:
	pass

func physics_update(_delta: float) -> void:
	pass

func uses_move_and_slide() -> bool:
	return true
