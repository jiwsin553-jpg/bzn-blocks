class_name BoardSolver
extends RefCounted
## Bitmask simulator. The whole 8x8 board fits in a single 64 bit int,
## which makes "can these three pieces be placed in some order" cheap
## enough to run before every refill.

const ROWS := 8
const COLS := 8
const NODE_BUDGET := 40000

static var _row_masks: Array[int] = []
static var _col_masks: Array[int] = []
static var _prepared := false


static func _ensure() -> void:
	if _prepared:
		return
	_row_masks.clear()
	_col_masks.clear()
	for r in ROWS:
		var row := 0
		for c in COLS:
			row |= 1 << (r * COLS + c)
		_row_masks.append(row)
	for c in COLS:
		var col := 0
		for r in ROWS:
			col |= 1 << (r * COLS + c)
		_col_masks.append(col)
	_prepared = true


static func row_mask(r: int) -> int:
	_ensure()
	return _row_masks[r]


static func col_mask(c: int) -> int:
	_ensure()
	return _col_masks[c]


static func full_board_mask() -> int:
	return -1


static func piece_bits(cells: Array, origin: Vector2i) -> int:
	var bits := 0
	for offset in cells:
		var cell: Vector2i = offset
		bits |= 1 << ((origin.y + cell.y) * COLS + (origin.x + cell.x))
	return bits


static func bounds_of(cells: Array) -> Vector2i:
	var w := 0
	var h := 0
	for offset in cells:
		var cell: Vector2i = offset
		w = maxi(w, cell.x + 1)
		h = maxi(h, cell.y + 1)
	return Vector2i(w, h)


static func clear_full_lines(mask: int) -> Dictionary:
	_ensure()
	var full_rows: Array[int] = []
	var full_cols: Array[int] = []
	var clear_bits := 0
	for r in ROWS:
		if (mask & _row_masks[r]) == _row_masks[r]:
			full_rows.append(r)
			clear_bits |= _row_masks[r]
	for c in COLS:
		if (mask & _col_masks[c]) == _col_masks[c]:
			full_cols.append(c)
			clear_bits |= _col_masks[c]
	return {
		"mask": mask & ~clear_bits,
		"rows": full_rows,
		"cols": full_cols,
		"lines": full_rows.size() + full_cols.size()
	}


static func placements(mask: int, cells: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var size := bounds_of(cells)
	for oy in range(0, ROWS - size.y + 1):
		for ox in range(0, COLS - size.x + 1):
			var bits := piece_bits(cells, Vector2i(ox, oy))
			if (mask & bits) != 0:
				continue
			var resolved := clear_full_lines(mask | bits)
			out.append({
				"origin": Vector2i(ox, oy),
				"bits": bits,
				"mask": int(resolved["mask"]),
				"lines": int(resolved["lines"])
			})
	return out


static func can_place_any(mask: int, cells: Array) -> bool:
	var size := bounds_of(cells)
	for oy in range(0, ROWS - size.y + 1):
		for ox in range(0, COLS - size.x + 1):
			if (mask & piece_bits(cells, Vector2i(ox, oy))) == 0:
				return true
	return false


static func has_any_move(mask: int, pieces: Array) -> bool:
	for piece in pieces:
		var cells := _cells_of(piece)
		if cells.is_empty():
			continue
		if can_place_any(mask, cells):
			return true
	return false


static func has_solution(pieces: Array, mask: int) -> bool:
	if pieces.is_empty():
		return true
	var memo: Dictionary = {}
	var budget: Array[int] = [NODE_BUDGET]
	return _search(pieces, mask, 0, memo, budget)


static func _search(pieces: Array, mask: int, used: int, memo: Dictionary, budget: Array) -> bool:
	var total := (1 << pieces.size()) - 1
	if used == total:
		return true
	if budget[0] <= 0:
		return true
	var key := "%d:%d" % [mask, used]
	if memo.has(key):
		return memo[key]
	budget[0] -= 1
	for i in pieces.size():
		if (used & (1 << i)) != 0:
			continue
		var cells := _cells_of(pieces[i])
		if cells.is_empty():
			continue
		for option in placements(mask, cells):
			if _search(pieces, int(option["mask"]), used | (1 << i), memo, budget):
				memo[key] = true
				return true
	memo[key] = false
	return false


static func best_move(mask: int, pieces: Array) -> Dictionary:
	## Returns the first legal move for the first placeable piece.
	for i in pieces.size():
		var cells := _cells_of(pieces[i])
		if cells.is_empty():
			continue
		var options := placements(mask, cells)
		if not options.is_empty():
			var best: Dictionary = options[0]
			for option in options:
				if int(option["lines"]) > int(best["lines"]):
					best = option
			return {"index": i, "origin": best["origin"], "lines": best["lines"]}
	return {}


static func _cells_of(piece: Variant) -> Array:
	if piece is Dictionary:
		return (piece as Dictionary).get("cells", [])
	if piece is Array:
		return piece
	return []
