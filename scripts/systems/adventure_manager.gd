extends Node
## Adventure mode: 100 data driven levels, unlock chain, rewards.

const LEVELS_PATH := "res://data/levels/adventure_levels.json"

const THEME_REWARDS := {
	10: "aurora",
	25: "neon",
	40: "candy",
	60: "crystal",
	80: "rainbow",
	100: "minimal"
}

var levels: Array[Dictionary] = []


func _ready() -> void:
	load_levels()


func load_levels() -> void:
	levels.clear()
	var file := FileAccess.open(LEVELS_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary and parsed.has("levels"):
		for entry in parsed["levels"]:
			if entry is Dictionary:
				levels.append(entry)


func level_count() -> int:
	return levels.size()


func get_level(level_id: int) -> Dictionary:
	for level in levels:
		if int(level.get("id", -1)) == level_id:
			return level
	if level_id >= 1 and level_id <= levels.size():
		return levels[level_id - 1]
	return {}


func level_index(level_id: int) -> int:
	for i in levels.size():
		if int(levels[i].get("id", -1)) == level_id:
			return i
	return -1


func is_unlocked(level_id: int) -> bool:
	return Save.is_level_unlocked(level_id)


func is_completed(level_id: int) -> bool:
	return Save.is_level_completed(level_id)


func start_level(level_id: int) -> bool:
	var level := get_level(level_id)
	if level.is_empty():
		return false
	if not Save.is_level_unlocked(level_id):
		return false
	var goal := {"type": str(level.get("goal_type", "score")), "target": int(level.get("target", 0))}
	var options := {
		"level_id": level_id,
		"moves_limit": int(level.get("moves", 0)),
		"goal": goal,
		"rescue_limit": 0
	}
	Game.new_game(int(level.get("seed", level_id * 7919)), "adventure", options)
	if str(goal["type"]) == "crystals":
		Game.seed_crystals(int(goal["target"]))
	return true


func goal_text(level: Dictionary) -> String:
	var kind := str(level.get("goal_type", "score"))
	var target := int(level.get("target", 0))
	match kind:
		"lines":
			return Loc.tf("goal_lines", [Loc.format_number(target)])
		"cells":
			return Loc.tf("goal_cells", [Loc.format_number(target)])
		"crystals":
			return Loc.tf("goal_crystals", [Loc.format_number(target)])
	return Loc.tf("goal_score", [Loc.format_number(target)])


func complete_level(level_id: int) -> void:
	Save.complete_level(level_id)
	var reward: String = THEME_REWARDS.get(level_id, "")
	if not reward.is_empty():
		Save.unlock_theme(reward)
	Ach.check_all()


func next_level(level_id: int) -> int:
	var index := level_index(level_id)
	if index < 0 or index + 1 >= levels.size():
		return -1
	return int(levels[index + 1].get("id", -1))


func progress_ratio() -> float:
	if levels.is_empty():
		return 0.0
	var adventure: Dictionary = Save.data.get("adventure", {})
	var completed: Array = adventure.get("completed", [])
	return clampf(float(completed.size()) / float(levels.size()), 0.0, 1.0)
