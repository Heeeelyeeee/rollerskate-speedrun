extends CanvasLayer
class_name FinishScreen

## Pops when SpeedrunManager reports a finished run: shows the time and
## whether it's a new best, and offers a retry. Pauses the tree like
## PauseMenu does, and mutually excludes it (see PauseMenu._unhandled_input).

const ACCENT_YELLOW := Color(1.0, 0.85, 0.35)
const ACCENT_CYAN := Color(0.1, 0.9, 1.0)

var _time_label: Label
var _new_best_label: Label
var _best_label: Label
var _score_label: Label
var _best_score_label: Label
var _retry_button: Button

func _ready() -> void:
	add_to_group("finish_screen")
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()
	SpeedrunManager.run_finished.connect(_on_run_finished)

func _build() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.03, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	center.add_child(col)

	var title := Label.new()
	title.text = "FINISH!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(title, 34, ACCENT_YELLOW)
	col.add_child(title)

	_time_label = Label.new()
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(_time_label, 26, Color(1, 1, 1))
	col.add_child(_time_label)

	_new_best_label = Label.new()
	_new_best_label.text = "NEW BEST!"
	_new_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(_new_best_label, 16, ACCENT_CYAN)
	col.add_child(_new_best_label)

	_best_label = Label.new()
	_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(_best_label, 14, Color(0.75, 0.75, 0.8))
	col.add_child(_best_label)

	var score_spacer := Control.new()
	score_spacer.custom_minimum_size = Vector2(0, 6)
	col.add_child(score_spacer)

	_score_label = Label.new()
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(_score_label, 20, ACCENT_YELLOW)
	col.add_child(_score_label)

	_best_score_label = Label.new()
	_best_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(_best_score_label, 13, Color(0.75, 0.75, 0.8))
	col.add_child(_best_score_label)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 12)
	col.add_child(spacer)

	_retry_button = Button.new()
	_retry_button.text = "RETRY (R)"
	UiStyle.style_button(_retry_button, ACCENT_CYAN, 20)
	_retry_button.pressed.connect(_on_retry_pressed)
	col.add_child(_retry_button)

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("restart_level"):
		_on_retry_pressed()
		get_viewport().set_input_as_handled()

func _on_run_finished(time: float, is_new_best: bool) -> void:
	_time_label.text = "TIME  " + SpeedrunManager.format_time(time)
	_new_best_label.visible = is_new_best
	var best := SpeedrunManager.get_best_time()
	_best_label.text = "BEST  " + SpeedrunManager.format_time(best)
	_score_label.text = "SCORE  %d" % ComboManager.score
	_best_score_label.text = "BEST SCORE  %d" % ComboManager.get_best_score()
	_open()

func _open() -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_retry_button.grab_focus()

func _on_retry_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
