extends CanvasLayer

## Autoload singleton (registered as "SceneFade") that owns one persistent
## full-screen overlay, so a fade-out before a scene change and the
## fade-in after it are the same overlay easing through the same black
## frame -- no seam, no stacked overlays left behind across scene swaps.

const FADE_TIME := 0.35

var _rect: ColorRect

func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.color = Color(0.02, 0.02, 0.03, 1.0)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.modulate.a = 1.0
	add_child(_rect)
	fade_in()

## Call from a scene's _ready() to dissolve the screen in from black.
func fade_in() -> void:
	var tween := create_tween()
	tween.tween_property(_rect, "modulate:a", 0.0, FADE_TIME)

## Fades to black, swaps the scene, then the new scene's _ready() (which
## should call fade_in()) dissolves it back in.
func go_to(path: String) -> void:
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween()
	tween.tween_property(_rect, "modulate:a", 1.0, FADE_TIME)
	tween.tween_callback(func() -> void:
		get_tree().change_scene_to_file(path)
		_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE)
