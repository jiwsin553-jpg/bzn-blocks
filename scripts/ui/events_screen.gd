extends ScreenBase
## Seasonal events. Active events are matched against the local month.

const EVENTS_PATH := "res://data/events.json"


func build() -> void:
	add_header(Loc.t("events_title"), func() -> void: main.show_menu())
	var events := _load_events()
	var month := int(Time.get_date_dict_from_system()["month"])
	var active := 0
	for event in events:
		var months: Array = event.get("months", [])
		var is_active := (months as Array).has(month)
		if is_active:
			active += 1
		content.add_child(_card(event, is_active))
	if active == 0:
		content.add_child(UIKit.make_label(Loc.t("coming_soon"), 22, ThemeMgr.color("dim"),
			HORIZONTAL_ALIGNMENT_CENTER))
	content.add_child(UIKit.spacer(12))


func _load_events() -> Array:
	var file := FileAccess.open(EVENTS_PATH, FileAccess.READ)
	if file == null:
		return []
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary and parsed.has("events"):
		return parsed["events"]
	return []


func _card(event: Dictionary, active: bool) -> Control:
	var palette := ThemeMgr.palette_of(str(event.get("theme", "classic_blue")))
	var panel := UIKit.make_panel(Color(palette["board"], 0.92) if active else Color(ThemeMgr.color("cell"), 0.4),
		20, 2 if active else 1, Color(ThemeMgr.color("accent"), 0.6) if active else Color(ThemeMgr.color("board_edge"), 0.4))
	var box := UIKit.vbox(8)
	panel.add_child(box)
	var swatch := UIKit.hbox(0)
	swatch.custom_minimum_size = Vector2(0, 18)
	for color in palette["blocks"]:
		var strip := ColorRect.new()
		strip.color = color
		strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		strip.custom_minimum_size = Vector2(0, 18)
		swatch.add_child(strip)
	box.add_child(swatch)
	box.add_child(UIKit.make_label(Loc.t(str(event.get("name_key", "season_default"))), 24,
		palette["text"]))
	box.add_child(UIKit.make_label(Loc.t("event_live") if active else Loc.t("coming_soon"), 16,
		ThemeMgr.color("gold") if active else ThemeMgr.color("dim")))
	var theme_id := str(event.get("theme", "classic_blue"))
	if active:
		var play := UIKit.make_button(Loc.t("play_now"), ThemeMgr.color("accent"),
			ThemeMgr.color("bg_bottom"), 20, 52.0, 14)
		play.pressed.connect(func() -> void:
			Save.set_setting("theme", theme_id)
			ThemeMgr.apply(theme_id)
			main.show_game("classic"))
		box.add_child(play)
	return panel
