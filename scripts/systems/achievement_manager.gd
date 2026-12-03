extends Node
## Local achievement engine. Definitions live in data/achievements.json
## with inline translations, so new achievements need no code.

signal achievement_unlocked(id: String, title: String, description: String)

const PATH := "res://data/achievements.json"

var definitions: Array[Dictionary] = []


func _ready() -> void:
	load_definitions()


func load_definitions() -> void:
	definitions.clear()
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary and parsed.has("achievements"):
		for entry in parsed["achievements"]:
			if entry is Dictionary:
				definitions.append(entry)


func check_all() -> Array[String]:
	var newly: Array[String] = []
	var stats := Save.get_stats()
	for def in definitions:
		var id := str(def.get("id", ""))
		if id.is_empty() or Save.has_achievement(id):
			continue
		var value := _metric(str(def.get("type", "")), stats)
		if value >= int(def.get("target", 1)):
			if Save.unlock_achievement(id):
				newly.append(id)
				achievement_unlocked.emit(id, title(def), description(def))
	return newly


func _metric(kind: String, stats: Dictionary) -> int:
	match kind:
		"games":
			return int(stats.get("games", 0))
		"best_score":
			return maxi(int(Save.get_best("classic")), int(Save.get_best("adventure")))
		"max_combo":
			return int(stats.get("max_combo", 0))
		"lines":
			return int(stats.get("lines", 0))
		"blocks":
			return int(stats.get("blocks", 0))
		"perfect":
			return int(stats.get("perfect_clears", 0))
		"levels":
			return int(stats.get("levels", 0))
		"dailies":
			return int(stats.get("dailies", 0))
		"streak":
			return int(stats.get("streak", 0))
	return 0


func title(def: Dictionary) -> String:
	var names: Dictionary = def.get("name", {})
	return str(names.get(Loc.language, names.get("en", def.get("id", ""))))


func description(def: Dictionary) -> String:
	var descs: Dictionary = def.get("desc", {})
	return str(descs.get(Loc.language, descs.get("en", "")))


func progress(def: Dictionary) -> float:
	var stats := Save.get_stats()
	var value := _metric(str(def.get("type", "")), stats)
	var target := maxi(1, int(def.get("target", 1)))
	return clampf(float(value) / float(target), 0.0, 1.0)


func total_unlocked() -> int:
	var count := 0
	for def in definitions:
		if Save.has_achievement(str(def.get("id", ""))):
			count += 1
	return count
