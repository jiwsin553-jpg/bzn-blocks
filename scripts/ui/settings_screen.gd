extends ScreenBase
## Full settings: audio, haptics, language, theme, accessibility, reset.


func build() -> void:
	add_header(Loc.t("settings"), func() -> void: main.show_menu())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroll)
	var box := UIKit.vbox(16)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)

	var settings: Dictionary = Save.data.get("settings", {})

	box.add_child(_section(Loc.t("settings")))
	box.add_child(UIKit.make_toggle_row(Loc.t("music"), bool(settings.get("music", true)),
		func(value: bool) -> void:
			Save.set_setting("music", value)
			Audio.music_enabled = value
			if value:
				Audio.start_music()
			else:
				Audio.music_player().stop()))
	box.add_child(UIKit.make_toggle_row(Loc.t("sfx"), bool(settings.get("sfx", true)),
		func(value: bool) -> void:
			Save.set_setting("sfx", value)
			Audio.sfx_enabled = value
			Audio.play("tap")))
	box.add_child(UIKit.make_toggle_row(Loc.t("haptics"), bool(settings.get("haptics", true)),
		func(value: bool) -> void:
			Save.set_setting("haptics", value)
			Audio.haptics_enabled = value
			Audio.haptic("light")))

	box.add_child(_divider())
	box.add_child(_language_row(settings))
	box.add_child(_theme_row(settings))
	box.add_child(_fps_row(settings))

	box.add_child(_divider())
	box.add_child(UIKit.make_toggle_row(Loc.t("reduce_motion"), bool(settings.get("reduce_motion", false)),
		func(value: bool) -> void:
			Save.set_setting("reduce_motion", value)
			background.reduced = value))
	box.add_child(UIKit.make_toggle_row(Loc.t("high_contrast"), bool(settings.get("high_contrast", false)),
		func(value: bool) -> void: Save.set_setting("high_contrast", value)))
	box.add_child(UIKit.make_toggle_row(Loc.t("colorblind"), bool(settings.get("colorblind", false)),
		func(value: bool) -> void: Save.set_setting("colorblind", value)))

	box.add_child(_divider())
	var reset := UIKit.make_button(Loc.t("reset_progress"), Color(ThemeMgr.color("danger"), 0.85),
		Color.WHITE, 24, 58.0, 16)
	reset.pressed.connect(_confirm_reset)
	box.add_child(reset)
	box.add_child(UIKit.spacer(30))


func _section(title: String) -> Label:
	return UIKit.make_label(title.to_upper(), 18, ThemeMgr.color("dim"))


func _divider() -> Control:
	var line := ColorRect.new()
	line.color = Color(ThemeMgr.color("board_edge"), 0.4)
	line.custom_minimum_size = Vector2(0, 1)
	return line


func _language_row(settings: Dictionary) -> HBoxContainer:
	var row := UIKit.hbox(10)
	var label := UIKit.make_label(Loc.t("language"), 26, ThemeMgr.color("text"))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var current := str(settings.get("language", "pt_BR"))
	for code in Loc.available_languages():
		var active := code == current
		var bg: Color = ThemeMgr.color("accent") if active else ThemeMgr.color("cell")
		var fg: Color = ThemeMgr.color("bg_bottom") if active else ThemeMgr.color("text")
		var text := "Português" if code == "pt_BR" else "English"
		var button := UIKit.make_button(text, bg, fg, 18, 46.0, 12)
		button.custom_minimum_size = Vector2(110, 46)
		var chosen := code
		button.pressed.connect(func() -> void:
			Save.set_setting("language", chosen)
			Loc.set_language(chosen)
			main.show_settings())
		row.add_child(button)
	return row


func _theme_row(settings: Dictionary) -> HBoxContainer:
	var row := UIKit.hbox(10)
	var label := UIKit.make_label(Loc.t("theme"), 26, ThemeMgr.color("text"))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var button := UIKit.make_button(ThemeMgr.display_name(str(settings.get("theme", "classic_blue"))),
		ThemeMgr.color("cell"), ThemeMgr.color("text"), 18, 46.0, 12)
	button.custom_minimum_size = Vector2(180, 46)
	button.pressed.connect(func() -> void: main.show_themes())
	row.add_child(button)
	return row


func _fps_row(settings: Dictionary) -> HBoxContainer:
	var row := UIKit.hbox(10)
	var label := UIKit.make_label(Loc.t("fps_limit"), 26, ThemeMgr.color("text"))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var option := OptionButton.new()
	option.add_item("60", 0)
	option.add_item("120", 1)
	option.add_item("∞", 2)
	var current := int(settings.get("fps_limit", 60))
	option.selected = 2 if current <= 0 else (1 if current >= 120 else 0)
	option.custom_minimum_size = Vector2(140, 46)
	option.add_theme_font_size_override("font_size", 18)
	option.item_selected.connect(func(index: int) -> void:
		var value := 60
		if index == 1:
			value = 120
		elif index == 2:
			value = 0
		Save.set_setting("fps_limit", value)
		Engine.max_fps = value)
	row.add_child(option)
	return row


func _confirm_reset() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = Loc.t("reset_progress")
	dialog.dialog_text = Loc.t("reset_warning")
	add_child(dialog)
	dialog.confirmed.connect(func() -> void:
		Save.reset_progress()
		ThemeMgr.apply("classic_blue")
		Loc.set_language("pt_BR")
		main.show_menu())
	dialog.popup_centered()
