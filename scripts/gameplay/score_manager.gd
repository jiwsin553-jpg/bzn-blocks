class_name ScoreManager
extends RefCounted
## Scoring is fully centralized here and configured from
## data/balancing/game_config.json.

static var per_cell: int = 1
static var line_points: Dictionary = {1: 10, 2: 20, 3: 60, 4: 120, 5: 200, 6: 300}
static var multi_line_formula: bool = true
static var multi_line_multiplier: int = 10
static var perfect_bonus: int = 300
static var perfect_bonus_after_sets: int = 0


static func configure(p_per_cell: int, p_line_points: Variant, p_perfect_bonus: int,
		p_perfect_after: int = 0) -> void:
	per_cell = maxi(1, p_per_cell)
	perfect_bonus = p_perfect_bonus
	perfect_bonus_after_sets = p_perfect_after
	if p_line_points is Dictionary and not (p_line_points as Dictionary).is_empty():
		var converted: Dictionary = {}
		for key in (p_line_points as Dictionary).keys():
			converted[int(key)] = int((p_line_points as Dictionary)[key])
		line_points = converted


static func placement_points(cells_placed: int) -> int:
	return cells_placed * per_cell


static func line_base(lines: int) -> int:
	if lines <= 0:
		return 0
	if lines == 1:
		return int(line_points.get(1, 10))
	if multi_line_formula:
		return multi_line_multiplier * lines * (lines - 1)
	return int(line_points.get(lines, 0))


static func move_score(cells_placed: int, lines: int, combo_multiplier: int,
		perfect: bool, sets_used: int = 0) -> int:
	var multiplier := maxi(1, combo_multiplier)
	var total := placement_points(cells_placed)
	total += line_base(lines) * multiplier
	if perfect and sets_used >= perfect_bonus_after_sets:
		total += perfect_bonus
	return total


static func combo_label_key(combo: int) -> String:
	if combo >= 9:
		return "perfect"
	if combo >= 7:
		return "unbelievable"
	if combo >= 5:
		return "incredible"
	if combo >= 4:
		return "amazing"
	if combo >= 3:
		return "great"
	if combo >= 2:
		return "nice"
	return ""
