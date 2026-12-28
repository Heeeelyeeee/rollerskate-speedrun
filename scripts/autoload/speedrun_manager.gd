extends Node

## Autoload singleton ("SpeedrunManager"): owns the live run timer,
## checkpoint progress for the current attempt, and best-time persistence
## across sessions.

signal run_started
signal run_finished(time: float, is_new_best: bool)
# delta_vs_best is this checkpoint's elapsed time minus the best run's time at
# the same checkpoint (negative = ahead of best pace); has_best is false when
# no best run exists yet to compare against.
signal checkpoint_reached(index: int, total: int, delta_vs_best: float, has_best: bool)

const SAVE_PATH := "user://speedrun_best_times.json"
const BEST_TIME_KEY := "main"

var _running: bool = false
var _elapsed: float = 0.0
var _checkpoint_count: int = 0
var _checkpoint_total: int = 0
var _best_times: Dictionary = {}
var _best_splits: Dictionary = {}
var _current_splits: Array = []

func _ready() -> void:
	_load_best_times()

func _process(delta: float) -> void:
	if _running:
		_elapsed += delta

func start_run(total_checkpoints: int = 0) -> void:
	_running = true
	_elapsed = 0.0
	_checkpoint_count = 0
	_checkpoint_total = total_checkpoints
	_current_splits = []
	run_started.emit()

func is_running() -> bool:
	return _running

func get_elapsed() -> float:
	return _elapsed

func reach_checkpoint() -> void:
	if not _running:
		return
	_checkpoint_count += 1
	_current_splits.append(_elapsed)
	var best_split: Array = _best_splits.get(BEST_TIME_KEY, [])
	var has_best := _checkpoint_count - 1 < best_split.size()
	var delta_vs_best := (_elapsed - float(best_split[_checkpoint_count - 1])) if has_best else 0.0
	checkpoint_reached.emit(_checkpoint_count, _checkpoint_total, delta_vs_best, has_best)

func get_checkpoint_progress() -> Vector2i:
	return Vector2i(_checkpoint_count, _checkpoint_total)

func finish_run() -> void:
	if not _running:
		return
	_running = false
	var time := _elapsed
	var previous_best: float = _best_times.get(BEST_TIME_KEY, -1.0)
	var is_new_best := previous_best < 0.0 or time < previous_best
	if is_new_best:
		_best_times[BEST_TIME_KEY] = time
		_best_splits[BEST_TIME_KEY] = _current_splits.duplicate()
		_save_best_times()
	run_finished.emit(time, is_new_best)

func get_best_time() -> float:
	return _best_times.get(BEST_TIME_KEY, -1.0)

func format_time(t: float) -> String:
	if t < 0.0:
		return "--:--.---"
	# Round once, so 1.9996 becomes 2.000 instead of 1.1000.
	var total_millis := int(round(t * 1000.0))
	var minutes := total_millis / 60000
	var seconds := (total_millis / 1000) % 60
	return "%02d:%02d.%03d" % [minutes, seconds, total_millis % 1000]

func _load_best_times() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		_best_times = parsed.get("times", {})
		_best_splits = parsed.get("splits", {})

func _save_best_times() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"times": _best_times, "splits": _best_splits}))
