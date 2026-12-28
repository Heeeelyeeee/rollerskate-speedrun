extends Node3D

const LEVEL_PATH := "res://scenes/level/test_course.tscn"

@onready var level_root: Node3D = $LevelRoot
@onready var skater: Skater = $Skater
@onready var countdown_overlay: CountdownOverlay = $CountdownOverlay

func _ready() -> void:
	SceneFade.fade_in()
	var level_instance: Node = load(LEVEL_PATH).instantiate()
	level_root.add_child(level_instance)
	var spawn := level_instance.get_node_or_null("PlayerSpawn")
	if spawn is Node3D:
		var xform: Transform3D = (spawn as Node3D).global_transform
		skater.set_spawn_transform(xform)
		# CameraRig latches its yaw from the skater's rotation once, in its own
		# _ready() -- which already ran (child-before-parent) before this
		# repositioning, so it needs an explicit resync or it'd start facing
		# the skater.tscn-authored direction instead of the spawn's.
		(skater.camera_pivot as CameraRig).cam_yaw = xform.basis.get_euler().y
	_start_run_after_countdown()

# Freezes the world for a 3-2-1-GO beat before starting the timer, so the run
# clock never eats the level's instantiation hitch and the player always gets
# a clear moment to get oriented before they're expected to move.
func _start_run_after_countdown() -> void:
	get_tree().paused = true
	await countdown_overlay.play()
	get_tree().paused = false
	SpeedrunManager.start_run(get_tree().get_nodes_in_group("checkpoints").size())

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart_level"):
		get_tree().reload_current_scene()
		get_viewport().set_input_as_handled()
