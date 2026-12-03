extends ScreenBase
## Title screen. Animated backdrop, personal best, and every entry point.


func build() -> void:
	var p := ThemeMgr.palette
	var text: Color = p.get("text", Color.WHITE)
	var dim: Color = p.get("dim", Color.GRAY)
	var accent: Color = p.get("accent", Color.CYAN)
	var gold: Color = p.get("gold", Color.GOLD)

	var top := UIKit.spacer(36)
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(top)

	var title := UIKit.outlined_label("BZN", 96, text, p.get("bg_bottom", Color.BLACK), 10)
	content.add_child(title)
	var subtitle := UIKit.outlined_label("BLOCKS", 40, accent, p.get("bg_bottom", Color.BLACK), 8)
	content.add_child(subtitle)
	content.add_child(UIKit.make_label(Loc.t("tagline"), 20, dim, HORIZONTAL_ALIGNMENT_CENTER))

	content.add_child(UIKit.spacer(18))

	var best_row := UIKit.hbox(10)
	best_row.alignment = BoxContainer.ALIGNMENT_CENTER
	best_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var best_chip := UIKit.make_panel(Color(gold, 0.14), 18, 1, Color(gold, 0.35))
	var best_label := UIKit.make_label("★  " + Loc.format_number(Save.get_best("classic")), 24, gold)
	best_chip.add_child(best_label)
	best_row.add_child(best_chip)
	content.add_child(best_row)

	var middle := UIKit.spacer(24)
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(middle)

	var has_save := not Save.get_active_game().is_empty()
	if has_save:
		var cont := UIKit.make_button(Loc.t("continue"), accent, p.get("bg_bottom", Color.BLACK), 32, 74.0, 22)
		cont.pressed.connect(func() -> void: main.show_game("resume"))
		content.add_child(cont)

	var play := UIKit.make_button(Loc.t("play"), Color(accent, 1.0) if not has_save else p.get("cell", Color.DARK_BLUE),
		p.get("bg_bottom", Color.BLACK) if not has_save else text, 32, 74.0 if not has_save else 62.0, 22)
	play.pressed.connect(_on_play)
	content.add_child(play)

	var adv := UIKit.make_button(Loc.t("adventure"), p.get("cell", Color.DARK_BLUE), text, 28, 62.0, 18)
	adv.pressed.connect(func() -> void: main.show_adventure())
	content.add_child(adv)

	var daily := UIKit.make_button(Loc.t("daily"), p.get("cell", Color.DARK_BLUE), text, 28, 62.0, 18)
	daily.pressed.connect(func() -> void: main.show_daily())
	content.add_child(daily)

	var events := UIKit.make_button(Loc.t("events"), p.get("cell", Color.DARK_BLUE), text, 28, 62.0, 18)
	events.pressed.connect(func() -> void: main.show_events())
	content.add_child(events)

	content.add_child(UIKit.spacer(6))

	var row := UIKit.hbox(10)
	for entry in [["stats", "stats"], ["themes", "themes"], ["settings", "settings"]]:
		var button := UIKit.make_button(Loc.t(str(entry[0])), p.get("bg_top", Color.BLACK), dim, 20, 54.0, 16)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var key: String = str(entry[1])
		button.pressed.connect(func() -> void:
			if key == "stats":
				main.show_stats()
			elif key == "themes":
				main.show_themes()
			else:
				main.show_settings())
		row.add_child(button)
	content.add_child(row)

	var bottom := UIKit.spacer(18)
	bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(bottom)

	var version := UIKit.make_label("v1.0", 16, Color(dim, 0.5), HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(version)

	UIKit.fade_in(self, 0.3)


func _on_play() -> void:
	if Save.get_active_game().is_empty():
		main.show_game("classic")
		return
	var dialog := ConfirmationDialog.new()
	dialog.title = Loc.t("play")
	dialog.dialog_text = Loc.t("reset_warning")
	add_child(dialog)
	dialog.confirmed.connect(func() -> void:
		Save.clear_active_game()
		main.show_game("classic"))
	dialog.popup_centered()
