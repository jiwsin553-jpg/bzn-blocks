class_name UIKit
extends RefCounted
## Shared visual language: rounded panels, chunky 3D-ish buttons, labels.
## Every screen builds itself from these primitives so the app feels
## consistent without a pile of .tscn files.


static func style(bg: Color, radius: int = 22, border_width: int = 0,
		border_color: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.set_corner_radius_all(radius)
	box.border_width_left = border_width
	box.border_width_right = border_width
	box.border_width_top = border_width
	box.border_width_bottom = border_width
	box.border_color = border_color
	box.content_margin_left = 18
	box.content_margin_right = 18
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	box.anti_aliasing = true
	return box


static func make_panel(bg: Color, radius: int = 28, border_width: int = 0,
		border_color: Color = Color.TRANSPARENT) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style(bg, radius, border_width, border_color))
	return panel


static func make_button(text: String, bg: Color, fg: Color, font_size: int = 30,
		height: float = 68.0, radius: int = 20) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, height)
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", fg)
	button.add_theme_color_override("font_hover_color", fg)
	button.add_theme_color_override("font_pressed_color", fg)
	button.add_theme_color_override("font_focus_color", fg)
	button.add_theme_color_override("font_disabled_color", Color(fg, 0.4))
	var normal := style(bg, radius)
	normal.border_width_bottom = 5
	normal.border_width_top = 1
	normal.border_width_left = 1
	normal.border_width_right = 1
	normal.border_color = bg.darkened(0.4)
	normal.shadow_color = Color(0, 0, 0, 0.22)
	normal.shadow_size = 8
	normal.shadow_offset = Vector2(0, 4)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg.lightened(0.08)
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg.darkened(0.12)
	pressed.border_width_bottom = 2
	pressed.shadow_size = 3
	pressed.shadow_offset = Vector2(0, 1)
	button.add_theme_stylebox_override("pressed", pressed)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = bg.darkened(0.35)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return button


static func make_label(text: String, font_size: int, color: Color,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


static func outlined_label(text: String, font_size: int, color: Color,
		outline: Color, width: int = 6,
		align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label := make_label(text, font_size, color, align)
	label.add_theme_color_override("font_outline_color", outline)
	label.add_theme_constant_override("outline_size", width)
	return label


static func make_toggle_row(text: String, value: bool, on_changed: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var label := make_label(text, 26, ThemeMgr.color("text"))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var check := CheckButton.new()
	check.button_pressed = value
	check.custom_minimum_size = Vector2(64, 52)
	check.toggled.connect(on_changed)
	row.add_child(check)
	return row


static func spacer(height: float) -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2(0, height)
	return node


static func hspacer() -> Control:
	var node := Control.new()
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node


static func vbox(separation: int = 12) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box


static func hbox(separation: int = 12) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box


static func safe_insets(viewport_size: Vector2) -> Dictionary:
	var result := {"top": 0.0, "bottom": 0.0, "left": 0.0, "right": 0.0}
	if OS.get_name() == "iOS" or OS.get_name() == "Android":
		var screen := DisplayServer.window_get_size()
		if screen.x <= 0 or screen.y <= 0:
			return result
		var safe := DisplayServer.get_display_safe_area()
		if safe.size.x <= 0 or safe.size.y <= 0:
			return result
		var sx := viewport_size.x / float(screen.x)
		var sy := viewport_size.y / float(screen.y)
		result["left"] = maxf(0.0, float(safe.position.x) * sx)
		result["top"] = maxf(0.0, float(safe.position.y) * sy)
		result["right"] = maxf(0.0, float(screen.x - safe.position.x - safe.size.x) * sx)
		result["bottom"] = maxf(0.0, float(screen.y - safe.position.y - safe.size.y) * sy)
		result["top"] = maxf(float(result["top"]), 12.0)
		result["bottom"] = maxf(float(result["bottom"]), 12.0)
	return result


static func apply_safe_area(container: MarginContainer) -> void:
	var insets := safe_insets(container.get_viewport_rect().size)
	container.add_theme_constant_override("margin_left", int(insets["left"]) + 18)
	container.add_theme_constant_override("margin_right", int(insets["right"]) + 18)
	container.add_theme_constant_override("margin_top", int(insets["top"]) + 18)
	container.add_theme_constant_override("margin_bottom", int(insets["bottom"]) + 18)


static func fade_in(node: Control, duration: float = 0.24) -> void:
	node.modulate = Color(1, 1, 1, 0)
	var tween := node.create_tween()
	tween.tween_property(node, "modulate", Color(1, 1, 1, 1), duration)


static func pop(node: Control, from_scale: float = 0.86) -> void:
	node.pivot_offset = node.size * 0.5
	node.scale = Vector2.ONE * from_scale
	node.modulate = Color(1, 1, 1, 0)
	var tween := node.create_tween().set_parallel(true)
	tween.tween_property(node, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "modulate", Color(1, 1, 1, 1), 0.18)
