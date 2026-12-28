extends CanvasLayer
class_name CountdownOverlay

## Shown for a beat before each run starts. Main defers SpeedrunManager's
## start_run() until play() resolves, so the clock never eats the level's
## instantiation hitch and the player gets a clear "go" instant instead of
## the timer just silently ticking while they're still getting oriented.

const STEPS := ["3", "2", "1", "GO!"]
const STEP_TIME := 0.7

var _label: Label

func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()

func _build() -> void:
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(_label, 64, Color(1, 1, 1))
	_label.resized.connect(func() -> void: _label.pivot_offset = _label.size * 0.5)
	center.add_child(_label)

func play() -> void:
	visible = true
	for text in STEPS:
		_label.text = text
		_label.modulate.a = 1.0
		_label.scale = Vector2(1.4, 1.4)
		var tween := create_tween()
		tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(_label, "scale", Vector2.ONE, 0.18)
		await get_tree().create_timer(STEP_TIME, true, false, true).timeout
	visible = false
