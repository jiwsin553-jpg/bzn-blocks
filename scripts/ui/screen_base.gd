class_name ScreenBase
extends Control
## Common scaffold: animated background, safe-area aware content column.
## Subclasses implement build() only.

var main: Node
var content: VBoxContainer
var background: Background

var _margin: MarginContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background = Background.new()
	background.reduced = bool(Save.get_setting("reduce_motion", false))
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_margin = MarginContainer.new()
	add_child(_margin)
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UIKit.apply_safe_area(_margin)

	content = UIKit.vbox(12)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_margin.add_child(content)
	build()


func build() -> void:
	pass


func add_header(title: String, back_action: Callable = Callable()) -> void:
	var row := UIKit.hbox(12)
	if back_action.is_valid():
		var back := UIKit.make_button("<", ThemeMgr.color("cell"), ThemeMgr.color("text"), 28, 48.0, 14)
		back.custom_minimum_size = Vector2(64, 48)
		back.pressed.connect(back_action)
		row.add_child(back)
	var label := UIKit.make_label(title, 32, ThemeMgr.color("text"), HORIZONTAL_ALIGNMENT_LEFT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	content.add_child(row)


func add_title(title: String, subtitle: String = "") -> void:
	var label := UIKit.outlined_label(title, 40, ThemeMgr.color("text"),
		ThemeMgr.color("bg_bottom"), 8, HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(label)
	if not subtitle.is_empty():
		content.add_child(UIKit.make_label(subtitle, 20, ThemeMgr.color("dim"),
			HORIZONTAL_ALIGNMENT_CENTER))
