class_name Background
extends Control
## Ambient backdrop: vertical gradient, a soft top glow and a few slowly
## drifting blocks. Fully procedural and cheap on the GPU.

var reduced: bool = false

var _floats: Array[Dictionary] = []
var _time: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_generate()
	set_process(true)


func _generate() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77123
	_floats.clear()
	for i in 14:
		_floats.append({
			"x": rng.randf(),
			"y": rng.randf(),
			"size": rng.randf_range(0.06, 0.15),
			"rot": rng.randf_range(-PI, PI),
			"spin": rng.randf_range(-0.25, 0.25),
			"speed": rng.randf_range(0.004, 0.018),
			"phase": rng.randf_range(0.0, TAU),
			"color": rng.randi_range(0, 7),
			"alpha": rng.randf_range(0.04, 0.10)
		})


func _process(delta: float) -> void:
	if reduced:
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	var p := ThemeMgr.palette
	var top: Color = p.get("bg_top", Color(0.03, 0.06, 0.15))
	var bottom: Color = p.get("bg_bottom", Color(0.01, 0.02, 0.05))
	var steps := 26
	var band := size.y / float(steps)
	for i in steps:
		var k := float(i) / float(steps - 1)
		var color := top.lerp(bottom, k)
		draw_rect(Rect2(0.0, band * float(i), size.x, band + 1.0), color)
	var glow: Color = p.get("accent", Color.CYAN)
	draw_texture_rect(BlockAtlas.glow_texture(),
		Rect2(size.x * 0.5 - size.x * 0.9, -size.y * 0.35, size.x * 1.8, size.y * 0.9),
		false, Color(glow, 0.055))
	var tex := BlockAtlas.block_texture()
	for f in _floats:
		var base_size: float = float(f["size"]) * size.x
		var bob := sin(_time * float(f["speed"]) * 10.0 + float(f["phase"])) * size.y * 0.02
		var pos := Vector2(float(f["x"]) * size.x, float(f["y"]) * size.y + bob)
		var angle := float(f["rot"]) + _time * float(f["spin"]) * 0.15
		draw_set_transform(pos, angle, Vector2.ONE)
		var rect := Rect2(-base_size * 0.5, -base_size * 0.5, base_size, base_size)
		draw_texture_rect_region(tex, rect, BlockAtlas.region(int(f["color"])),
			Color(1, 1, 1, float(f["alpha"])))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
