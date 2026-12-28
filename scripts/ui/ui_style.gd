extends RefCounted
class_name UiStyle

## Shared styling helpers for the title/level-select screens, matching the
## dark translucent panel + colored outline look already established in
## scripts/ui/hud.gd.

const OUTLINE_COLOR := Color(0.02, 0.02, 0.03, 0.9)

static func panel_style(bg: Color, corner: int = 6, margin: float = 12.0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.corner_radius_top_left = corner
	style.corner_radius_top_right = corner
	style.corner_radius_bottom_left = corner
	style.corner_radius_bottom_right = corner
	style.content_margin_left = margin
	style.content_margin_right = margin
	style.content_margin_top = margin * 0.7
	style.content_margin_bottom = margin * 0.7
	return style

static func style_label(label: Label, size: int, color: Color) -> void:
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	label.add_theme_constant_override("outline_size", 4)

static func style_button(button: Button, accent: Color, font_size: int = 20) -> void:
	button.add_theme_font_size_override("font_size", font_size)
	button.custom_minimum_size = Vector2(240, 52)

	var normal := panel_style(Color(0.08, 0.08, 0.12, 0.75), 8, 18.0)
	normal.border_width_left = 2
	normal.border_width_right = 2
	normal.border_width_top = 2
	normal.border_width_bottom = 2
	normal.border_color = Color(accent, 0.5)

	var hover := panel_style(Color(0.16, 0.16, 0.22, 0.9), 8, 18.0)
	hover.border_width_left = 2
	hover.border_width_right = 2
	hover.border_width_top = 2
	hover.border_width_bottom = 2
	hover.border_color = accent

	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_color_override("font_color", Color(0.9, 0.9, 0.95))
	button.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	button.add_theme_color_override("font_focus_color", Color(1, 1, 1))
	button.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	button.add_theme_constant_override("outline_size", 3)
	add_hover_bounce(button)

## Wires a button with juicy hover/press feedback: a quick scale-up tween on
## hover, a snappy squash on press, and a spring back on release. Godot's
## built-in stylebox swap on hover is instant and flat on its own -- this is
## what makes the UI feel like it's reacting to the mouse, not just changing
## color under it.
static func add_hover_bounce(control: Control) -> void:
	control.pivot_offset = control.size * 0.5
	control.resized.connect(func() -> void: control.pivot_offset = control.size * 0.5)
	var tween_holder: Dictionary = {"tween": null}

	var animate := func(target: Vector2, duration: float) -> void:
		var t: Tween = tween_holder["tween"]
		if t:
			t.kill()
		t = control.create_tween()
		t.set_trans(Tween.TRANS_BACK)
		t.set_ease(Tween.EASE_OUT)
		t.tween_property(control, "scale", target, duration)
		tween_holder["tween"] = t

	control.mouse_entered.connect(func() -> void: animate.call(Vector2(1.06, 1.06), 0.15))
	control.mouse_exited.connect(func() -> void: animate.call(Vector2.ONE, 0.15))
	if control is BaseButton:
		(control as BaseButton).button_down.connect(func() -> void: animate.call(Vector2(0.93, 0.93), 0.08))
		(control as BaseButton).button_up.connect(func() -> void: animate.call(Vector2(1.06, 1.06) if control.get_global_rect().has_point(control.get_global_mouse_position()) else Vector2.ONE, 0.12))
