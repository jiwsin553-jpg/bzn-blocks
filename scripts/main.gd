extends Node
## Boot + navigation. Screens are plain Controls built in code; this node
## owns the transition layer and the live screen instance.

const MainMenuScreen := preload("res://scripts/ui/main_menu_screen.gd")
const GameScreen := preload("res://scripts/ui/game_screen.gd")
const SettingsScreen := preload("res://scripts/ui/settings_screen.gd")
const StatsScreen := preload("res://scripts/ui/stats_screen.gd")
const ThemesScreen := preload("res://scripts/ui/themes_screen.gd")
const AdventureScreen := preload("res://scripts/ui/adventure_screen.gd")
const DailyScreen := preload("res://scripts/ui/daily_screen.gd")
const EventsScreen := preload("res://scripts/ui/events_screen.gd")

var root: Control
var current: Control
var _fade: ColorRect
var _busy: bool = false


func _ready() -> void:
	Save.load_game()
	Loc.set_language(str(Save.get_setting("language", "pt_BR")))
	ThemeMgr.apply(str(Save.get_setting("theme", "classic_blue")))
	Audio.configure(Save.data.get("settings", {}))
	_apply_display()

	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)

	get_viewport().size_changed.connect(_on_viewport_resized)
	show_menu()
	if OS.get_cmdline_user_args().has("--autotest"):
		call_deferred("_run_autotest")
	elif OS.get_cmdline_user_args().has("--uitest"):
		call_deferred("_run_uitest")
	elif OS.get_cmdline_user_args().has("--shots"):
		call_deferred("_run_shots")


func _run_shots() -> void:
	await get_tree().create_timer(0.7).timeout
	_save_shot("menu")
	show_game("classic")
	await get_tree().create_timer(0.9).timeout
	if Game.pieces.size() > 0:
		var mask := Game.board.to_mask()
		var options := BoardSolver.placements(mask, Game.pieces[0]["cells"])
		if not options.is_empty():
			Game.try_place(0, (options[0] as Dictionary)["origin"])
	await get_tree().create_timer(0.7).timeout
	_save_shot("game")
	show_adventure()
	await get_tree().create_timer(0.7).timeout
	_save_shot("adventure")
	show_daily()
	await get_tree().create_timer(0.7).timeout
	_save_shot("daily")
	show_themes()
	await get_tree().create_timer(0.7).timeout
	_save_shot("themes")
	show_stats()
	await get_tree().create_timer(0.7).timeout
	_save_shot("stats")
	show_settings()
	await get_tree().create_timer(0.7).timeout
	_save_shot("settings")
	get_tree().quit(0)


func _save_shot(name: String) -> void:
	var image := get_viewport().get_texture().get_image()
	if image == null:
		print("SHOT FAILED ", name)
		return
	var path := "user://shot_%s.png" % name
	image.save_png(path)
	print("SHOT ", ProjectSettings.globalize_path(path))


func _run_uitest() -> void:
	print("UITEST start")
	var screens: Array = [MainMenuScreen, AdventureScreen, DailyScreen, EventsScreen,
		StatsScreen, ThemesScreen, SettingsScreen]
	for script in screens:
		var screen: Control = script.new()
		screen.main = self
		root.add_child(screen)
		await get_tree().process_frame
		await get_tree().process_frame
		screen.queue_free()
		await get_tree().process_frame
	var game: Control = GameScreen.new()
	game.main = self
	game.mode = "classic"
	root.add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	var mask := Game.board.to_mask()
	for i in Game.pieces.size():
		var options := BoardSolver.placements(mask, Game.pieces[i]["cells"])
		if not options.is_empty():
			Game.try_place(i, (options[0] as Dictionary)["origin"])
			break
	await get_tree().process_frame
	await get_tree().process_frame
	game.queue_free()
	await get_tree().process_frame
	print("UITEST OK")
	get_tree().quit(0)


func _run_autotest() -> void:
	print("AUTOTEST start")
	Game.new_game(424242, "classic")
	var moves := 0
	var guards := 0
	while moves < 400 and guards < 4000:
		guards += 1
		if Game.is_over():
			if Game.rescue():
				continue
			break
		var placed := false
		var mask := Game.board.to_mask()
		for i in Game.pieces.size():
			if bool(Game.pieces[i].get("used", false)):
				continue
			var options := BoardSolver.placements(mask, Game.pieces[i]["cells"])
			if options.is_empty():
				continue
			var option: Dictionary = options[0]
			var result: Dictionary = Game.try_place(i, option["origin"])
			if bool(result.get("ok", false)):
				moves += 1
				placed = true
				break
		if not placed:
			break
	var score_before := Game.score
	var snapshot := Game.to_dict()
	Game.new_game(999, "classic")
	Game.from_dict(snapshot)
	if Game.score != score_before:
		print("AUTOTEST FAIL: restore mismatch %d != %d" % [Game.score, score_before])
	print("AUTOTEST moves=%d score=%d sets=%d over=%s restore=%s" % [
		moves, Game.score, Game.sets_used, str(Game.is_over()), str(Game.score == score_before)])
	print("AUTOTEST OK" if Game.score == score_before else "AUTOTEST ERROR")
	get_tree().quit(0)


func _apply_display() -> void:
	var fps := int(Save.get_setting("fps_limit", 60))
	if fps <= 0:
		Engine.max_fps = 0
	else:
		Engine.max_fps = fps
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)


func _on_viewport_resized() -> void:
	if current != null and current.has_method("relayout"):
		current.call("relayout")


func show_screen(screen: Control, with_fade: bool = true) -> void:
	if _busy:
		return
	_busy = true
	if with_fade:
		_fade.color = Color(0, 0, 0, 0)
		_fade.mouse_filter = Control.MOUSE_FILTER_STOP
		var tween := create_tween()
		tween.tween_property(_fade, "color", Color(0, 0, 0, 1), 0.16)
		await tween.finished
	if current != null:
		current.queue_free()
		current = null
	screen.main = self
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(screen)
	current = screen
	_busy = false
	if with_fade:
		var out := create_tween()
		out.tween_property(_fade, "color", Color(0, 0, 0, 0), 0.20)
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		_fade.color = Color(0, 0, 0, 0)
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_menu() -> void:
	var screen := MainMenuScreen.new()
	show_screen(screen)


func show_game(mode: String, context: Dictionary = {}) -> void:
	var screen := GameScreen.new()
	screen.mode = mode
	screen.context = context
	show_screen(screen, false)


func show_settings() -> void:
	var screen := SettingsScreen.new()
	show_screen(screen)


func show_stats() -> void:
	var screen := StatsScreen.new()
	show_screen(screen)


func show_themes() -> void:
	var screen := ThemesScreen.new()
	show_screen(screen)


func show_adventure() -> void:
	var screen := AdventureScreen.new()
	show_screen(screen)


func show_daily() -> void:
	var screen := DailyScreen.new()
	show_screen(screen)


func show_events() -> void:
	var screen := EventsScreen.new()
	show_screen(screen)


func toast(message: String) -> void:
	var label := UIKit.outlined_label(message, 24, ThemeMgr.color("text"),
		ThemeMgr.color("bg_bottom"), 6)
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	label.position = Vector2(get_viewport().get_visible_rect().size.x * 0.5 - 140,
		get_viewport().get_visible_rect().size.y - 190)
	label.size = Vector2(280, 48)
	label.modulate = Color(1, 1, 1, 0)
	add_child(label)
	var tween := create_tween()
	tween.tween_property(label, "modulate", Color(1, 1, 1, 1), 0.15)
	tween.tween_interval(1.4)
	tween.tween_property(label, "modulate", Color(1, 1, 1, 0), 0.3)
	tween.tween_callback(label.queue_free)


func quit_to_menu_safe() -> void:
	if Game.state == Game.State.PLAYING:
		Game.end_session()
	show_menu()
