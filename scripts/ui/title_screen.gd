extends Control
class_name TitleScreen

const BG_TOP := Color(0.05, 0.03, 0.08, 1.0)
const BG_BOTTOM := Color(0.22, 0.08, 0.14, 1.0)
const ACCENT_PINK := Color(1.0, 0.1, 0.7)
const ACCENT_CYAN := Color(0.1, 0.9, 1.0)

var _play_button: Button

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_background()
	_build_content()
	SceneFade.fade_in()
	_play_button.grab_focus()

func _build_background() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, BG_TOP)
	gradient.set_color(1, BG_BOTTOM)
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	tex.width = 4
	tex.height = 4

	var bg := TextureRect.new()
	bg.texture = tex
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_build_skyline()

# A flat silhouette skyline pinned to the bottom edge, matching the color
# language of the in-game DistantSkyline backdrop -- ties the menu to the
# world instead of floating in a plain gradient.
func _build_skyline() -> void:
	var anchor := Control.new()
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	anchor.custom_minimum_size = Vector2(0, 130)
	anchor.offset_top = -130
	add_child(anchor)

	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var count := 14
	for i in range(count):
		var w: float = 1.0 / float(count)
		var h_ratio: float = rng.randf_range(0.35, 1.0)
		var building := ColorRect.new()
		building.color = Color(0.16, 0.12, 0.22, 1.0).lerp(Color(0.24, 0.16, 0.3, 1.0), rng.randf())
		building.mouse_filter = Control.MOUSE_FILTER_IGNORE
		building.anchor_left = w * i
		building.anchor_right = w * (i + 1)
		building.anchor_top = 1.0 - h_ratio
		building.anchor_bottom = 1.0
		building.offset_left = 2
		building.offset_right = -2
		anchor.add_child(building)
		if rng.randf() < 0.6:
			var window := ColorRect.new()
			window.color = Color(1.0, 0.82, 0.45, 0.85)
			window.mouse_filter = Control.MOUSE_FILTER_IGNORE
			window.anchor_left = 0.35
			window.anchor_right = 0.65
			window.anchor_top = 0.12
			window.anchor_bottom = 0.22
			building.add_child(window)

func _build_content() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	center.add_child(col)

	var title := Label.new()
	title.text = "ROLLERSKATE\nSPEEDRUN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.pivot_offset = Vector2(220, 60)
	UiStyle.style_label(title, 46, Color(1, 1, 1))
	col.add_child(title)
	_pulse(title)

	var subtitle := Label.new()
	subtitle.text = "skate. grind. beat the clock."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyle.style_label(subtitle, 16, ACCENT_CYAN)
	col.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 24)
	col.add_child(spacer)

	var play_button := Button.new()
	play_button.text = "PLAY"
	UiStyle.style_button(play_button, ACCENT_PINK, 22)
	play_button.pressed.connect(_on_play_pressed)
	col.add_child(play_button)
	_play_button = play_button

	var quit_button := Button.new()
	quit_button.text = "QUIT"
	UiStyle.style_button(quit_button, Color(0.6, 0.6, 0.65), 18)
	quit_button.pressed.connect(_on_quit_pressed)
	col.add_child(quit_button)

	# Entrance: whole column fades and scales up from slightly small, so the
	# menu feels like it arrives rather than just appearing. Animating scale
	# and modulate (not position) so the CenterContainer's own layout pass
	# can't fight the effect.
	col.pivot_offset = Vector2(140, 140)
	col.modulate.a = 0.0
	col.scale = Vector2(0.92, 0.92)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(col, "modulate:a", 1.0, 0.45)
	tween.parallel().tween_property(col, "scale", Vector2.ONE, 0.45)

# Slow breathing scale on the title so the title screen doesn't sit
# perfectly static while the player reads it.
func _pulse(label: Label) -> void:
	var tween := create_tween()
	tween.set_loops()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(label, "scale", Vector2(1.03, 1.03), 1.6)
	tween.tween_property(label, "scale", Vector2.ONE, 1.6)

func _on_play_pressed() -> void:
	SceneFade.go_to("res://scenes/main/main.tscn")

func _on_quit_pressed() -> void:
	get_tree().quit()
