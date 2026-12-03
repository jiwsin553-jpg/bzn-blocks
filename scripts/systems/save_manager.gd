extends Node
## Atomic, versioned local persistence. Nothing leaves the device.
## Writes go to a temp file and are renamed into place; a .bak copy is
## kept so a corrupt write can never destroy the player's progress.

const SAVE_PATH := "user://bzn_save.json"
const BAK_PATH := "user://bzn_save.bak"
const SAVE_VERSION := 3

var data: Dictionary = {}


func _ready() -> void:
	load_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT \
			or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()


func load_game() -> void:
	var loaded := _read(SAVE_PATH)
	if loaded.is_empty():
		loaded = _read(BAK_PATH)
	if loaded.is_empty() or not loaded.has("version"):
		data = _defaults()
	else:
		data = _migrate(loaded)
	_ensure_shape()
	save_game()


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	return {}


func save_game() -> void:
	_ensure_shape()
	data["meta"]["updated"] = int(Time.get_unix_time_from_system())
	var text := JSON.stringify(data, "\t")
	var file := FileAccess.open(SAVE_PATH + ".tmp", FileAccess.WRITE)
	if file == null:
		return
	file.store_string(text)
	file.flush()
	file.close()
	var check := _read(SAVE_PATH + ".tmp")
	if check.is_empty():
		return
	var absolute := ProjectSettings.globalize_path(SAVE_PATH)
	var backup := ProjectSettings.globalize_path(BAK_PATH)
	var temp := ProjectSettings.globalize_path(SAVE_PATH + ".tmp")
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.copy_absolute(absolute, backup)
		DirAccess.remove_absolute(absolute)
	DirAccess.rename_absolute(temp, absolute)


func _defaults() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"settings": {
			"music": Config.as_bool("audio/default_music", true),
			"sfx": Config.as_bool("audio/default_sfx", true),
			"haptics": Config.as_bool("audio/default_haptics", true),
			"language": "pt_BR",
			"theme": "classic_blue",
			"reduce_motion": Config.as_bool("accessibility/reduce_motion", false),
			"high_contrast": Config.as_bool("accessibility/high_contrast", false),
			"colorblind": Config.as_bool("accessibility/colorblind_symbols", false),
			"fps_limit": Config.as_int("accessibility/fps_limit", 60)
		},
		"stats": {
			"games": 0,
			"total_score": 0,
			"time": 0.0,
			"blocks": 0,
			"lines": 0,
			"max_combo": 0,
			"perfect_clears": 0,
			"levels": 0,
			"dailies": 0,
			"streak": 0,
			"last_daily": ""
		},
		"best": {"classic": 0, "daily": 0, "adventure": 0},
		"level_best": {},
		"adventure": {"unlocked": 1, "completed": [], "stars": {}},
		"daily": {"history": {}, "streak": 0, "last": ""},
		"achievements": {"unlocked": {}},
		"themes_unlocked": ["classic_blue", "midnight"],
		"active_game": {},
		"meta": {
			"created": int(Time.get_unix_time_from_system()),
			"updated": int(Time.get_unix_time_from_system()),
			"installs": 1
		}
	}


func _migrate(loaded: Dictionary) -> Dictionary:
	var base := _defaults()
	var merged := _deep_merge(base, loaded)
	merged["version"] = SAVE_VERSION
	return merged


func _deep_merge(base: Dictionary, other: Dictionary) -> Dictionary:
	var out := base.duplicate(true)
	for key in other.keys():
		if out.has(key) and out[key] is Dictionary and other[key] is Dictionary:
			out[key] = _deep_merge(out[key], other[key])
		else:
			out[key] = other[key]
	return out


func _ensure_shape() -> void:
	var defaults := _defaults()
	if not (data.get("settings") is Dictionary):
		data["settings"] = defaults["settings"]
	for key in defaults.keys():
		if not data.has(key):
			data[key] = defaults[key]
	for key in (defaults["settings"] as Dictionary).keys():
		if not (data["settings"] as Dictionary).has(key):
			(data["settings"] as Dictionary)[key] = (defaults["settings"] as Dictionary)[key]
	if not (data.get("stats") is Dictionary):
		data["stats"] = defaults["stats"]


func get_setting(key: String, fallback: Variant = null) -> Variant:
	var settings: Dictionary = data.get("settings", {})
	return settings.get(key, fallback)


func set_setting(key: String, value: Variant) -> void:
	var settings: Dictionary = data.get("settings", {})
	settings[key] = value
	data["settings"] = settings
	save_game()


func get_stats() -> Dictionary:
	return data.get("stats", {})


func get_best(mode: String, level_id: int = 0) -> int:
	if mode == "adventure" and level_id > 0:
		var per_level: Dictionary = data.get("level_best", {})
		return int(per_level.get(str(level_id), 0))
	var best: Dictionary = data.get("best", {})
	return int(best.get(mode, 0))


func finish_game(summary: Dictionary) -> void:
	var stats: Dictionary = data.get("stats", {})
	var score := int(summary.get("score", 0))
	stats["games"] = int(stats.get("games", 0)) + 1
	stats["total_score"] = int(stats.get("total_score", 0)) + score
	stats["blocks"] = int(stats.get("blocks", 0)) + int(summary.get("blocks", 0))
	stats["lines"] = int(stats.get("lines", 0)) + int(summary.get("lines", 0))
	stats["max_combo"] = maxi(int(stats.get("max_combo", 0)), int(summary.get("max_combo", 0)))
	stats["perfect_clears"] = int(stats.get("perfect_clears", 0)) + int(summary.get("perfect_clears", 0))
	stats["time"] = float(stats.get("time", 0.0)) + Game.elapsed
	data["stats"] = stats
	var mode := str(summary.get("mode", "classic"))
	var level_id := int(summary.get("level_id", 0))
	if mode == "adventure" and level_id > 0:
		var per_level: Dictionary = data.get("level_best", {})
		per_level[str(level_id)] = maxi(int(per_level.get(str(level_id), 0)), score)
		data["level_best"] = per_level
		data["best"]["adventure"] = maxi(int(data["best"].get("adventure", 0)), score)
	else:
		data["best"][mode] = maxi(int(data["best"].get(mode, 0)), score)
	data["active_game"] = {}
	save_game()


func record_perfect_clear() -> void:
	var stats: Dictionary = data.get("stats", {})
	stats["perfect_clears"] = int(stats.get("perfect_clears", 0)) + 1
	data["stats"] = stats


func set_active_game(state: Dictionary) -> void:
	data["active_game"] = state


func get_active_game() -> Dictionary:
	return data.get("active_game", {})


func clear_active_game() -> void:
	data["active_game"] = {}
	save_game()


func unlock_level(level_id: int) -> void:
	var adventure: Dictionary = data.get("adventure", {})
	adventure["unlocked"] = maxi(int(adventure.get("unlocked", 1)), level_id + 1)
	data["adventure"] = adventure


func complete_level(level_id: int) -> void:
	var adventure: Dictionary = data.get("adventure", {})
	var completed: Array = adventure.get("completed", [])
	if not completed.has(level_id):
		completed.append(level_id)
	adventure["completed"] = completed
	adventure["unlocked"] = maxi(int(adventure.get("unlocked", 1)), level_id + 1)
	data["adventure"] = adventure
	var stats: Dictionary = data.get("stats", {})
	stats["levels"] = completed.size()
	data["stats"] = stats
	save_game()


func is_level_completed(level_id: int) -> bool:
	var adventure: Dictionary = data.get("adventure", {})
	return (adventure.get("completed", []) as Array).has(level_id)


func is_level_unlocked(level_id: int) -> bool:
	var adventure: Dictionary = data.get("adventure", {})
	return level_id <= int(adventure.get("unlocked", 1))


func record_daily(date_key: String, score: int, medal: int) -> void:
	var daily: Dictionary = data.get("daily", {})
	var history: Dictionary = daily.get("history", {})
	history[date_key] = {"score": score, "medal": medal}
	daily["history"] = history
	var last := str(daily.get("last", ""))
	if last != date_key:
		if last != "" and _is_yesterday(last, date_key):
			daily["streak"] = int(daily.get("streak", 0)) + 1
		else:
			daily["streak"] = 1
		daily["last"] = date_key
	data["daily"] = daily
	data["best"]["daily"] = maxi(int(data["best"].get("daily", 0)), score)
	var stats: Dictionary = data.get("stats", {})
	stats["dailies"] = history.size()
	stats["streak"] = int(daily.get("streak", 0))
	data["stats"] = stats
	save_game()


func daily_history() -> Dictionary:
	return data.get("daily", {}).get("history", {})


func _is_yesterday(previous: String, current: String) -> bool:
	var a := Time.get_unix_time_from_datetime_string(previous + "T00:00:00")
	var b := Time.get_unix_time_from_datetime_string(current + "T00:00:00")
	return int(b - a) == 86400


func unlock_achievement(id: String) -> bool:
	var achievements: Dictionary = data.get("achievements", {})
	var unlocked: Dictionary = achievements.get("unlocked", {})
	if unlocked.has(id):
		return false
	unlocked[id] = int(Time.get_unix_time_from_system())
	achievements["unlocked"] = unlocked
	data["achievements"] = achievements
	save_game()
	return true


func has_achievement(id: String) -> bool:
	var achievements: Dictionary = data.get("achievements", {})
	return (achievements.get("unlocked", {}) as Dictionary).has(id)


func unlock_theme(id: String) -> void:
	var themes: Array = data.get("themes_unlocked", [])
	if not themes.has(id):
		themes.append(id)
		data["themes_unlocked"] = themes
		save_game()


func is_theme_unlocked(id: String) -> bool:
	return (data.get("themes_unlocked", []) as Array).has(id)


func reset_progress() -> void:
	var settings: Dictionary = data.get("settings", {}).duplicate(true)
	data = _defaults()
	data["settings"] = settings
	save_game()


func average_score() -> int:
	var stats: Dictionary = data.get("stats", {})
	var games := int(stats.get("games", 0))
	if games <= 0:
		return 0
	return int(float(stats.get("total_score", 0)) / float(games))
