class_name BoardView
extends Control
## Draws the grid, the pieces, previews and all board-level VFX.
## Pure presentation: it reads a BoardModel and never mutates game state.

const GAP_RATIO := 0.055
const CLEAR_TIME := 0.30
const PARTICLE_POOL := 160

var board: BoardModel
var reduced_motion: bool = false
var colorblind_symbols: bool = false
var high_contrast: bool = false

var preview_cells: Array[Vector2i] = []
var preview_color: int = 0
var preview_valid: bool = false
var highlight_rows: Array[int] = []
var highlight_cols: Array[int] = []

var _cell: float = 40.0
var _origin: Vector2 = Vector2.ZERO
var _clear_anims: Array[Dictionary] = []
var _spawn: Dictionary = {}
var _particles: Array[Dictionary] = []
var _waves: Array[Dictionary] = []
var _flash: float = 0.0
var _time: float = 0.0
var _panel: StyleBoxFlat


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_particles()
	refresh_theme()
	set_process(true)


func _build_particles() -> void:
	_particles.clear()
	for i in PARTICLE_POOL:
		_particles.append({"alive": false, "pos": Vector2.ZERO, "vel": Vector2.ZERO,
			"life": 0.0, "max": 1.0, "size": 8.0, "color": Color.WHITE})


func refresh_theme() -> void:
	var p := ThemeMgr.palette
	_panel = UIKit.style(p.get("board", Color.BLACK), 26, 2, p.get("board_edge", Color.GRAY))
	_panel.shadow_color = Color(0, 0, 0, 0.35)
	_panel.shadow_size = 14
	_panel.shadow_offset = Vector2(0, 8)
	queue_redraw()


func set_board(p_board: BoardModel) -> void:
	board = p_board
	_clear_anims.clear()
	_spawn.clear()
	queue_redraw()


func layout_now() -> void:
	_layout()


func cell_size() -> float:
	return _cell


func grid_origin() -> Vector2:
	return _origin


func board_rect() -> Rect2:
	if board == null:
		return Rect2()
	return Rect2(_origin, Vector2(_cell * board.cols, _cell * board.rows))


func _layout() -> void:
	if board == null:
		return
	var pad := 10.0
	var available := minf(size.x, size.y) - pad * 2.0
	_cell = floorf(available / float(maxi(board.cols, board.rows)))
	_origin = Vector2(
		(size.x - _cell * board.cols) * 0.5,
		(size.y - _cell * board.rows) * 0.5)


func cell_to_local(x: int, y: int) -> Vector2:
	return _origin + Vector2(float(x) * _cell, float(y) * _cell)


func local_to_cell(point: Vector2) -> Vector2i:
	var rel := (point - _origin) / _cell
	return Vector2i(floori(rel.x), floori(rel.y))


func set_preview(cells: Array[Vector2i], color_index: int, valid: bool,
		rows: Array[int] = [], cols: Array[int] = []) -> void:
	preview_cells = cells
	preview_color = color_index
	preview_valid = valid
	highlight_rows = rows
	highlight_cols = cols
	queue_redraw()


func clear_preview() -> void:
	preview_cells.clear()
	highlight_rows.clear()
	highlight_cols.clear()
	preview_valid = false
	queue_redraw()


func animate_place(indices: Array) -> void:
	for index in indices:
		_spawn[int(index)] = 0.0
	if _spawn.is_empty():
		queue_redraw()


func animate_clear(entries: Array) -> void:
	var cells: Array[Dictionary] = []
	for entry in entries:
		if entry is Dictionary:
			cells.append({"index": int(entry.get("index", 0)), "color": int(entry.get("color", 0))})
	_clear_anims.append({"t": 0.0, "cells": cells})
	_spawn_particles(cells)
	queue_redraw()


func celebrate() -> void:
	_flash = 1.0
	_waves.append({"t": 0.0, "radius": 0.0})
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	var dirty := false
	if not _spawn.is_empty():
		for key in _spawn.keys():
			_spawn[key] = float(_spawn[key]) + delta / 0.14
			if float(_spawn[key]) >= 1.0:
				_spawn.erase(key)
		dirty = true
	if not _clear_anims.is_empty():
		var alive_anims: Array[Dictionary] = []
		for anim in _clear_anims:
			anim["t"] = float(anim["t"]) + delta
			if float(anim["t"]) < CLEAR_TIME:
				alive_anims.append(anim)
		_clear_anims = alive_anims
		dirty = true
	if not _waves.is_empty():
		var alive_waves: Array[Dictionary] = []
		for wave in _waves:
			wave["t"] = float(wave["t"]) + delta
			if float(wave["t"]) < 0.85:
				alive_waves.append(wave)
		_waves = alive_waves
		dirty = true
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 1.8)
		dirty = true
	var any_particle := false
	for particle in _particles:
		if not bool(particle["alive"]):
			continue
		any_particle = true
		particle["life"] = float(particle["life"]) - delta
		if float(particle["life"]) <= 0.0:
			particle["alive"] = false
			continue
		var position: Vector2 = particle["pos"]
		var velocity: Vector2 = particle["vel"]
		position += velocity * delta
		velocity += Vector2(0, 1100) * delta
		particle["pos"] = position
		particle["vel"] = velocity
	if any_particle:
		dirty = true
	if dirty:
		queue_redraw()


func _draw() -> void:
	if board == null:
		return
	_layout()
	var p := ThemeMgr.palette
	var panel_rect := board_rect().grow(10.0)
	draw_style_box(_panel, panel_rect)

	var gap := maxf(1.5, _cell * GAP_RATIO)
	var slot := Rect2(0, 0, _cell - gap, _cell - gap)
	var slot_tex := BlockAtlas.slot_texture()
	for y in board.rows:
		for x in board.cols:
			var pos := _origin + Vector2(float(x) * _cell, float(y) * _cell) + Vector2(gap, gap) * 0.5
			draw_texture_rect(slot_tex, Rect2(pos, slot.size), false)

	_draw_highlights(p)

	var tex := BlockAtlas.block_texture()
	for y in board.rows:
		for x in board.cols:
			var index := y * board.cols + x
			var value := board.cells[index]
			if value == 0:
				continue
			var color_index := value - 1
			var scale := 1.0
			if _spawn.has(index):
				scale = lerpf(0.55, 1.0, ease(clampf(float(_spawn[index]), 0.0, 1.0), 0.35))
			_draw_cell_block(tex, x, y, color_index, scale, Color.WHITE)
			if board.has_special(x, y):
				_draw_crystal(x, y)

	_draw_preview(tex)
	_draw_clear_animations(p)
	_draw_particles()
	_draw_waves(p)

	if _flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, _flash * 0.16))


func _draw_cell_block(tex: Texture2D, x: int, y: int, color_index: int, scale: float,
		modulate: Color) -> void:
	var gap := maxf(1.5, _cell * GAP_RATIO)
	var full := _cell - gap
	var s := full * scale
	var center := _origin + Vector2((float(x) + 0.5) * _cell, (float(y) + 0.5) * _cell)
	var rect := Rect2(center - Vector2(s, s) * 0.5, Vector2(s, s))
	draw_texture_rect_region(tex, rect, BlockAtlas.region(color_index), modulate)
	if high_contrast:
		draw_rect(rect.grow(-1), Color(1, 1, 1, 0.55), false, 1.5)
	if colorblind_symbols:
		_draw_symbol(center, full * 0.42, color_index)


func _draw_symbol(center: Vector2, radius: float, color_index: int) -> void:
	var tint := Color(1, 1, 1, 0.55)
	match color_index % 8:
		0:
			draw_circle(center, radius * 0.42, tint)
		1:
			draw_rect(Rect2(center - Vector2(radius, radius) * 0.34, Vector2(radius, radius) * 0.68), tint)
		2:
			draw_colored_polygon(PackedVector2Array([
				center + Vector2(0, -radius * 0.5),
				center + Vector2(radius * 0.5, radius * 0.4),
				center + Vector2(-radius * 0.5, radius * 0.4)]), tint)
		3:
			draw_line(center - Vector2(radius * 0.45, 0), center + Vector2(radius * 0.45, 0), tint, 3.0)
			draw_line(center - Vector2(0, radius * 0.45), center + Vector2(0, radius * 0.45), tint, 3.0)
		4:
			draw_rect(Rect2(center - Vector2(radius, radius) * 0.45, Vector2(radius, radius) * 0.9), tint, false, 2.0)
		5:
			draw_line(center - Vector2(radius * 0.4, radius * 0.4), center + Vector2(radius * 0.4, radius * 0.4), tint, 3.0)
			draw_line(center + Vector2(-radius * 0.4, radius * 0.4), center + Vector2(radius * 0.4, -radius * 0.4), tint, 3.0)
		6:
			draw_arc(center, radius * 0.45, 0.0, TAU, 20, tint, 3.0, true)
		7:
			draw_rect(Rect2(center - Vector2(radius * 0.45, radius * 0.2), Vector2(radius * 0.9, radius * 0.4)), tint)


func _draw_crystal(x: int, y: int) -> void:
	var center := _origin + Vector2((float(x) + 0.5) * _cell, (float(y) + 0.5) * _cell)
	var r := _cell * 0.22
	var bob := sin(_time * 3.0 + float(x + y)) * _cell * 0.02
	var pts := PackedVector2Array([
		center + Vector2(0, -r + bob), center + Vector2(r * 0.7, 0),
		center + Vector2(0, r + bob), center + Vector2(-r * 0.7, 0)])
	draw_colored_polygon(pts, Color(0.85, 0.97, 1.0, 0.95))
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(0, -r + bob), center + Vector2(r * 0.28, -r * 0.1),
		center + Vector2(0, r * 0.2 + bob)]), Color(1, 1, 1, 0.9))
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Color(0.55, 0.9, 1.0, 0.9), 1.5, true)


func _draw_highlights(p: Dictionary) -> void:
	if highlight_rows.is_empty() and highlight_cols.is_empty():
		return
	var accent: Color = p.get("accent", Color.WHITE)
	var gap := maxf(1.5, _cell * GAP_RATIO)
	for r in highlight_rows:
		var rect := Rect2(_origin + Vector2(gap * 0.5, float(r) * _cell + gap * 0.5),
			Vector2(_cell * board.cols - gap, _cell - gap))
		draw_rect(rect, Color(accent.r, accent.g, accent.b, 0.16))
	for c in highlight_cols:
		var rect := Rect2(_origin + Vector2(float(c) * _cell + gap * 0.5, gap * 0.5),
			Vector2(_cell - gap, _cell * board.rows - gap))
		draw_rect(rect, Color(accent.r, accent.g, accent.b, 0.16))


func _draw_preview(tex: Texture2D) -> void:
	if preview_cells.is_empty():
		return
	var alpha := 0.42 if preview_valid else 0.22
	var tint := Color(1, 1, 1, alpha)
	if not preview_valid:
		tint = Color(1, 0.4, 0.4, 0.25)
	for cell in preview_cells:
		if not board.in_bounds(cell.x, cell.y):
			continue
		var gap := maxf(1.5, _cell * GAP_RATIO)
		var pos := _origin + Vector2(float(cell.x) * _cell, float(cell.y) * _cell) + Vector2(gap, gap) * 0.5
		draw_texture_rect_region(tex, Rect2(pos, Vector2(_cell - gap, _cell - gap)),
			BlockAtlas.region(preview_color), tint)


func _draw_clear_animations(p: Dictionary) -> void:
	var tex := BlockAtlas.block_texture()
	for anim in _clear_anims:
		var progress := clampf(float(anim["t"]) / CLEAR_TIME, 0.0, 1.0)
		var scale := 1.0 + progress * 0.35
		var alpha := 1.0 - progress
		for entry in anim["cells"]:
			var index := int(entry["index"])
			var x := index % board.cols
			var y := index / board.cols
			var color_index := int(entry["color"])
			var center := _origin + Vector2((float(x) + 0.5) * _cell, (float(y) + 0.5) * _cell)
			var s := (_cell - 2.0) * scale
			var rect := Rect2(center - Vector2(s, s) * 0.5, Vector2(s, s))
			draw_texture_rect_region(tex, rect, BlockAtlas.region(color_index),
				Color(1, 1, 1, alpha))
			draw_texture_rect(BlockAtlas.glow_texture(), rect.grow(s * 0.45),
				false, Color(p.get("accent", Color.WHITE), alpha * 0.35))


func _draw_particles() -> void:
	for particle in _particles:
		if not bool(particle["alive"]):
			continue
		var life := float(particle["life"])
		var max_life := maxf(0.001, float(particle["max"]))
		var alpha := clampf(life / max_life, 0.0, 1.0)
		var s := float(particle["size"]) * (0.4 + alpha * 0.6)
		var pos: Vector2 = particle["pos"]
		var color: Color = particle["color"]
		draw_rect(Rect2(pos - Vector2(s, s) * 0.5, Vector2(s, s)), Color(color, alpha))


func _draw_waves(p: Dictionary) -> void:
	for wave in _waves:
		var progress := clampf(float(wave["t"]) / 0.85, 0.0, 1.0)
		var radius := progress * maxf(size.x, size.y) * 0.75
		var alpha := (1.0 - progress) * 0.5
		draw_arc(board_rect().get_center(), radius, 0.0, TAU, 72,
			Color(p.get("accent", Color.WHITE), alpha), 4.0, true)


func _spawn_particles(cells: Array[Dictionary]) -> void:
	if reduced_motion:
		return
	var index := 0
	for entry in cells:
		var color_index := int(entry["color"])
		var color := ThemeMgr.block_color(color_index)
		var cell_index := int(entry["index"])
		var x := cell_index % board.cols
		var y := cell_index / board.cols
		var center := _origin + Vector2((float(x) + 0.5) * _cell, (float(y) + 0.5) * _cell)
		for i in 2:
			var particle := _next_particle()
			if particle.is_empty():
				return
			index += 1
			particle["alive"] = true
			particle["pos"] = center + Vector2(randf_range(-0.3, 0.3), randf_range(-0.3, 0.3)) * _cell
			particle["vel"] = Vector2(randf_range(-320, 320), randf_range(-460, -120))
			particle["life"] = randf_range(0.35, 0.7)
			particle["max"] = float(particle["life"])
			particle["size"] = randf_range(_cell * 0.09, _cell * 0.2)
			particle["color"] = color


func _next_particle() -> Dictionary:
	for particle in _particles:
		if not bool(particle["alive"]):
			return particle
	return {}
