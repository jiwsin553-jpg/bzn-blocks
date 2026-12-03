extends ScreenBase
## Gameplay screen: board, tray, drag and drop, VFX hooks, overlays.

var mode: String = "classic"
var context: Dictionary = {}

var board_view: BoardView
var board_holder: Control
var tray_row: HBoxContainer
var slots: Array[PanelContainer] = []
var piece_views: Array[PieceView] = []

var score_label: Label
var best_label: Label
var combo_label: Label
var goal_label: Label
var moves_label: Label

var _ghost: PieceView
var _drag_index: int = -1
var _dragging: bool = false
var _candidate_origin: Vector2i = Vector2i.ZERO
var _candidate_valid: bool = false
var _display_score: float = 0.0
var _locked: bool = false
var _overlay: Control
var _daily_key: String = ""
var _previous_best: int = 0


func build() -> void:
	content.add_theme_constant_override("separation", 6)
	_daily_key = str(context.get("key", ""))
	_build_top()
	_build_score_block()
	_build_board()
	_build_tray()
	_connect_game()
	_start()
	UIKit.fade_in(self, 0.22)


func _build_top() -> void:
	var row := UIKit.hbox(10)
	row.custom_minimum_size = Vector2(0, 46)
	var chip := UIKit.make_panel(Color(ThemeMgr.color("gold"), 0.14), 16, 1, Color(ThemeMgr.color("gold"), 0.35))
	chip.custom_minimum_size = Vector2(200, 44)
	var best_box := UIKit.hbox(8)
	best_label = UIKit.make_label(Loc.format_number(Save.get_best(mode, int(context.get("level_id", 0)))), 20,
		ThemeMgr.color("gold"))
	best_box.add_child(UIKit.make_label(Loc.t("best"), 18, Color(ThemeMgr.color("gold"), 0.75)))
	best_box.add_child(best_label)
	chip.add_child(best_box)
	row.add_child(chip)
	row.add_child(UIKit.hspacer())
	if mode == "adventure":
		var level_id := int(context.get("level_id", 1))
		var title := Loc.t("level") + " " + str(level_id)
		row.add_child(UIKit.make_label(title, 22, ThemeMgr.color("dim")))
		row.add_child(UIKit.hspacer())
	var gear := UIKit.make_button("II", ThemeMgr.color("cell"), ThemeMgr.color("text"), 24, 46.0, 14)
	gear.custom_minimum_size = Vector2(60, 46)
	gear.pressed.connect(_open_pause)
	row.add_child(gear)
	content.add_child(row)


func _build_score_block() -> void:
	score_label = UIKit.outlined_label("0", 78, ThemeMgr.color("text"),
		ThemeMgr.color("bg_bottom"), 10)
	score_label.custom_minimum_size = Vector2(0, 92)
	content.add_child(score_label)

	combo_label = UIKit.outlined_label("", 26, ThemeMgr.color("accent"),
		ThemeMgr.color("bg_bottom"), 6)
	combo_label.custom_minimum_size = Vector2(0, 34)
	content.add_child(combo_label)

	var info := UIKit.hbox(10)
	goal_label = UIKit.make_label("", 20, ThemeMgr.color("dim"), HORIZONTAL_ALIGNMENT_LEFT)
	goal_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(goal_label)
	moves_label = UIKit.make_label("", 20, ThemeMgr.color("dim"), HORIZONTAL_ALIGNMENT_RIGHT)
	info.add_child(moves_label)
	content.add_child(info)


func _build_board() -> void:
	board_holder = Control.new()
	board_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_holder.custom_minimum_size = Vector2(0, 320)
	board_holder.clip_contents = false
	content.add_child(board_holder)
	board_view = BoardView.new()
	board_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board_view.reduced_motion = bool(Save.get_setting("reduce_motion", false))
	board_view.colorblind_symbols = bool(Save.get_setting("colorblind", false))
	board_view.high_contrast = bool(Save.get_setting("high_contrast", false))
	board_holder.add_child(board_view)


func _build_tray() -> void:
	tray_row = UIKit.hbox(10)
	tray_row.custom_minimum_size = Vector2(0, 168)
	tray_row.size_flags_vertical = Control.SIZE_SHRINK_END
	content.add_child(tray_row)
	for i in 3:
		var slot := PanelContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.custom_minimum_size = Vector2(0, 156)
		slot.add_theme_stylebox_override("panel", UIKit.style(
			Color(ThemeMgr.color("cell"), 0.55), 20, 1, Color(ThemeMgr.color("board_edge"), 0.45)))
		tray_row.add_child(slot)
		slots.append(slot)


func _connect_game() -> void:
	Game.board_changed.connect(_on_board_changed)
	Game.score_changed.connect(_on_score_changed)
	Game.pieces_changed.connect(_on_pieces_changed)
	Game.combo_changed.connect(_on_combo_changed)
	Game.line_cleared.connect(_on_lines)
	Game.perfect_clear_event.connect(_on_perfect)
	Game.game_over_event.connect(_on_game_over)
	Game.record_event.connect(_on_record)
	Game.move_resolved.connect(_on_move_resolved)


func _start() -> void:
	match mode:
		"resume":
			if not Game.restore():
				Game.new_game(_random_seed(), "classic")
		"adventure":
			var level_id := int(context.get("level_id", 1))
			if not Adv.start_level(level_id):
				Game.new_game(_random_seed(), "classic")
		"daily":
			var key := _daily_key if not _daily_key.is_empty() else Daily.today_key()
			Daily.start_day(key)
		_:
			Game.new_game(_random_seed(), "classic")
	_previous_best = Save.get_best(Game.mode, Game.level_id)
	_display_score = float(Game.score)
	board_view.set_board(Game.board)
	board_view.layout_now()
	_sync_hud()
	_rebuild_tray()
	call_deferred("_fit_pieces")


func _random_seed() -> int:
	return int(fmod(Time.get_unix_time_from_system() * 977.0, 2147483.0)) + randi() % 4096


func _process(delta: float) -> void:
	if absf(_display_score - float(Game.score)) > 0.5:
		_display_score = move_toward(_display_score, float(Game.score),
			delta * maxf(120.0, absf(float(Game.score) - _display_score) * 5.0))
		score_label.text = Loc.format_number(int(_display_score))


func relayout() -> void:
	board_view.layout_now()
	_fit_pieces()


func _fit_pieces() -> void:
	for pv in piece_views:
		if is_instance_valid(pv):
			pv.size = pv.get_parent().size
			pv.fit(pv.size - Vector2(10, 10))


func _sync_hud() -> void:
	score_label.text = Loc.format_number(Game.score)
	_display_score = float(Game.score)
	best_label.text = Loc.format_number(maxi(_previous_best, Game.score))
	if Game.goal.is_empty():
		goal_label.text = ""
	else:
		var target := int(Game.goal.get("target", 0))
		goal_label.text = Loc.t("goal") + ": " + Loc.format_number(mini(Game.goal_progress, target)) + " / " + Loc.format_number(target)
	if Game.moves_limit > 0:
		moves_label.text = Loc.tf("moves_left", [maxi(0, Game.moves_limit - Game.moves_used)])
	else:
		moves_label.text = ""
	_on_combo_changed(Game.combo.count, Game.combo.idle_plays)


func _on_board_changed() -> void:
	if board_view.board != Game.board:
		board_view.set_board(Game.board)
	board_view.layout_now()


func _on_score_changed(_score: int, gained: int) -> void:
	if gained > 0:
		_float_points(gained)
	best_label.text = Loc.format_number(maxi(_previous_best, Game.score))


func _on_combo_changed(count: int, idle: int) -> void:
	if count <= 1:
		combo_label.text = ""
		return
	var dots := ""
	for i in Game.combo.max_idle:
		dots += "â—" if i < (Game.combo.max_idle - idle) else "â—‹"
	combo_label.text = Loc.t("combo") + " x" + str(count) + "   " + dots


func _on_pieces_changed() -> void:
	_rebuild_tray()
	call_deferred("_fit_pieces")


func _rebuild_tray() -> void:
	for pv in piece_views:
		if is_instance_valid(pv):
			if pv.get_parent() != null:
				pv.get_parent().remove_child(pv)
			pv.queue_free()
	piece_views.clear()
	for i in Game.pieces.size():
		if i >= slots.size():
			break
		var piece := Game.pieces[i]
		var pv := PieceView.new()
		slots[i].add_child(pv)
		pv.setup(piece)
		pv.alpha = 0.32 if bool(piece.get("used", false)) else 1.0
		piece_views.append(pv)


func _on_lines(rows: PackedInt32Array, cols: PackedInt32Array, combo: int, _gained: int, entries: Array) -> void:
	board_view.animate_clear(entries)
	var line_count := rows.size() + cols.size()
	Audio.play_clear(line_count, combo)
	Audio.haptic("medium")
	var key := ScoreManager.combo_label_key(combo)
	if key.is_empty():
		key = "perfect" if line_count >= 4 else ""
	if not key.is_empty():
		_combo_popup(Loc.t(key))
	else:
		_combo_popup(Loc.t("nice") if line_count == 1 else Loc.t("great"))
	if combo >= 3:
		_pulse(combo_label)


func _on_perfect(gained: int, _sets: int) -> void:
	board_view.celebrate()
	Audio.play("perfect")
	Audio.haptic("heavy")
	var banner := UIKit.outlined_label(Loc.t("perfect_clear"), 44, ThemeMgr.color("gold"),
		ThemeMgr.color("bg_bottom"), 10)
	banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	banner.size = Vector2(640, 90)
	banner.position = board_holder.get_global_rect().get_center() - Vector2(320, 45) - get_global_rect().position
	add_child(banner)
	banner.z_index = 60
	banner.pivot_offset = banner.size * 0.5
	banner.scale = Vector2(0.4, 0.4)
	var tween := create_tween()
	tween.tween_property(banner, "scale", Vector2.ONE, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(1.1)
	tween.tween_property(banner, "modulate", Color(1, 1, 1, 0), 0.3)
	tween.tween_callback(banner.queue_free)
	_float_points(gained, ThemeMgr.color("gold"))


func _on_record(score: int) -> void:
	var label := UIKit.outlined_label(Loc.t("new_record"), 30, ThemeMgr.color("gold"),
		ThemeMgr.color("bg_bottom"), 8)
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	label.position = Vector2(0, 220)
	label.size = Vector2(get_viewport().get_visible_rect().size.x, 48)
	label.modulate = Color(1, 1, 1, 0)
	add_child(label)
	label.z_index = 60
	var tween := create_tween()
	tween.tween_property(label, "modulate", Color(1, 1, 1, 1), 0.2)
	tween.tween_interval(1.4)
	tween.tween_property(label, "modulate", Color(1, 1, 1, 0), 0.3)
	tween.tween_callback(label.queue_free)
	Audio.play("record")
	Audio.haptic("success")


func _on_move_resolved(result: Dictionary) -> void:
	if not bool(result.get("ok", false)):
		return
	if result.has("indices"):
		board_view.animate_place(result["indices"])
	if not Game.goal.is_empty():
		_sync_goal_only()
	if mode == "adventure" and Game.goal_reached() and not _locked:
		_locked = true
		call_deferred("_show_level_complete")


func _sync_goal_only() -> void:
	if Game.goal.is_empty():
		return
	var target := int(Game.goal.get("target", 0))
	goal_label.text = Loc.t("goal") + ": " + Loc.format_number(mini(Game.goal_progress, target)) + " / " + Loc.format_number(target)
	if Game.moves_limit > 0:
		moves_label.text = Loc.tf("moves_left", [maxi(0, Game.moves_limit - Game.moves_used)])


func _input(event: InputEvent) -> void:
	if _locked or _overlay != null:
		return
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			_begin_drag(mouse.position)
		else:
			_end_drag()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_begin_drag(touch.position)
		else:
			_end_drag()
	elif event is InputEventMouseMotion and _dragging:
		_update_drag((event as InputEventMouseMotion).position)
	elif event is InputEventScreenDrag and _dragging:
		_update_drag((event as InputEventScreenDrag).position)


func _begin_drag(position: Vector2) -> void:
	if _dragging:
		return
	if Game.remaining_count() == 0:
		return
	for i in piece_views.size():
		if i >= Game.pieces.size():
			break
		if bool(Game.pieces[i].get("used", false)):
			continue
		var pv := piece_views[i]
		if not is_instance_valid(pv):
			continue
		if pv.get_global_rect().has_point(position):
			_start_drag(i, position)
			return


func _start_drag(index: int, position: Vector2) -> void:
	_drag_index = index
	_dragging = true
	var piece := Game.pieces[index]
	_ghost = PieceView.new()
	_ghost.setup(piece)
	_ghost.ghost = true
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ghost)
	_ghost.z_index = 90
	if index < piece_views.size() and is_instance_valid(piece_views[index]):
		piece_views[index].alpha = 0.25
		piece_views[index].queue_redraw()
	Audio.play("select")
	Audio.haptic("light")
	_update_drag(position)


func _update_drag(position: Vector2) -> void:
	if _ghost == null:
		return
	board_view.layout_now()
	var cell := board_view.cell_size()
	if cell <= 0.0:
		return
	_ghost.cell = cell
	var ghost_size := _ghost.piece_size()
	_ghost.size = ghost_size
	_ghost.position = position - Vector2(ghost_size.x * 0.5, ghost_size.y + cell * 0.55)
	var origin := Vector2i.ZERO
	var rel := _ghost.position - board_view.grid_origin()
	origin = Vector2i(roundi(rel.x / cell), roundi(rel.y / cell))
	var piece := Game.pieces[_drag_index]
	var valid := Game.board.can_place(piece["cells"], origin)
	_candidate_origin = origin
	_candidate_valid = valid
	var absolute: Array[Vector2i] = []
	for offset in piece["cells"]:
		var step: Vector2i = offset
		absolute.append(origin + step)
	var rows: Array[int] = []
	var cols: Array[int] = []
	if valid:
		var mask := Game.board.to_mask() | BoardSolver.piece_bits(piece["cells"], origin)
		var resolved := BoardSolver.clear_full_lines(mask)
		for r in resolved["rows"]:
			rows.append(int(r))
		for c in resolved["cols"]:
			cols.append(int(c))
	board_view.set_preview(absolute, int(piece.get("color", 0)), valid, rows, cols)


func _end_drag() -> void:
	if not _dragging:
		return
	_dragging = false
	board_view.clear_preview()
	if _ghost == null:
		return
	if _candidate_valid:
		var result := Game.try_place(_drag_index, _candidate_origin)
		if bool(result.get("ok", false)):
			Audio.play("place")
			Audio.haptic("light")
			_discard_ghost(true)
			_drag_index = -1
			return
	Audio.play("invalid")
	Audio.haptic("error")
	_return_ghost()


func _discard_ghost(success: bool) -> void:
	if _ghost == null:
		return
	var ghost := _ghost
	_ghost = null
	var tween := create_tween()
	tween.tween_property(ghost, "modulate", Color(1, 1, 1, 0), 0.08 if success else 0.12)
	tween.tween_callback(ghost.queue_free)


func _return_ghost() -> void:
	if _ghost == null:
		return
	var ghost := _ghost
	_ghost = null
	var target := Vector2.ZERO
	if _drag_index >= 0 and _drag_index < piece_views.size() and is_instance_valid(piece_views[_drag_index]):
		var pv := piece_views[_drag_index]
		pv.alpha = 1.0
		pv.queue_redraw()
		target = pv.get_global_rect().get_center() - get_global_rect().position
	var tween := create_tween().set_parallel(true)
	tween.tween_property(ghost, "position", target - ghost.size * 0.5, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(ghost, "modulate", Color(1, 1, 1, 0), 0.18)
	tween.tween_property(ghost, "scale", Vector2(0.7, 0.7), 0.18)
	tween.chain().tween_callback(ghost.queue_free)
	_drag_index = -1


func _combo_popup(text: String) -> void:
	if text.is_empty():
		return
	var label := UIKit.outlined_label(text, 40, ThemeMgr.color("accent"),
		ThemeMgr.color("bg_bottom"), 8)
	label.size = Vector2(520, 70)
	label.position = board_holder.get_global_rect().get_center() - get_global_rect().position - Vector2(260, 35)
	add_child(label)
	label.z_index = 70
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2(0.5, 0.5)
	var tween := create_tween()
	tween.tween_property(label, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "position:y", label.position.y - 40.0, 0.5)
	tween.tween_interval(0.25)
	tween.tween_property(label, "modulate", Color(1, 1, 1, 0), 0.25)
	tween.tween_callback(label.queue_free)


func _float_points(amount: int, color: Color = Color.WHITE) -> void:
	var label := UIKit.outlined_label("+" + Loc.format_number(amount), 26,
		color if color != Color.WHITE else ThemeMgr.color("gold"), ThemeMgr.color("bg_bottom"), 6)
	label.size = Vector2(200, 40)
	var board_rect := board_holder.get_global_rect()
	label.position = board_rect.get_center() - get_global_rect().position - Vector2(100, 20)
	add_child(label)
	label.z_index = 65
	var tween := create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 90.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate", Color(1, 1, 1, 0), 0.7)
	tween.chain().tween_callback(label.queue_free)


func _pulse(node: Control) -> void:
	node.pivot_offset = node.size * 0.5
	node.scale = Vector2(1.25, 1.25)
	var tween := create_tween()
	tween.tween_property(node, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _open_pause() -> void:
	if _overlay != null or _locked:
		return
	var layer := _make_overlay()
	var box := _panel_into(layer)
	box.add_child(UIKit.make_label(Loc.t("settings"), 32, ThemeMgr.color("text"), HORIZONTAL_ALIGNMENT_CENTER))
	var settings: Dictionary = Save.data.get("settings", {})
	box.add_child(UIKit.make_toggle_row(Loc.t("music"), bool(settings.get("music", true)),
		func(value: bool) -> void:
			settings["music"] = value
			Audio.music_enabled = value
			if value:
				Audio.start_music()
			else:
				Audio.music_player().stop()
			Save.set_setting("music", value)))
	box.add_child(UIKit.make_toggle_row(Loc.t("sfx"), bool(settings.get("sfx", true)),
		func(value: bool) -> void:
			Audio.sfx_enabled = value
			Save.set_setting("sfx", value)))
	box.add_child(UIKit.make_toggle_row(Loc.t("haptics"), bool(settings.get("haptics", true)),
		func(value: bool) -> void:
			Audio.haptics_enabled = value
			Save.set_setting("haptics", value)))
	box.add_child(UIKit.make_toggle_row(Loc.t("reduce_motion"), bool(settings.get("reduce_motion", false)),
		func(value: bool) -> void:
			Save.set_setting("reduce_motion", value)
			board_view.reduced_motion = value
			background.reduced = value))
	box.add_child(UIKit.spacer(6))
	var resume := UIKit.make_button(Loc.t("continue"), ThemeMgr.color("accent"),
		ThemeMgr.color("bg_bottom"), 26, 60.0, 18)
	resume.pressed.connect(_close_overlay)
	box.add_child(resume)
	var restart := UIKit.make_button(Loc.t("restart_game"), ThemeMgr.color("cell"),
		ThemeMgr.color("text"), 24, 56.0, 16)
	restart.pressed.connect(func() -> void:
		_close_overlay()
		main.show_game("classic"))
	box.add_child(restart)
	var menu := UIKit.make_button(Loc.t("main_menu"), ThemeMgr.color("cell"),
		ThemeMgr.color("text"), 24, 56.0, 16)
	menu.pressed.connect(func() -> void:
		main.quit_to_menu_safe())
	box.add_child(menu)


func _show_level_complete() -> void:
	Audio.play("win")
	Audio.haptic("success")
	var level_id := int(context.get("level_id", 1))
	Adv.complete_level(level_id)
	var summary := Game.game_summary()
	var layer := _make_overlay()
	var box := _panel_into(layer)
	var header := UIKit.outlined_label(Loc.t("level_complete"), 38, ThemeMgr.color("gold"),
		ThemeMgr.color("bg_bottom"), 8)
	box.add_child(header)
	var level := Adv.get_level(level_id)
	box.add_child(UIKit.make_label(Adv.goal_text(level), 22, ThemeMgr.color("dim"), HORIZONTAL_ALIGNMENT_CENTER))
	_stats_grid(box, summary)
	var next_id := Adv.next_level(level_id)
	var next_button := UIKit.make_button(Loc.t("continue") if next_id > 0 else Loc.t("main_menu"),
		ThemeMgr.color("accent"), ThemeMgr.color("bg_bottom"), 26, 64.0, 20)
	next_button.pressed.connect(func() -> void:
		if next_id > 0:
			main.show_game("adventure", {"level_id": next_id})
		else:
			main.show_menu())
	box.add_child(next_button)
	var replay := UIKit.make_button(Loc.t("try_again"), ThemeMgr.color("cell"),
		ThemeMgr.color("text"), 22, 54.0, 16)
	replay.pressed.connect(func() -> void: main.show_game("adventure", {"level_id": level_id}))
	box.add_child(replay)
	var menu := UIKit.make_button(Loc.t("main_menu"), ThemeMgr.color("cell"),
		ThemeMgr.color("text"), 22, 54.0, 16)
	menu.pressed.connect(func() -> void: main.show_menu())
	box.add_child(menu)


func _on_game_over(summary: Dictionary) -> void:
	if mode == "adventure" and bool(summary.get("goal_reached", false)):
		return
	_locked = true
	await get_tree().process_frame
	Audio.play("lose")
	Audio.haptic("heavy")
	if mode == "daily":
		Daily.finish(_daily_key if not _daily_key.is_empty() else Daily.today_key(), int(summary.get("score", 0)))
	Ach.check_all()
	var layer := _make_overlay()
	var box := _panel_into(layer)
	box.add_child(UIKit.outlined_label(Loc.t("game_over"), 40, ThemeMgr.color("text"),
		ThemeMgr.color("bg_bottom"), 8))
	_stats_grid(box, summary)
	var beat := int(summary.get("score", 0)) > _previous_best and _previous_best > 0
	if beat:
		box.add_child(UIKit.make_label(Loc.t("new_record"), 24, ThemeMgr.color("gold"),
			HORIZONTAL_ALIGNMENT_CENTER))
	var rescue_available := Game.rescue_available()
	if rescue_available:
		var rescue := UIKit.make_button(Loc.t("continue_game"), ThemeMgr.color("accent"),
			ThemeMgr.color("bg_bottom"), 26, 64.0, 20)
		rescue.pressed.connect(func() -> void:
			_close_overlay()
			_locked = false
			if Game.rescue():
				_display_score = float(Game.score)
				_sync_hud()
				_rebuild_tray()
				call_deferred("_fit_pieces"))
		box.add_child(rescue)
	var again := UIKit.make_button(Loc.t("try_again"),
		ThemeMgr.color("cell") if rescue_available else ThemeMgr.color("accent"),
		ThemeMgr.color("text") if rescue_available else ThemeMgr.color("bg_bottom"), 26, 62.0, 20)
	again.pressed.connect(func() -> void: main.show_game(mode if mode != "resume" else "classic", context))
	box.add_child(again)
	var share := UIKit.make_button(Loc.t("share"), ThemeMgr.color("cell"),
		ThemeMgr.color("text"), 22, 54.0, 16)
	share.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(Loc.tf("share_text", [Loc.format_number(int(summary.get("score", 0)))]))
		main.toast(Loc.t("share")))
	box.add_child(share)
	var menu := UIKit.make_button(Loc.t("main_menu"), ThemeMgr.color("cell"),
		ThemeMgr.color("text"), 22, 54.0, 16)
	menu.pressed.connect(func() -> void: main.show_menu())
	box.add_child(menu)


func _stats_grid(box: VBoxContainer, summary: Dictionary) -> void:
	var rows := [
		[Loc.t("score"), Loc.format_number(int(summary.get("score", 0)))],
		[Loc.t("best"), Loc.format_number(int(summary.get("best", 0)))],
		[Loc.t("max_combo"), "x" + str(int(summary.get("max_combo", 0)))],
		[Loc.t("lines_cleared"), Loc.format_number(int(summary.get("lines", 0)))],
		[Loc.t("perfect_clears"), Loc.format_number(int(summary.get("perfect_clears", 0)))]
	]
	for row in rows:
		var line := UIKit.hbox(10)
		var left := UIKit.make_label(str(row[0]), 22, ThemeMgr.color("dim"), HORIZONTAL_ALIGNMENT_LEFT)
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(left)
		line.add_child(UIKit.make_label(str(row[1]), 24, ThemeMgr.color("text"), HORIZONTAL_ALIGNMENT_RIGHT))
		box.add_child(line)


func _make_overlay() -> Control:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.z_index = 100
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.74)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	add_child(layer)
	_overlay = layer
	return layer


func _panel_into(layer: Control) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var panel := UIKit.make_panel(Color(ThemeMgr.color("bg_top"), 0.98), 26, 2, ThemeMgr.color("board_edge"))
	panel.custom_minimum_size = Vector2(580, 0)
	center.add_child(panel)
	var box := UIKit.vbox(12)
	panel.add_child(box)
	return box


func _close_overlay() -> void:
	if _overlay != null:
		_overlay.queue_free()
		_overlay = null
