extends ScreenBase
## Daily challenge: deterministic seed, monthly calendar, streak.


func build() -> void:
	add_header(Loc.t("daily"), func() -> void: main.show_menu())
	var today := Daily.today_key()
	var target := Daily.target_score()
	var completed := Daily.is_completed(today)

	content.add_child(UIKit.make_label("Seed " + today, 18, ThemeMgr.color("dim"),
		HORIZONTAL_ALIGNMENT_CENTER))
	content.add_child(UIKit.make_label(Loc.tf("goal_score", [Loc.format_number(target)]), 26,
		ThemeMgr.color("text"), HORIZONTAL_ALIGNMENT_CENTER))

	var streak := Daily.streak()
	content.add_child(UIKit.make_label(Loc.t("streak") + ": " + str(streak), 20,
		ThemeMgr.color("gold"), HORIZONTAL_ALIGNMENT_CENTER))

	var play := UIKit.make_button(Loc.t("play") if not completed else Loc.t("try_again"),
		ThemeMgr.color("accent"), ThemeMgr.color("bg_bottom"), 28, 66.0, 20)
	play.pressed.connect(func() -> void:
		main.show_game("daily", {"key": today}))
	content.add_child(play)

	if completed:
		content.add_child(UIKit.make_label(Loc.t("completed") + "  -  " +
			Loc.format_number(Daily.today_score()), 20, ThemeMgr.color("gold"),
			HORIZONTAL_ALIGNMENT_CENTER))

	content.add_child(UIKit.spacer(8))
	content.add_child(_calendar(today))
	content.add_child(UIKit.spacer(12))


func _calendar(today: String) -> Control:
	var date := Time.get_date_dict_from_system()
	var year := int(date["year"])
	var month := int(date["month"])
	var panel := UIKit.make_panel(Color(ThemeMgr.color("cell"), 0.35), 20, 1,
		Color(ThemeMgr.color("board_edge"), 0.4))
	var box := UIKit.vbox(8)
	panel.add_child(box)
	box.add_child(UIKit.make_label(Daily.month_name(year, month), 22, ThemeMgr.color("text"),
		HORIZONTAL_ALIGNMENT_CENTER))

	var header := GridContainer.new()
	header.columns = 7
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var names := ["S", "M", "T", "W", "T", "F", "S"]
	if Loc.language == "pt_BR":
		names = ["D", "S", "T", "Q", "Q", "S", "S"]
	for name in names:
		var label := UIKit.make_label(str(name), 14, ThemeMgr.color("dim"), HORIZONTAL_ALIGNMENT_CENTER)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header.add_child(label)
	box.add_child(header)

	var grid := GridContainer.new()
	grid.columns = 7
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	for entry in Daily.month_grid(year, month):
		var cell := Control.new()
		cell.custom_minimum_size = Vector2(0, 42)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not bool(entry.get("empty", false)):
			var day_label := UIKit.make_label(str(entry["day"]), 16,
				ThemeMgr.color("text"), HORIZONTAL_ALIGNMENT_CENTER)
			day_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			if bool(entry.get("completed", false)):
				day_label.add_theme_color_override("font_color", ThemeMgr.color("gold"))
			if bool(entry.get("is_today", false)):
				day_label.add_theme_color_override("font_color", ThemeMgr.color("accent"))
			cell.add_child(day_label)
		grid.add_child(cell)
	box.add_child(grid)
	return panel
