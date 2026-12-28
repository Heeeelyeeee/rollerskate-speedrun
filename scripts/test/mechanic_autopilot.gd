extends Node
class_name MechanicAutopilot

## Base class for the mechanic test scenes' scripted input sequences.
## Subclasses override _run_sequence() with a timed script of input
## presses/releases. State transitions are printed to stdout so a headless
## run can be checked without a screenshot, and can be paused with
## the "hold" flag below so --write-movie captures the pose mid-mechanic.

var _skater: Skater
var _last_state: String = ""

## When true, _run_sequence should end by holding whatever input keeps the
## mechanic active rather than releasing everything -- lets a windowed
## --write-movie capture land on a frame that's actually mid-mechanic.
var hold_pose: bool = true

func _ready() -> void:
	_skater = get_tree().get_first_node_in_group("player")
	call_deferred("_start")

func _start() -> void:
	await _run_sequence()
	await get_tree().process_frame
	await get_tree().process_frame
	_maybe_screenshot()

## Windowed-only (needs the real renderer): run with
## `-- --screenshot=path.png` to save a screenshot right after the sequence
## finishes and quit, for easy visual verification of each mechanic.
func _maybe_screenshot() -> void:
	var out_path := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot="):
			out_path = arg.substr("--screenshot=".length())
	if out_path == "":
		return
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_path)
	print("[autopilot] screenshot saved -> ", out_path)
	get_tree().quit()

func _run_sequence() -> void:
	pass # overridden by subclasses

func _process(_delta: float) -> void:
	if _skater == null or _skater.state_machine == null:
		return
	var current: SkaterState = _skater.state_machine.current_state
	var state_name: String = current.name if current else "<none>"
	if state_name != _last_state:
		print("[autopilot] frame ", Engine.get_physics_frames(), " state -> ", state_name)
		_last_state = state_name

func _press(action: String) -> void:
	Input.action_press(action)

func _release(action: String) -> void:
	Input.action_release(action)

## Fires a full press+release through the _unhandled_input pipeline, for
## actions that are only read via event handlers rather than polled.
func _tap_event(action: String) -> void:
	var pressed := InputEventAction.new()
	pressed.action = action
	pressed.pressed = true
	Input.parse_input_event(pressed)
	var released := InputEventAction.new()
	released.action = action
	released.pressed = false
	Input.parse_input_event(released)

## ignore_time_scale=true so a hitstop triggered along the way (wall ram,
## landing impact) doesn't stretch the autopilot's own timing out.
## Polls until the state machine reports state_name (or max_frames elapse),
## so a screenshot can land inside a short-lived state (e.g. Grind, WallRide)
## instead of a fixed-timer guess that may fire before or after it.
func _wait_for_state(state_name: String, max_frames: int = 300) -> void:
	var frames := 0
	while _last_state != state_name and frames < max_frames:
		await get_tree().process_frame
		frames += 1

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout
