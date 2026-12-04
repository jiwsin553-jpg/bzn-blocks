extends ScreenBase
## Theme picker with live palette swatches.


func build() -> void:
	add_header(Loc.t("themes"), func() -> void: main.show_menu())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)

	for id in ThemeMgr.theme_order():
		grid.add_child(_card(id))
	content.add_child(UIKit.spacer(12))


func _card(id: String) -> Control:
	var unlocked := Save.is_theme_unlocked(id)
	var selected := ThemeMgr.current_id == id
	var palette: Dictionary = ThemeMgr.palette_of(id)
	var panel := UIKit.make_panel(Color(palette["board"], 0.95 if unlocked else 0.55), 20,
		2 if selected else 1,
		ThemeMgr.color("accent") if selected else Color(ThemeMgr.color("board_edge"), 0.5))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := UIKit.vbox(8)
	panel.add_child(box)
	var swatch := UIKit.hbox(0)
	swatch.custom_minimum_size = Vector2(0, 30)
	for color in palette["blocks"]:
		var strip := ColorRect.new()
		strip.color = color
		strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		strip.custom_minimum_size = Vector2(0, 30)
		swatch.add_child(strip)
	box.add_child(swatch)
	var name_label := UIKit.make_label(ThemeMgr.display_name(id), 20,
		palette["text"] if unlocked else ThemeMgr.color("dim"))
	box.add_child(name_label)
	if not unlocked:
		box.add_child(UIKit.make_label(Loc.t("locked"), 14, ThemeMgr.color("dim")))
	var button := UIKit.make_button(Loc.t("select") if unlocked else Loc.t("locked"),
		ThemeMgr.color("accent") if unlocked else ThemeMgr.color("cell"),
		ThemeMgr.color("bg_bottom") if unlocked else ThemeMgr.color("dim"), 16, 42.0, 12)
	button.disabled = not unlocked
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var chosen := id
	button.pressed.connect(func() -> void:
		Save.set_setting("theme", chosen)
		ThemeMgr.apply(chosen)
		main.show_themes())
	box.add_child(button)
	return panel
