extends SceneTree
## Headless test suite. Run with:
##   godot --headless --path . --script res://tests/test_runner.gd
## Exits non-zero when any assertion fails.

var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	print("== Bzn Blocks test suite ==")
	_test_board_bounds()
	_test_collision()
	_test_catalog()
	_test_horizontal_clear()
	_test_vertical_clear()
	_test_simultaneous_clear()
	_test_cross_clear()
	_test_score()
	_test_combos()
	_test_perfect_clear()
	_test_game_over()
	_test_solver()
	_test_generator()
	_test_seed_reproducibility()
	_test_serialization()
	_test_adventure_data()
	print("== done: %d checks, %d failures ==" % [checks, failures])
	quit(1 if failures > 0 else 0)


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		print("FAIL: ", message)


func expect_eq(actual: Variant, expected: Variant, message: String) -> void:
	checks += 1
	if actual != expected:
		failures += 1
		print("FAIL: %s (expected %s, got %s)" % [message, str(expected), str(actual)])


func _test_board_bounds() -> void:
	var board := BoardModel.new(8, 8)
	check(board.can_place([Vector2i(0, 0), Vector2i(1, 0)], Vector2i(0, 0)), "place at origin")
	check(not board.can_place([Vector2i(0, 0), Vector2i(1, 0)], Vector2i(7, 0)), "reject out of bounds")
	check(not board.can_place([Vector2i(0, 0)], Vector2i(-1, 0)), "reject negative")
	check(not board.can_place([Vector2i(0, 0)], Vector2i(8, 8)), "reject past edge")


func _test_collision() -> void:
	var board := BoardModel.new(8, 8)
	board.place([Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], Vector2i(0, 0), 1)
	check(not board.can_place([Vector2i(0, 0)], Vector2i(1, 0)), "reject overlap")
	check(board.can_place([Vector2i(0, 0)], Vector2i(0, 1)), "accept free cell")
	check(board.count_filled() == 3, "count filled")


func _test_catalog() -> void:
	PieceCatalog.reload()
	var all := PieceCatalog.all()
	check(all.size() >= 40, "catalog is extensive (%d pieces)" % all.size())
	var ids := {}
	for piece in all:
		var id := str(piece["id"])
		check(not ids.has(id), "unique id " + id)
		ids[id] = true
		check(int(piece["count"]) == (piece["cells"] as Array).size(), "cell count matches " + id)
		for cell in piece["cells"]:
			check(cell.x < int(piece["w"]) and cell.y < int(piece["h"]), "cells within footprint " + id)
	check(ids.has("1x1"), "catalog has 1x1")
	check(ids.has("sq3"), "catalog has 3x3")
	check(ids.has("d3a"), "catalog has diagonal")


func _test_horizontal_clear() -> void:
	var board := BoardModel.new(8, 8)
	for x in 7:
		board.cells[board.index(x, 3)] = 1
	board.cells[board.index(7, 3)] = 2
	var result := board.clear_lines()
	expect_eq(int(result["lines"]), 1, "one horizontal line")
	expect_eq(int(result["rows"][0]), 3, "row index")
	expect_eq(board.count_filled(), 0, "board cleared")


func _test_vertical_clear() -> void:
	var board := BoardModel.new(8, 8)
	for y in 8:
		board.cells[board.index(5, y)] = 1
	var result := board.clear_lines()
	expect_eq(int(result["lines"]), 1, "one vertical line")
	expect_eq(int(result["cols"][0]), 5, "column index")


func _test_simultaneous_clear() -> void:
	var board := BoardModel.new(8, 8)
	for x in 8:
		board.cells[board.index(x, 0)] = 1
		board.cells[board.index(x, 1)] = 1
	var result := board.clear_lines()
	expect_eq(int(result["lines"]), 2, "two rows at once")
	expect_eq(board.count_filled(), 0, "both rows removed")


func _test_cross_clear() -> void:
	var board := BoardModel.new(8, 8)
	for x in 8:
		board.cells[board.index(x, 2)] = 1
	for y in 8:
		board.cells[board.index(4, y)] = 1
	var result := board.clear_lines()
	expect_eq(int(result["lines"]), 2, "cross counts two lines")
	expect_eq(board.count_filled(), 0, "cross cleared without leftovers")


func _test_score() -> void:
	ScoreManager.configure(1, {"1": 10, "2": 20, "3": 60, "4": 120, "5": 200, "6": 300}, 300, 0)
	expect_eq(ScoreManager.placement_points(5), 5, "placement points")
	expect_eq(ScoreManager.line_base(1), 10, "one line base")
	expect_eq(ScoreManager.line_base(2), 20, "two line base")
	expect_eq(ScoreManager.line_base(3), 60, "three line base")
	expect_eq(ScoreManager.line_base(4), 120, "four line base")
	expect_eq(ScoreManager.line_base(5), 200, "five line base")
	expect_eq(ScoreManager.line_base(6), 300, "six line base")
	expect_eq(ScoreManager.move_score(4, 0, 1, false), 4, "no clear scores cells")
	expect_eq(ScoreManager.move_score(4, 1, 1, false), 14, "single clear with combo 1")
	expect_eq(ScoreManager.move_score(4, 2, 3, false), 64, "double clear with combo 3")
	expect_eq(ScoreManager.move_score(4, 0, 1, true), 304, "perfect clear bonus")


func _test_combos() -> void:
	var combo := ComboManager.new(2)
	expect_eq(combo.register(1), 1, "combo starts at 1")
	expect_eq(combo.register(2), 2, "second clear increments once")
	expect_eq(combo.register(0), 2, "idle keeps combo")
	expect_eq(combo.register(0), 2, "second idle keeps combo")
	expect_eq(combo.register(0), 0, "third idle resets combo")
	expect_eq(combo.register(1), 1, "restart after reset")
	expect_eq(combo.best, 2, "best combo tracked")


func _test_perfect_clear() -> void:
	var board := BoardModel.new(8, 8)
	for x in 7:
		board.cells[board.index(x, 0)] = 1
	board.cells[board.index(7, 0)] = 2
	board.clear_lines()
	check(board.is_empty(), "perfect clear leaves empty board")


func _test_game_over() -> void:
	var board := BoardModel.new(8, 8)
	for i in 64:
		board.cells[i] = 1
	var mask := board.to_mask()
	check(not BoardSolver.can_place_any(mask, [Vector2i(0, 0)]), "full board blocks 1x1")
	board.cells[63] = 0
	mask = board.to_mask()
	check(BoardSolver.can_place_any(mask, [Vector2i(0, 0)]), "one free cell allows 1x1")


func _test_solver() -> void:
	var pieces := [
		{"cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]},
		{"cells": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)]},
		{"cells": [Vector2i(0, 0)]}
	]
	check(BoardSolver.has_solution(pieces, 0), "empty board solvable")
	var blocked := 0
	for i in 63:
		blocked |= 1 << i
	check(not BoardSolver.has_solution([{"cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)]}], blocked),
		"blocked board rejects an L triomino")
	check(BoardSolver.has_solution([{"cells": [Vector2i(0, 0)]}], blocked),
		"single free cell still accepts a 1x1")
	var placements := BoardSolver.placements(0, [Vector2i(0, 0), Vector2i(1, 0)])
	expect_eq(placements.size(), 56, "horizontal 2 has 56 placements")


func _test_generator() -> void:
	var generator := PieceGenerator.new(12345)
	var rng := RandomNumberGenerator.new()
	rng.seed = 999
	for round in 40:
		var mask := 0
		var fill := rng.randi_range(0, 48)
		for i in fill:
			mask |= 1 << rng.randi_range(0, 63)
		var pieces := generator.generate_set(mask, 0.5)
		check(pieces.size() == 3, "generator returns three pieces")
		for piece in pieces:
			check((piece["cells"] as Array).size() > 0, "generated piece has cells")
		check(BoardSolver.has_solution(pieces, mask), "generated set is solvable (round %d)" % round)


func _test_seed_reproducibility() -> void:
	var a := PieceGenerator.new(777)
	var b := PieceGenerator.new(777)
	var ids_a: Array[String] = []
	var ids_b: Array[String] = []
	for i in 5:
		for piece in a.generate_set(0, 0.5):
			ids_a.append(str(piece["id"]))
		for piece in b.generate_set(0, 0.5):
			ids_b.append(str(piece["id"]))
	expect_eq(ids_a, ids_b, "same seed gives same stream")


func _test_serialization() -> void:
	var board := BoardModel.new(8, 8)
	board.place([Vector2i(0, 0), Vector2i(1, 0)], Vector2i(2, 2), 3)
	board.add_special(2, 2, "crystal")
	var restored := BoardModel.from_dict(board.to_dict())
	expect_eq(restored.count_filled(), 2, "board cells restored")
	expect_eq(restored.get_color(2, 2), 3, "board color restored")
	check(restored.has_special(2, 2), "board special restored")
	var generator := PieceGenerator.new(4242)
	generator.generate_set(0, 0.5)
	var state := generator.to_dict()
	var copy := PieceGenerator.new(0)
	copy.from_dict(state)
	expect_eq(copy.seed_value, 4242, "generator seed restored")
	expect_eq(copy.rng.state, generator.rng.state, "generator rng state restored")


func _test_adventure_data() -> void:
	var file := FileAccess.open("res://data/levels/adventure_levels.json", FileAccess.READ)
	check(file != null, "levels file exists")
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	check(parsed is Dictionary, "levels json parses")
	if not (parsed is Dictionary):
		return
	var levels: Array = parsed.get("levels", [])
	check(levels.size() >= 100, "at least 100 levels (%d)" % levels.size())
	var expected_id := 1
	for level in levels:
		expect_eq(int(level.get("id", -1)), expected_id, "level ids sequential")
		check(int(level.get("target", 0)) > 0, "level target positive")
		expected_id += 1
