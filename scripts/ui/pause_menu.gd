extends CanvasLayer
class_name PauseMenu

## Escape toggles this open/closed from inside a run. Pauses the tree,
## frees the mouse, and offers a way out (resume/restart/title) that
## previously didn't exist -- Escape only freed the mouse cursor.

const ACCENT_CYAN := Color(0.1, 0.9, 1.0)
const ACCENT_YELLOW := Color(1.0, 0.85, 0.35)

var _resume_button: Button

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()

func _build() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.03, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 16)
	center.add_child(col)

	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(title, 34, Color(1, 1, 1))
	col.add_child(title)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 12)
	col.add_child(spacer)

	_resume_button = Button.new()
	_resume_button.text = "RESUME"
	UiStyle.style_button(_resume_button, ACCENT_CYAN, 20)
	_resume_button.pressed.connect(close)
	col.add_child(_resume_button)

	var restart_button := Button.new()
	restart_button.text = "RESTART LEVEL"
	UiStyle.style_button(restart_button, ACCENT_YELLOW, 18)
	restart_button.pressed.connect(_on_restart_pressed)
	col.add_child(restart_button)

	var title_button := Button.new()
	title_button.text = "TITLE SCREEN"
	UiStyle.style_button(title_button, Color(0.6, 0.6, 0.65), 16)
	title_button.pressed.connect(_on_title_pressed)
	col.add_child(title_button)

	var quit_button := Button.new()
	quit_button.text = "QUIT"
	UiStyle.style_button(quit_button, Color(0.6, 0.6, 0.65), 16)
	quit_button.pressed.connect(_on_quit_pressed)
	col.add_child(quit_button)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		var finish_screen := get_tree().get_first_node_in_group("finish_screen")
		if not visible and finish_screen and finish_screen.visible:
			return
		if visible:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()

func open() -> void:
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_resume_button.grab_focus()

func close() -> void:
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_title_pressed() -> void:
	get_tree().paused = false
	SceneFade.go_to("res://scenes/ui/title_screen.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()
