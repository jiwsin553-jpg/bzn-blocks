extends ScreenBase
## Statistics and achievements, all read from the local save.


func build() -> void:
	add_header(Loc.t("stats"), func() -> void: main.show_menu())
	Ach.check_all()
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var box := UIKit.vbox(12)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)

	var stats := Save.get_stats()
	var cards := [
		[Loc.t("games_played"), Loc.format_number(int(stats.get("games", 0)))],
		[Loc.t("best"), Loc.format_number(Save.get_best("classic"))],
		[Loc.t("avg_score"), Loc.format_number(Save.average_score())],
		[Loc.t("time_played"), Loc.format_time(int(stats.get("time", 0.0)))],
		[Loc.t("blocks_placed"), Loc.format_number(int(stats.get("blocks", 0)))],
		[Loc.t("lines_cleared"), Loc.format_number(int(stats.get("lines", 0)))],
		[Loc.t("max_combo"), "x" + str(int(stats.get("max_combo", 0)))],
		[Loc.t("perfect_clears"), Loc.format_number(int(stats.get("perfect_clears", 0)))],
		[Loc.t("levels_completed"), "%d / %d" % [int(stats.get("levels", 0)), Adv.level_count()]],
		[Loc.t("dailies_completed"), Loc.format_number(int(stats.get("dailies", 0)))],
		[Loc.t("streak"), Loc.format_number(int(stats.get("streak", 0)))]
	]
	for card in cards:
		box.add_child(_row(str(card[0]), str(card[1])))

	box.add_child(UIKit.spacer(10))
	box.add_child(UIKit.make_label(Loc.t("achievements") + "  " + str(Ach.total_unlocked()) + "/" + str(Ach.definitions.size()),
		22, ThemeMgr.color("dim")))
	for def in Ach.definitions:
		box.add_child(_achievement_card(def))
	box.add_child(UIKit.spacer(30))


func _row(label_text: String, value_text: String) -> PanelContainer:
	var panel := UIKit.make_panel(Color(ThemeMgr.color("cell"), 0.45), 16)
	var line := UIKit.hbox(10)
	var left := UIKit.make_label(label_text, 22, ThemeMgr.color("dim"))
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(left)
	line.add_child(UIKit.make_label(value_text, 24, ThemeMgr.color("text"), HORIZONTAL_ALIGNMENT_RIGHT))
	panel.add_child(line)
	return panel


func _achievement_card(def: Dictionary) -> Control:
	var unlocked := Save.has_achievement(str(def.get("id", "")))
	var panel := UIKit.make_panel(Color(ThemeMgr.color("cell"), 0.42 if not unlocked else 0.62), 16,
		1, Color(ThemeMgr.color("gold") if unlocked else ThemeMgr.color("board_edge"), 0.5))
	var box := UIKit.vbox(6)
	panel.add_child(box)
	var header := UIKit.hbox(8)
	var title := UIKit.make_label(Ach.title(def), 20,
		ThemeMgr.color("gold") if unlocked else ThemeMgr.color("text"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(UIKit.make_label(Loc.t("completed") if unlocked else "", 14,
		ThemeMgr.color("gold")))
	box.add_child(header)
	box.add_child(UIKit.make_label(Ach.description(def), 16, ThemeMgr.color("dim")))
	if not unlocked:
		var bar := ProgressBar.new()
		bar.max_value = 1.0
		bar.value = Ach.progress(def)
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 8)
		bar.add_theme_stylebox_override("background", UIKit.style(Color(0, 0, 0, 0.35), 4))
		bar.add_theme_stylebox_override("fill", UIKit.style(ThemeMgr.color("accent"), 4))
		box.add_child(bar)
	return panel
