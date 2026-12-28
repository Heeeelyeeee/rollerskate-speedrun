extends CanvasLayer
class_name SkaterHud

const STATE_DISPLAY := {
	"Ground": ["SKATING", Color(0.85, 0.85, 0.92)],
	"Air": ["AIRBORNE", Color(0.1, 0.9, 1.0)],
	"Grind": ["GRINDING", Color(1.0, 0.85, 0.35)],
	"WallRide": ["WALLRIDING", Color(1.0, 0.1, 0.7)],
	"Drift": ["DRIFTING", Color(0.6, 1.0, 0.15)],
}
var _skater: Skater = null
var _state_label: Label
var _speed_label: Label
var _state_tween: Tween
var _last_state_name: String = ""

var _timer_label: Label
var _best_label: Label
var _checkpoint_label: Label

var _score_label: Label
var _combo_label: Label
var _popup_label: Label
var _popup_tween: Tween

func _ready() -> void:
	layer = 1
	_skater = get_tree().get_first_node_in_group("player") as Skater
	_build_legend()
	_build_status()
	_build_timer_panel()
	_build_score_panel()
	ComboManager.score_changed.connect(_on_score_changed)
	ComboManager.trick_scored.connect(_on_trick_scored)
	ComboManager.combo_dropped.connect(_on_combo_dropped)
	_on_score_changed(ComboManager.score)

func _build_timer_panel() -> void:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 16)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.add_theme_stylebox_override("panel", _build_panel_style())
	add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(col)

	_timer_label = Label.new()
	_timer_label.text = "00:00.000"
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_timer_label, 24, Color(1, 1, 1))
	col.add_child(_timer_label)

	var sub_row := HBoxContainer.new()
	sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_row.add_theme_constant_override("separation", 16)
	col.add_child(sub_row)

	_best_label = Label.new()
	_best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_best_label, 13, Color(1.0, 0.85, 0.35))
	sub_row.add_child(_best_label)

	_checkpoint_label = Label.new()
	_checkpoint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_checkpoint_label, 13, Color(0.1, 0.9, 1.0))
	_checkpoint_label.visible = false
	sub_row.add_child(_checkpoint_label)

	_update_best_label()
	SpeedrunManager.checkpoint_reached.connect(_on_checkpoint_reached)
	SpeedrunManager.run_started.connect(_update_best_label)

func _build_score_panel() -> void:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.add_theme_stylebox_override("panel", _build_panel_style())
	add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(col)

	_score_label = Label.new()
	_score_label.text = "SCORE 0"
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_score_label, 22, Color(1, 1, 1))
	col.add_child(_score_label)

	_combo_label = Label.new()
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_combo_label, 15, Color(1.0, 0.85, 0.35))
	_combo_label.visible = false
	col.add_child(_combo_label)

	_popup_label = Label.new()
	_popup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(_popup_label, 15, Color(0.1, 0.9, 1.0))
	_popup_label.visible = false
	_popup_label.pivot_offset = Vector2(60, 12)
	_popup_label.resized.connect(func() -> void: _popup_label.pivot_offset = _popup_label.size * 0.5)
	col.add_child(_popup_label)

func _on_score_changed(total_score: int) -> void:
	_score_label.text = "SCORE %d" % total_score

func _on_trick_scored(points: int, label: String, multiplier: int, _total_score: int) -> void:
	_combo_label.visible = multiplier > 1
	_combo_label.text = "COMBO x%d" % multiplier

	_popup_label.text = "+%d %s" % [points, label]
	_popup_label.visible = true
	_popup_label.modulate.a = 1.0
	_popup_label.scale = Vector2(1.3, 1.3)
	if _popup_tween:
		_popup_tween.kill()
	_popup_tween = create_tween()
	_popup_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_popup_tween.tween_property(_popup_label, "scale", Vector2.ONE, 0.18)
	_popup_tween.tween_interval(0.7)
	_popup_tween.tween_property(_popup_label, "modulate:a", 0.0, 0.3)
	_popup_tween.tween_callback(func() -> void: _popup_label.visible = false)

func _on_combo_dropped(_total_score: int) -> void:
	_combo_label.visible = false

func _update_best_label() -> void:
	var best := SpeedrunManager.get_best_time()
	_best_label.text = "BEST " + SpeedrunManager.format_time(best)
	_checkpoint_label.visible = false

func _on_checkpoint_reached(index: int, total: int, delta_vs_best: float, has_best: bool) -> void:
	var suffix := ""
	if has_best:
		var sign_str := "-" if delta_vs_best <= 0.0 else "+"
		suffix = "  %s%.2f" % [sign_str, absf(delta_vs_best)]
		_checkpoint_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.5) if delta_vs_best <= 0.0 else Color(1.0, 0.4, 0.4))
	else:
		_checkpoint_label.add_theme_color_override("font_color", Color(0.1, 0.9, 1.0))
	_checkpoint_label.text = "CP %d/%d%s" % [index, total, suffix]
	_checkpoint_label.visible = true

func _build_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.08, 0.55)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style

func _style_label(label: Label, size: int, color: Color) -> void:
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03, 0.9))
	label.add_theme_constant_override("outline_size", 4)

func _build_legend() -> void:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	panel.add_theme_stylebox_override("panel", _build_panel_style())
	add_child(panel)

	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	panel.add_child(rows)

	var title := Label.new()
	title.text = "CONTROLS"
	_style_label(title, 14, Color(0.6, 0.9, 1.0))
	rows.add_child(title)

	for line in [["WASD", "Move"], ["MOUSE", "Camera"], ["SPACE", "Jump x2 / Walljump"], ["SHIFT", "Drift / Wallride"], ["CTRL", "Handbrake"], ["BKSP", "Respawn at CP"], ["R", "Restart"], ["ESC", "Pause"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		rows.add_child(row)

		var key := Label.new()
		key.text = line[0]
		key.custom_minimum_size = Vector2(56, 0)
		_style_label(key, 13, Color(1.0, 1.0, 1.0))
		row.add_child(key)

		var action := Label.new()
		action.text = line[1]
		_style_label(action, 13, Color(0.75, 0.75, 0.8))
		row.add_child(action)

func _build_status() -> void:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.add_theme_stylebox_override("panel", _build_panel_style())
	add_child(panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	panel.add_child(col)

	_state_label = Label.new()
	_state_label.text = "SKATING"
	_style_label(_state_label, 26, Color(0.85, 0.85, 0.92))
	col.add_child(_state_label)

	_speed_label = Label.new()
	_speed_label.text = "SPD 0"
	_style_label(_speed_label, 14, Color(0.75, 0.75, 0.8))
	col.add_child(_speed_label)

func _process(_delta: float) -> void:
	_timer_label.text = SpeedrunManager.format_time(SpeedrunManager.get_elapsed())
	if _skater == null or not is_instance_valid(_skater):
		_skater = get_tree().get_first_node_in_group("player") as Skater
		return

	var speed: float = Vector3(_skater.velocity.x, 0.0, _skater.velocity.z).length()
	_speed_label.text = "SPD %d" % int(round(speed))

	var state_name := ""
	if _skater.state_machine and _skater.state_machine.current_state:
		state_name = _skater.state_machine.current_state.name
	var display: Array = STATE_DISPLAY.get(state_name, ["", Color.WHITE])
	_state_label.text = display[0]
	_state_label.add_theme_color_override("font_color", display[1])
	if state_name != _last_state_name:
		_last_state_name = state_name
		_state_label.pivot_offset = Vector2(0, 18)
		if _state_tween:
			_state_tween.kill()
		_state_label.scale = Vector2(1.2, 1.2)
		_state_tween = create_tween()
		_state_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_state_tween.tween_property(_state_label, "scale", Vector2.ONE, 0.22)
