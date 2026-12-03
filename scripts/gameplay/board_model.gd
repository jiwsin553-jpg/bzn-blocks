class_name BoardModel
extends RefCounted
## Pure board math. No nodes, no rendering, no signals.
## cells[i] == 0 means empty, otherwise it stores (color_index + 1).

const EMPTY := 0

var rows: int = 8
var cols: int = 8
var cells: PackedInt32Array
var specials: Dictionary = {}


func _init(p_rows: int = 8, p_cols: int = 8) -> void:
	rows = p_rows
	cols = p_cols
	cells = PackedInt32Array()
	cells.resize(rows * cols)
	cells.fill(EMPTY)


func index(x: int, y: int) -> int:
	return y * cols + x


func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < cols and y < rows


func is_occupied(x: int, y: int) -> bool:
	return in_bounds(x, y) and cells[index(x, y)] != EMPTY


func get_color(x: int, y: int) -> int:
	if not in_bounds(x, y):
		return -1
	return cells[index(x, y)] - 1


func can_place(shape: Array, origin: Vector2i) -> bool:
	for offset in shape:
		var cell: Vector2i = offset
		var x := origin.x + cell.x
		var y := origin.y + cell.y
		if not in_bounds(x, y):
			return false
		if cells[index(x, y)] != EMPTY:
			return false
	return true


func place(shape: Array, origin: Vector2i, color_index: int) -> Array[int]:
	var placed: Array[int] = []
	for offset in shape:
		var cell: Vector2i = offset
		var x := origin.x + cell.x
		var y := origin.y + cell.y
		var i := index(x, y)
		cells[i] = color_index + 1
		placed.append(i)
	return placed


func remove(shape: Array, origin: Vector2i) -> void:
	for offset in shape:
		var cell: Vector2i = offset
		var x := origin.x + cell.x
		var y := origin.y + cell.y
		if in_bounds(x, y):
			var i := index(x, y)
			cells[i] = EMPTY
			specials.erase(i)


func add_special(x: int, y: int, kind: String) -> void:
	if in_bounds(x, y):
		specials[index(x, y)] = kind


func has_special(x: int, y: int) -> bool:
	return specials.has(index(x, y))


func full_lines() -> Dictionary:
	var full_rows: Array[int] = []
	var full_cols: Array[int] = []
	for r in rows:
		var complete := true
		for c in cols:
			if cells[r * cols + c] == EMPTY:
				complete = false
				break
		if complete:
			full_rows.append(r)
	#A column is a line too.
	for c in cols:
		var complete := true
		for r in rows:
			if cells[r * cols + c] == EMPTY:
				complete = false
				break
		if complete:
			full_cols.append(c)
	return {"rows": full_rows, "cols": full_cols}


func clear_lines() -> Dictionary:
	var found := full_lines()
	var full_rows: Array[int] = found["rows"]
	var full_cols: Array[int] = found["cols"]
	var cleared: Array[int] = []
	var collected: Array[String] = []
	for r in full_rows:
		for c in cols:
			var i := r * cols + c
			if cells[i] != EMPTY:
				cleared.append(i)
				cells[i] = EMPTY
			if specials.has(i):
				collected.append(str(specials[i]))
				specials.erase(i)
	for c in full_cols:
		for r in rows:
			var i := r * cols + c
			if cells[i] != EMPTY:
				cleared.append(i)
				cells[i] = EMPTY
			if specials.has(i):
				collected.append(str(specials[i]))
				specials.erase(i)
	cleared.sort()
	var unique: Array[int] = []
	for i in cleared:
		if unique.is_empty() or unique[unique.size() - 1] != i:
			unique.append(i)
	return {
		"rows": full_rows,
		"cols": full_cols,
		"lines": full_rows.size() + full_cols.size(),
		"cells": unique,
		"specials": collected
	}


func count_filled() -> int:
	var total := 0
	for value in cells:
		if value != EMPTY:
			total += 1
	return total


func count_empty() -> int:
	return rows * cols - count_filled()


func is_empty() -> bool:
	for value in cells:
		if value != EMPTY:
			return false
	return true


func occupancy() -> float:
	return float(count_filled()) / float(rows * cols)


func to_mask() -> int:
	var mask := 0
	for i in cells.size():
		if cells[i] != EMPTY:
			mask |= 1 << i
	return mask


func from_mask(mask: int) -> void:
	for i in cells.size():
		cells[i] = 1 if (mask & (1 << i)) != 0 else EMPTY


func clear_all() -> void:
	cells.fill(EMPTY)
	specials.clear()


func clone() -> BoardModel:
	var copy := BoardModel.new(rows, cols)
	copy.cells = cells.duplicate()
	copy.specials = specials.duplicate()
	return copy


func to_dict() -> Dictionary:
	return {
		"rows": rows,
		"cols": cols,
		"cells": Array(cells),
		"specials": specials.duplicate()
	}


static func from_dict(data: Dictionary) -> BoardModel:
	var board := BoardModel.new(int(data.get("rows", 8)), int(data.get("cols", 8)))
	var stored: Array = data.get("cells", [])
	for i in mini(stored.size(), board.cells.size()):
		board.cells[i] = int(stored[i])
	var sp: Dictionary = data.get("specials", {})
	for key in sp.keys():
		board.specials[int(key)] = str(sp[key])
	return board
