extends Node
## Central configuration. Every tunable value lives in
## res://data/balancing/game_config.json so balance can be changed
## without touching gameplay code.

const CONFIG_PATH := "res://data/balancing/game_config.json"

var data: Dictionary = {}


func _ready() -> void:
	reload()


func reload() -> void:
	data = _read_json(CONFIG_PATH)
	if data.is_empty():
		data = _fallback()
	_apply_score_config()


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		return parsed
	return {}


func _fallback() -> Dictionary:
	return {
		"board": {"rows": 8, "cols": 8},
		"score": {
			"per_cell": 1,
			"line_points": {"1": 10, "2": 20, "3": 60, "4": 120, "5": 200, "6": 300},
			"multi_line_formula": true,
			"multi_line_multiplier": 10,
			"perfect_clear_bonus": 300,
			"perfect_clear_bonus_after_sets": 0
		},
		"combo": {"max_idle_plays": 2, "start_multiplier": 1},
		"generator": {
			"guarantee_solvable": true,
			"max_attempts": 80,
			"recovery_weight": 0.30,
			"neutral_weight": 0.45,
			"challenge_weight": 0.25,
			"repeat_penalty": 0.55
		},
		"gameplay": {"tray_size": 3, "continue_enabled": true, "continue_limit": 1},
		"audio": {"music_db": -16.0, "sfx_db": -5.0},
		"accessibility": {"fps_limit": 60}
	}


func get_value(path: String, default_value: Variant = null) -> Variant:
	var node: Variant = data
	for key in path.split("/"):
		if not (node is Dictionary):
			return default_value
		if not (node as Dictionary).has(key):
			return default_value
		node = (node as Dictionary)[key]
	return node


func as_int(path: String, default_value: int = 0) -> int:
	var value: Variant = get_value(path, default_value)
	match typeof(value):
		TYPE_INT:
			return value
		TYPE_FLOAT:
			return int(value)
		TYPE_STRING:
			return int(value)
	return default_value


func as_float(path: String, default_value: float = 0.0) -> float:
	var value: Variant = get_value(path, default_value)
	match typeof(value):
		TYPE_INT, TYPE_FLOAT:
			return float(value)
		TYPE_STRING:
			return float(value)
	return default_value


func as_bool(path: String, default_value: bool = false) -> bool:
	var value: Variant = get_value(path, default_value)
	if value is bool:
		return value
	return default_value


func _apply_score_config() -> void:
	ScoreManager.configure(as_int("score/per_cell", 1),
		get_value("score/line_points", {}),
		as_int("score/perfect_clear_bonus", 300),
		as_int("score/perfect_clear_bonus_after_sets", 0))
