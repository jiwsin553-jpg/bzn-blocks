extends ScreenBase
## Adventure map: 100 levels in a scrollable grid, with progression state.


func build() -> void:
	add_header(Loc.t("adventure"), func() -> void: main.show_menu())
	var stats := Save.get_stats()
	var total := Adv.level_count()
	var completed := int(stats.get("levels", 0))
	var bar := ProgressBar.new()
	bar.max_value = float(maxi(1, total))
	bar.value = float(completed)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 12)
	bar.add_theme_stylebox_override("background", UIKit.style(Color(0, 0, 0, 0.35), 6))
	bar.add_theme_stylebox_override("fill", UIKit.style(ThemeMgr.color("gold"), 6))
	content.add_child(bar)
	content.add_child(UIKit.make_label("%d / %d" % [completed, total], 18, ThemeMgr.color("dim"),
		HORIZONTAL_ALIGNMENT_CENTER))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	for level in Adv.levels:
		grid.add_child(_level_button(level))
	content.add_child(UIKit.spacer(12))


func _level_button(level: Dictionary) -> Button:
	var level_id := int(level.get("id", 1))
	var unlocked := Adv.is_unlocked(level_id)
	var completed := Adv.is_completed(level_id)
	var bg: Color = ThemeMgr.color("cell")
	var fg: Color = ThemeMgr.color("text")
	if completed:
		bg = Color(ThemeMgr.color("gold"), 0.85)
		fg = ThemeMgr.color("bg_bottom")
	elif not unlocked:
		bg = Color(ThemeMgr.color("cell"), 0.45)
		fg = Color(ThemeMgr.color("dim"), 0.6)
	var button := UIKit.make_button(str(level_id), bg, fg, 22, 64.0, 16)
	button.custom_minimum_size = Vector2(0, 64)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.disabled = not unlocked
	var chosen := level_id
	button.pressed.connect(func() -> void:
		Audio.play("tap")
		main.show_game("adventure", {"level_id": chosen}))
	return button
