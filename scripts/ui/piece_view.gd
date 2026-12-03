class_name PieceView
extends Control
## A single draggable piece silhouette. The same class is used for the
## tray, the drag ghost and the invalid-drop return animation.

var cells: Array[Vector2i] = []
var color_index: int = 0
var footprint: Vector2i = Vector2i(1, 1)
var cell: float = 24.0
var alpha: float = 1.0
var ghost: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func setup(piece: Dictionary) -> void:
	var source: Array = piece.get("cells", [])
	cells.clear()
	for c in source:
		if c is Vector2i:
			cells.append(c)
		elif c is Array and (c as Array).size() >= 2:
			cells.append(Vector2i(int(c[0]), int(c[1])))
	color_index = int(piece.get("color", 0))
	footprint = Vector2i(int(piece.get("w", 1)), int(piece.get("h", 1)))
	if footprint.x <= 0 or footprint.y <= 0:
		footprint = Vector2i(1, 1)
		for c in cells:
			footprint.x = maxi(footprint.x, c.x + 1)
			footprint.y = maxi(footprint.y, c.y + 1)
	queue_redraw()


func fit(available: Vector2) -> void:
	if cells.is_empty():
		return
	var w := float(maxi(footprint.x, 1))
	var h := float(maxi(footprint.y, 1))
	cell = floorf(minf(available.x / (w + 0.4), available.y / (h + 0.4)))
	queue_redraw()


func piece_size() -> Vector2:
	return Vector2(float(footprint.x) * cell, float(footprint.y) * cell)


func set_color_index(value: int) -> void:
	color_index = value
	queue_redraw()


func _draw() -> void:
	if cells.is_empty():
		return
	var tex := BlockAtlas.block_texture()
	var total := piece_size()
	var origin := (size - total) * 0.5
	var gap := maxf(1.0, cell * 0.06)
	for c in cells:
		var pos := origin + Vector2(float(c.x) * cell, float(c.y) * cell)
		var rect := Rect2(pos + Vector2(gap, gap) * 0.5, Vector2(cell - gap, cell - gap))
		if ghost:
			draw_texture_rect_region(tex, rect, BlockAtlas.region(color_index),
				Color(1, 1, 1, alpha))
		else:
			draw_texture_rect_region(tex, rect, BlockAtlas.region(color_index), Color(1, 1, 1, alpha))
