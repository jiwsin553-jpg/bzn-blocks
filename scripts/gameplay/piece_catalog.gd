class_name PieceCatalog
extends RefCounted
## Data driven piece catalog. Shapes are authored as text grids in
## res://data/pieces/pieces.json; every orientation is a first class
## entry with its own id. New pieces require no code changes.

const CATALOG_PATH := "res://data/pieces/pieces.json"

static var _pieces: Array[Dictionary] = []
static var _by_id: Dictionary = {}


static func all() -> Array[Dictionary]:
	if _pieces.is_empty():
		load_catalog()
	return _pieces


static func get_piece(id: String) -> Dictionary:
	all()
	return _by_id.get(id, {})


static func reload() -> void:
	_pieces.clear()
	_by_id.clear()
	load_catalog()


static func load_catalog(path: String = CATALOG_PATH) -> void:
	_pieces.clear()
	_by_id.clear()
	var source: Array = []
	var file := FileAccess.open(path, FileAccess.READ)
	if file != null:
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		file.close()
		if parsed is Dictionary and parsed.has("pieces"):
			source = parsed["pieces"]
	if source.is_empty():
		source = _builtin()
	for entry in source:
		if not (entry is Dictionary):
			continue
		var def := _parse(entry)
		if def.is_empty():
			continue
		_pieces.append(def)
		_by_id[def["id"]] = def


static func _parse(entry: Dictionary) -> Dictionary:
	var grid: Array = entry.get("rows", [])
	if grid.is_empty():
		return {}
	var cells: Array[Vector2i] = []
	var width := 0
	for y in grid.size():
		var line: String = str(grid[y])
		width = maxi(width, line.length())
		for x in line.length():
			if line[x] == "X":
				cells.append(Vector2i(x, y))
	if cells.is_empty():
		return {}
	return {
		"id": str(entry.get("id", "piece")),
		"rows": grid,
		"cells": cells,
		"w": width,
		"h": grid.size(),
		"count": cells.size(),
		"category": str(entry.get("category", "neutral")),
		"weight": float(entry.get("weight", 1.0))
	}


static func _builtin() -> Array:
	return [
		{"id": "1x1", "rows": ["X"], "category": "recovery", "weight": 5.0},
		{"id": "h2", "rows": ["XX"], "category": "recovery", "weight": 5.0},
		{"id": "v2", "rows": ["X", "X"], "category": "recovery", "weight": 5.0},
		{"id": "h3", "rows": ["XXX"], "category": "neutral", "weight": 4.0},
		{"id": "v3", "rows": ["X", "X", "X"], "category": "neutral", "weight": 4.0},
		{"id": "sq2", "rows": ["XX", "XX"], "category": "neutral", "weight": 4.0},
		{"id": "h4", "rows": ["XXXX"], "category": "challenge", "weight": 2.0},
		{"id": "v4", "rows": ["X", "X", "X", "X"], "category": "challenge", "weight": 2.0},
		{"id": "sq3", "rows": ["XXX", "XXX", "XXX"], "category": "challenge", "weight": 1.0}
	]


static func categories() -> Array[String]:
	return ["recovery", "neutral", "challenge"]
