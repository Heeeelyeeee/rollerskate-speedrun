extends Node

## Autoload singleton ("ComboManager"): scores trick chains built entirely
## from the existing movement states (Air, Grind, WallRide, Drift) rather
## than needing new trick inputs. Each state's natural payoff -- airtime,
## rail distance, wall time, drift angle -- becomes a scored trick when it
## ends, and stringing several together before settling on the ground raises
## the multiplier. Landing and standing still lets it decay back to x1.

signal score_changed(total_score: int)
signal trick_scored(points: int, label: String, multiplier: int, total_score: int)
signal combo_dropped(total_score: int)

const MAX_MULTIPLIER := 8
const GROUND_SETTLE_TIME := 0.4 # seconds standing on Ground before the multiplier resets

var score: int = 0
var multiplier: int = 1

var _best_score: int = 0
var _chain_active: bool = false
var _ground_settle_t: float = 0.0

const SAVE_PATH := "user://combo_best_score.json"

func _ready() -> void:
	_load_best_score()
	SpeedrunManager.run_started.connect(reset_run)
	SpeedrunManager.run_finished.connect(_on_run_finished)

func reset_run() -> void:
	score = 0
	multiplier = 1
	_chain_active = false
	_ground_settle_t = 0.0
	score_changed.emit(score)

func get_best_score() -> int:
	return _best_score

# Called from Air/Grind/WallRide/Drift.enter() -- arms the chain and cancels
# the ground-settle countdown so launching into a new trick before it expires
# keeps the multiplier climbing instead of resetting it.
func notify_trick_started() -> void:
	_ground_settle_t = 0.0
	_chain_active = true

# Called every physics frame the skater is in Ground -- once it's been
# standing on solid ground this long without starting a new trick, the chain
# ends and the multiplier drops back to x1 (banked score is untouched).
func notify_grounded(delta: float) -> void:
	if not _chain_active:
		return
	_ground_settle_t += delta
	if _ground_settle_t >= GROUND_SETTLE_TIME:
		_end_chain()

# Called when the skater bails (falls off / manually respawns) -- ends the
# chain immediately instead of waiting out the settle timer.
func notify_bail() -> void:
	if _chain_active:
		_end_chain()

func _end_chain() -> void:
	_chain_active = false
	_ground_settle_t = 0.0
	if multiplier > 1:
		multiplier = 1
		combo_dropped.emit(score)

func award_trick(base_points: int, label: String) -> void:
	if base_points <= 0:
		return
	_chain_active = true
	_ground_settle_t = 0.0
	var used_multiplier := multiplier
	var points := base_points * used_multiplier
	score += points
	multiplier = min(multiplier + 1, MAX_MULTIPLIER)
	trick_scored.emit(points, label, used_multiplier, score)
	score_changed.emit(score)

func _on_run_finished(_time: float, _is_new_best: bool) -> void:
	if score > _best_score:
		_best_score = score
		_save_best_score()

func _load_best_score() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary and parsed.has("best_score"):
		_best_score = int(parsed["best_score"])

func _save_best_score() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"best_score": _best_score}))
