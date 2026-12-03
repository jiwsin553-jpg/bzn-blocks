extends Node
## Match state machine. Owns the board, the tray, scoring and persistence
## of the running game. Rendering listens to signals, never the other way.

signal board_changed
signal score_changed(score: int, gained: int)
signal combo_changed(count: int, idle: int)
signal pieces_changed
signal move_resolved(result: Dictionary)
signal line_cleared(rows: PackedInt32Array, cols: PackedInt32Array, combo: int, gained: int, entries: Array)
signal perfect_clear_event(gained: int, sets_used: int)
signal game_over_event(result: Dictionary)
signal record_event(score: int)

enum State { IDLE, PLAYING, GAMEOVER }

var state: State = State.IDLE
var board: BoardModel = BoardModel.new()
var generator: PieceGenerator
var combo: ComboManager = ComboManager.new(2)
var pieces: Array[Dictionary] = []

var score: int = 0
var best: int = 0
var lines_total: int = 0
var blocks_total: int = 0
var sets_used: int = 0
var moves_used: int = 0
var seed_value: int = 0
var mode: String = "classic"
var level_id: int = 0
var moves_limit: int = 0
var goal: Dictionary = {}
var goal_progress: int = 0
var crystals: int = 0
var cells_cleared: int = 0
var rescue_used: int = 0
var rescue_limit: int = 1
var record_beaten: bool = false
var elapsed: float = 0.0
var moved: bool = false

var _max_combo: int = 0
var _perfect_clears: int = 0


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	if state == State.PLAYING:
		elapsed += delta


func new_game(p_seed: int, p_mode: String = "classic", options: Dictionary = {}) -> void:
	seed_value = p_seed
	mode = p_mode
	level_id = int(options.get("level_id", 0))
	moves_limit = int(options.get("moves_limit", 0))
	goal = options.get("goal", {})
	goal_progress = 0
	crystals = 0
	cells_cleared = 0
	rescue_used = 0
	rescue_limit = int(options.get("rescue_limit", Config.as_int("gameplay/continue_limit", 1)))
	score = 0
	lines_total = 0
	blocks_total = 0
	sets_used = 0
	moves_used = 0
	elapsed = 0.0
	record_beaten = false
	_moved_once = false
	board = BoardModel.new(Config.as_int("board/rows", 8), Config.as_int("board/cols", 8))
	combo = ComboManager.new(Config.as_int("combo/max_idle_plays", 2))
	generator = PieceGenerator.new(seed_value, PieceCatalog.all())
	generator.configure(
		Config.as_float("generator/recovery_weight", 0.30),
		Config.as_float("generator/neutral_weight", 0.45),
		Config.as_float("generator/challenge_weight", 0.25),
		Config.as_float("generator/repeat_penalty", 0.55),
		Config.as_int("generator/max_attempts", 80),
		Config.as_bool("generator/guarantee_solvable", true))
	best = Save.get_best(mode, level_id)
	pieces.clear()
	sets_used = 0
	_refill()
	state = State.PLAYING
	set_process(true)
	board_changed.emit()
	score_changed.emit(score, 0)
	combo_changed.emit(0, 0)
	pieces_changed.emit()
	_save()
	_moved_once = false


var _moved_once: bool = false


func is_playing() -> bool:
	return state == State.PLAYING


func is_over() -> bool:
	return state == State.GAMEOVER


func difficulty() -> float:
	var progress := clampf(float(sets_used) / 40.0, 0.0, 1.0)
	var occupancy := board.occupancy()
	return clampf(progress * 0.7 + occupancy * 0.5, 0.0, 1.0)


func remaining_indices() -> Array[int]:
	var out: Array[int] = []
	for i in pieces.size():
		if not bool(pieces[i].get("used", false)):
			out.append(i)
	return out


func remaining_count() -> int:
	return remaining_indices().size()


func try_place(index: int, origin: Vector2i) -> Dictionary:
	if state != State.PLAYING:
		return {"ok": false, "reason": "not_playing"}
	if index < 0 or index >= pieces.size():
		return {"ok": false, "reason": "bad_index"}
	var piece: Dictionary = pieces[index]
	if bool(piece.get("used", false)):
		return {"ok": false, "reason": "used"}
	var shape: Array = piece["cells"]
	if not board.can_place(shape, origin):
		return {"ok": false, "reason": "invalid"}
	var color := int(piece.get("color", 0))
	var placed := board.place(shape, origin, color)
	piece["used"] = true
	moves_used += 1
	blocks_total += placed.size()
	var before_clear: Array[Dictionary] = []
	var pending := board.full_lines()
	for r in (pending["rows"] as Array):
		for c in board.cols:
			var i := int(r) * board.cols + c
			if board.cells[i] != 0:
				before_clear.append({"index": i, "color": board.cells[i] - 1})
	for c in (pending["cols"] as Array):
		for r in board.rows:
			var i := r * board.cols + int(c)
			if board.cells[i] != 0:
				before_clear.append({"index": i, "color": board.cells[i] - 1})
	var cleared := board.clear_lines()
	var lines := int(cleared["lines"])
	var combo_count := combo.register(lines)
	_max_combo = maxi(_max_combo, combo_count)
	var filled_now := board.count_filled()
	var perfect := lines > 0 and filled_now == 0
	var specials_collected: Array = cleared["specials"]
	if not specials_collected.is_empty():
		crystals += specials_collected.size()
	cells_cleared += int((cleared["cells"] as Array).size())
	if lines > 0:
		lines_total += lines
	var gained := ScoreManager.move_score(placed.size(), lines, combo_count, perfect, sets_used)
	score += gained
	var new_record := false
	if score > best and not record_beaten and best > 0:
		record_beaten = true
		new_record = true
	var result := {
		"ok": true,
		"cells": placed.size(),
		"indices": placed,
		"lines": lines,
		"rows": cleared["rows"],
		"cols": cleared["cols"],
		"combo": combo_count,
		"gained": gained,
		"perfect": perfect,
		"crystals": specials_collected.size(),
		"new_record": new_record,
		"game_over": false,
		"goal_progress": 0
	}
	board_changed.emit()
	score_changed.emit(score, gained)
	combo_changed.emit(combo.count, combo.idle_plays)
	if lines > 0:
		line_cleared.emit(_to_packed(cleared["rows"]), _to_packed(cleared["cols"]), combo_count, gained, before_clear)
	if perfect:
		_perfect_clears += 1
		perfect_clear_event.emit(gained, sets_used)
	if new_record:
		record_event.emit(score)
	if _all_used():
		_refill()
		pieces_changed.emit()
	moved = true
	_moved_once = true
	result["goal_progress"] = _update_goal()
	if moves_limit > 0 and moves_used >= moves_limit and not goal_reached():
		result["moves_exhausted"] = true
	_check_game_over(result)
	move_resolved.emit(result)
	_save()
	return result


func _update_goal() -> int:
	if goal.is_empty():
		return 0
	var kind := str(goal.get("type", "score"))
	match kind:
		"score":
			goal_progress = score
		"lines":
			goal_progress = lines_total
		"cells":
			goal_progress = cells_cleared
		"crystals":
			goal_progress = crystals
		_:
			goal_progress = 0
	return goal_progress


func goal_reached() -> bool:
	if goal.is_empty():
		return false
	return goal_progress >= int(goal.get("target", 0))


func _all_used() -> bool:
	for piece in pieces:
		if not bool(piece.get("used", false)):
			return false
	return true


func _refill() -> void:
	sets_used += 1
	pieces = generator.generate_set(board.to_mask(), difficulty())
	board_changed.emit()


func _check_game_over(result: Dictionary) -> void:
	var mask := board.to_mask()
	var any := false
	for piece in pieces:
		if bool(piece.get("used", false)):
			continue
		if BoardSolver.can_place_any(mask, piece["cells"]):
			any = true
			break
	var out_of_moves := moves_limit > 0 and moves_used >= moves_limit and not goal_reached()
	if not any or out_of_moves:
		state = State.GAMEOVER
		set_process(false)
		result["game_over"] = true
		var summary := game_summary()
		summary["game_over"] = true
		game_over_event.emit(summary)
		Save.finish_game(summary)


func game_summary() -> Dictionary:
	return {
		"score": score,
		"best": maxi(best, score),
		"lines": lines_total,
		"max_combo": _max_combo,
		"perfect_clears": _perfect_clears,
		"blocks": blocks_total,
		"moves": moves_used,
		"sets": sets_used,
		"mode": mode,
		"level_id": level_id,
		"notes": cost_of_run(),
		"crystals": crystals,
		"cells_cleared": cells_cleared,
		"goal_progress": goal_progress,
		"goal_reached": goal_reached(),
		"seed": seed_value
	}


func cost_of_run() -> int:
	return sets_used


func seed_crystals(count: int) -> void:
	if count <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 5501
	var placed := 0
	var attempts := 0
	while placed < count and attempts < 300:
		attempts += 1
		var x := rng.randi_range(0, board.cols - 1)
		var y := rng.randi_range(0, board.rows - 1)
		if board.is_occupied(x, y) or board.has_special(x, y):
			continue
		board.add_special(x, y, "crystal")
		placed += 1
	board_changed.emit()
	_save()


func rescue_available() -> bool:
	return rescue_used < rescue_limit and Config.as_bool("gameplay/continue_enabled", true)


func rescue() -> bool:
	if not rescue_available():
		return false
	rescue_used += 1
	generator.seed_with(seed_value + sets_used * 7919 + 104729)
	pieces = generator.generate_set(board.to_mask(), difficulty())
	state = State.PLAYING
	set_process(true)
	pieces_changed.emit()
	board_changed.emit()
	_save()
	return true


func end_session() -> void:
	if state == State.PLAYING:
		state = State.GAMEOVER
		set_process(false)
		Save.finish_game(game_summary())


func to_dict() -> Dictionary:
	var stored: Array = []
	for piece in pieces:
		stored.append(_serialize_piece(piece))
	return {
		"version": 2,
		"board": board.to_dict(),
		"pieces": stored,
		"generator": generator.to_dict(),
		"combo": combo.to_dict(),
		"score": score,
		"best": best,
		"lines": lines_total,
		"blocks": blocks_total,
		"sets": sets_used,
		"moves": moves_used,
		"seed": seed_value,
		"mode": mode,
		"level_id": level_id,
		"moves_limit": moves_limit,
		"goal": goal,
		"goal_progress": goal_progress,
		"crystals": crystals,
		"cells_cleared": cells_cleared,
		"rescue_used": rescue_used,
		"rescue_limit": rescue_limit,
		"elapsed": elapsed,
		"record_beaten": record_beaten,
		"max_combo": _max_combo,
		"perfect_clears": _perfect_clears,
		"moved": _moved_once
	}


func from_dict(data: Dictionary) -> void:
	board = BoardModel.from_dict(data.get("board", {}))
	generator = PieceGenerator.new(int(data.get("seed", 0)), PieceCatalog.all())
	generator.from_dict(data.get("generator", {}))
	combo = ComboManager.new(Config.as_int("combo/max_idle_plays", 2))
	combo.from_dict(data.get("combo", {}))
	pieces.clear()
	for entry in data.get("pieces", []):
		pieces.append(_deserialize_piece(entry))
	score = int(data.get("score", 0))
	best = int(data.get("best", 0))
	lines_total = int(data.get("lines", 0))
	blocks_total = int(data.get("blocks", 0))
	sets_used = int(data.get("sets", 1))
	moves_used = int(data.get("moves", 0))
	seed_value = int(data.get("seed", 0))
	mode = str(data.get("mode", "classic"))
	level_id = int(data.get("level_id", 0))
	moves_limit = int(data.get("moves_limit", 0))
	goal = data.get("goal", {})
	goal_progress = int(data.get("goal_progress", 0))
	crystals = int(data.get("crystals", 0))
	cells_cleared = int(data.get("cells_cleared", 0))
	rescue_used = int(data.get("rescue_used", 0))
	rescue_limit = int(data.get("rescue_limit", 1))
	elapsed = float(data.get("elapsed", 0.0))
	record_beaten = bool(data.get("record_beaten", false))
	_max_combo = int(data.get("max_combo", 0))
	_perfect_clears = int(data.get("perfect_clears", 0))
	_moved_once = bool(data.get("moved", false))
	state = State.PLAYING
	set_process(true)


func has_saved_game() -> bool:
	return not Save.get_active_game().is_empty()


func restore() -> bool:
	var data := Save.get_active_game()
	if data.is_empty():
		return false
	from_dict(data)
	board_changed.emit()
	score_changed.emit(score, 0)
	combo_changed.emit(combo.count, combo.idle_plays)
	pieces_changed.emit()
	return true


func _save() -> void:
	Save.set_active_game(to_dict())
	Save.save_game()


func _serialize_piece(piece: Dictionary) -> Dictionary:
	var cells: Array = []
	for cell in piece.get("cells", []):
		cells.append([cell.x, cell.y])
	return {
		"id": piece.get("id", ""),
		"color": int(piece.get("color", 0)),
		"used": bool(piece.get("used", false)),
		"w": int(piece.get("w", 1)),
		"h": int(piece.get("h", 1)),
		"count": int(piece.get("count", 0)),
		"category": piece.get("category", "neutral"),
		"cells": cells
	}


func _deserialize_piece(data: Dictionary) -> Dictionary:
	var cells: Array[Vector2i] = []
	for cell in data.get("cells", []):
		if cell is Array and (cell as Array).size() >= 2:
			cells.append(Vector2i(int(cell[0]), int(cell[1])))
	return {
		"id": data.get("id", ""),
		"color": int(data.get("color", 0)),
		"used": bool(data.get("used", false)),
		"w": int(data.get("w", 1)),
		"h": int(data.get("h", 1)),
		"count": int(data.get("count", cells.size())),
		"category": data.get("category", "neutral"),
		"cells": cells
	}


func _to_packed(values: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for value in values:
		out.append(int(value))
	return out
