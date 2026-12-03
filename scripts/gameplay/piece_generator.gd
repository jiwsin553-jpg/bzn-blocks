class_name PieceGenerator
extends RefCounted
## Procedural, board aware piece generation.
##
## It scores the current board, biases the three categories, penalises
## recently seen shapes and finally verifies with BoardSolver that at
## least one order exists that can place the whole tray. A set is never
## delivered as an instant loss.

var rng := RandomNumberGenerator.new()
var catalog: Array[Dictionary] = []
var recent: Dictionary = {}
var seed_value: int = 0
var repeat_penalty: float = 0.55
var recovery_weight: float = 0.30
var neutral_weight: float = 0.45
var challenge_weight: float = 0.25
var max_attempts: int = 80
var guarantee_solvable: bool = true


func _init(p_seed: int = 0, pieces: Array = []) -> void:
	seed_value = p_seed
	rng.seed = p_seed
	catalog.clear()
	for entry in (pieces if not pieces.is_empty() else PieceCatalog.all()):
		catalog.append(entry)
	if catalog.is_empty():
		catalog = PieceCatalog.all()


func configure(p_recovery: float, p_neutral: float, p_challenge: float,
		p_repeat: float, p_attempts: int, p_guarantee: bool) -> void:
	recovery_weight = p_recovery
	neutral_weight = p_neutral
	challenge_weight = p_challenge
	repeat_penalty = p_repeat
	max_attempts = maxi(4, p_attempts)
	guarantee_solvable = p_guarantee


func seed_with(value: int) -> void:
	seed_value = value
	rng.seed = value


func analyze(mask: int) -> Dictionary:
	var filled := 0
	var isolated := 0
	for i in 64:
		if (mask & (1 << i)) != 0:
			filled += 1
	var empty: Array[int] = []
	for i in 64:
		if (mask & (1 << i)) == 0:
			empty.append(i)
	for i in empty:
		var x := i % 8
		var y := i / 8
		var neighbours := 0
		if x > 0 and (mask & (1 << (y * 8 + x - 1))) == 0:
			neighbours += 1
		if x < 7 and (mask & (1 << (y * 8 + x + 1))) == 0:
			neighbours += 1
		if y > 0 and (mask & (1 << ((y - 1) * 8 + x))) == 0:
			neighbours += 1
		if y < 7 and (mask & (1 << ((y + 1) * 8 + x))) == 0:
			neighbours += 1
		if neighbours == 0:
			isolated += 1
	var open_2x2 := 0
	var open_3x3 := 0
	for r in 7:
		for c in 7:
			var ok := true
			for dy in 2:
				for dx in 2:
					if (mask & (1 << ((r + dy) * 8 + c + dx))) != 0:
						ok = false
			if ok:
				open_2x2 += 1
	for r in 6:
		for c in 6:
			var ok := true
			for dy in 3:
				for dx in 3:
					if (mask & (1 << ((r + dy) * 8 + c + dx))) != 0:
						ok = false
			if ok:
				open_3x3 += 1
	var near_lines := 0
	for r in 8:
		var missing := 0
		for c in 8:
			if (mask & (1 << (r * 8 + c))) == 0:
				missing += 1
		if missing == 1:
			near_lines += 1
	for c in 8:
		var missing := 0
		for r in 8:
			if (mask & (1 << (r * 8 + c))) == 0:
				missing += 1
		if missing == 1:
			near_lines += 1
	return {
		"filled": filled,
		"empty": 64 - filled,
		"occupancy": float(filled) / 64.0,
		"isolated": isolated,
		"open_2x2": open_2x2,
		"open_3x3": open_3x3,
		"near_lines": near_lines
	}


func generate_set(mask: int, difficulty: float = 0.5) -> Array[Dictionary]:
	var analysis := analyze(mask)
	var best_set: Array[Dictionary] = []
	for attempt in max_attempts:
		var picked: Array[Dictionary] = []
		var used_ids: Dictionary = {}
		for slot in 3:
			picked.append(_pick(mask, analysis, difficulty, used_ids))
		if not guarantee_solvable:
			_note_used(picked)
			return picked
		if BoardSolver.has_solution(picked, mask):
			_note_used(picked)
			return picked
		if best_set.is_empty():
			best_set = picked
	# Guaranteed fallback: pieces that physically fit right now.
	var safe := _safe_set(mask)
	_note_used(safe)
	return safe


func _pick(mask: int, analysis: Dictionary, difficulty: float, used_ids: Dictionary) -> Dictionary:
	var weights: Array[float] = []
	var total := 0.0
	for def in catalog:
		var weight := float(def.get("weight", 1.0))
		weight *= _category_multiplier(str(def.get("category", "neutral")), analysis, difficulty)
		if used_ids.has(def["id"]):
			weight *= 0.08
		var repeat := float(recent.get(def["id"], 0))
		weight /= (1.0 + repeat * repeat_penalty)
		if not BoardSolver.can_place_any(mask, def["cells"]):
			weight *= 0.04
		weight = maxf(weight, 0.0001)
		weights.append(weight)
		total += weight
	var roll := rng.randf() * total
	var chosen: Dictionary = catalog[0]
	for i in catalog.size():
		roll -= weights[i]
		if roll <= 0.0:
			chosen = catalog[i]
			break
	used_ids[chosen["id"]] = true
	return _instantiate(chosen)


func _category_multiplier(category: String, analysis: Dictionary, difficulty: float) -> float:
	var occupancy: float = analysis["occupancy"]
	var multiplier := 1.0
	match category:
		"recovery":
			multiplier = 0.55 + occupancy * 1.6 + float(analysis["isolated"]) * 0.06
			multiplier *= lerpf(1.0, 0.85, difficulty)
		"challenge":
			multiplier = 0.55 + (1.0 - occupancy) * 1.5
			multiplier *= lerpf(0.85, 1.25, difficulty)
		_:
			multiplier = 0.90 + float(analysis["near_lines"]) * 0.14 + float(analysis["open_2x2"]) * 0.02
	return clampf(multiplier, 0.04, 4.0)


func _safe_set(mask: int) -> Array[Dictionary]:
	var sized: Array[Dictionary] = catalog.duplicate()
	sized.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["count"]) < int(b["count"]))
	var out: Array[Dictionary] = []
	var working := mask
	for def in sized:
		if out.size() >= 3:
			break
		var options := BoardSolver.placements(working, def["cells"])
		if options.is_empty():
			continue
		var option: Dictionary = options[0]
		working = int(option["mask"])
		out.append(_instantiate(def))
	while out.size() < 3:
		var fallback: Dictionary = PieceCatalog.get_piece("1x1")
		if fallback.is_empty():
			fallback = sized[0]
		out.append(_instantiate(fallback))
	# Verify the safe set too; 1x1 pieces always fit.
	if not BoardSolver.has_solution(out, mask):
		var ones: Array[Dictionary] = []
		var base: Dictionary = PieceCatalog.get_piece("1x1")
		for i in 3:
			ones.append(_instantiate(base))
		return ones
	return out


func _instantiate(def: Dictionary) -> Dictionary:
	var piece := def.duplicate(true)
	piece["color"] = rng.randi_range(0, 7)
	piece["used"] = false
	return piece


func _note_used(pieces: Array) -> void:
	for key in recent.keys():
		recent[key] = float(recent[key]) * 0.82
		if float(recent[key]) < 0.01:
			recent.erase(key)
	for piece in pieces:
		var id := str(piece.get("id", ""))
		recent[id] = float(recent.get(id, 0.0)) + 1.0


func to_dict() -> Dictionary:
	return {
		"seed": seed_value,
		"rng_state": rng.state,
		"recent": recent.duplicate()
	}


func from_dict(data: Dictionary) -> void:
	seed_value = int(data.get("seed", 0))
	rng.seed = seed_value
	rng.state = int(data.get("rng_state", 0))
	seed_value = int(data.get("seed", 0))
	recent.clear()
	var stored: Dictionary = data.get("recent", {})
	for key in stored.keys():
		recent[str(key)] = float(stored[key])
