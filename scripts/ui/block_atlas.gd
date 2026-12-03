class_name BlockAtlas
extends RefCounted
## Procedurally paints the block sprites and the empty-cell socket at
## startup. No external image assets are required, and every theme gets a
## freshly baked, consistent beveled block set.

const SIZE := 128
const MARGIN := 5.0
const RADIUS := 26.0

static var _atlas: ImageTexture
static var _slot: ImageTexture
static var _glow: ImageTexture
static var _colors: Array = []


static func build(colors: Array, cell_color: Color, edge_color: Color) -> void:
	_colors = colors.duplicate()
	var count := maxi(colors.size(), 1)
	var image := Image.create(SIZE * count, SIZE, false, Image.FORMAT_RGBA8)
	var shadow := Color(cell_color).darkened(0.55)
	shadow.a = 1.0
	for i in count:
		_paint_block(image, i * SIZE, Color(colors[i % colors.size()]))
	_atlas = ImageTexture.create_from_image(image)
	_slot = ImageTexture.create_from_image(_paint_slot(cell_color, edge_color))
	_glow = ImageTexture.create_from_image(_paint_glow())


static func block_texture() -> Texture2D:
	if _atlas == null:
		build([Color.WHITE], Color(0.1, 0.2, 0.3), Color(0.3, 0.4, 0.5))
	return _atlas


static func slot_texture() -> Texture2D:
	if _slot == null:
		build([Color.WHITE], Color(0.1, 0.2, 0.3), Color(0.3, 0.4, 0.5))
	return _slot


static func glow_texture() -> Texture2D:
	if _glow == null:
		build([Color.WHITE], Color(0.1, 0.2, 0.3), Color(0.3, 0.4, 0.5))
	return _glow


static func region(index: int) -> Rect2:
	var count := maxi(_colors.size(), 1)
	return Rect2(float((index % count) * SIZE), 0.0, float(SIZE), float(SIZE))


static func uv_region(index: int) -> Rect2:
	var count := maxi(_colors.size(), 1)
	return Rect2(float(index % count) / float(count), 0.0, 1.0 / float(count), 1.0)


static func _sdf(px: float, py: float, cx: float, cy: float, hw: float, hh: float, r: float) -> float:
	var qx := absf(px - cx) - (hw - r)
	var qy := absf(py - cy) - (hh - r)
	var ax := maxf(qx, 0.0)
	var ay := maxf(qy, 0.0)
	return sqrt(ax * ax + ay * ay) + minf(maxf(qx, qy), 0.0) - r


static func _paint_block(image: Image, offset_x: int, base: Color) -> void:
	var half := SIZE * 0.5
	var hw := half - MARGIN
	var light := base.lightened(0.42)
	var dark := base.darkened(0.34)
	var inner := Color(base).darkened(0.06)
	var white := Color(1, 1, 1)
	var black := Color(0, 0, 0)
	for y in SIZE:
		for x in SIZE:
			var px := float(x) + 0.5
			var py := float(y) + 0.5
			var outside := _sdf(px, py, half, half, hw, hw, RADIUS)
			if outside > 0.9:
				continue
			var alpha := clampf(0.5 - outside, 0.0, 1.0)
			var t := (py - MARGIN) / float(SIZE - 2 * int(MARGIN))
			var color := base.lerp(light, (1.0 - t) * 0.34)
			color = color.lerp(dark, t * 0.28)
			var rim := clampf(-outside / (SIZE * 0.085), 0.0, 1.0)
			var rim_inv := 1.0 - rim
			if py < half:
				color = color.lerp(white, rim_inv * 0.16)
			else:
				color = color.lerp(black, rim_inv * 0.14)
			var inner_d := _sdf(px, py, half, half, hw * 0.70, hw * 0.70, RADIUS * 0.58)
			if inner_d < 0.0:
				var face := clampf(-inner_d / (SIZE * 0.10), 0.0, 1.0)
				color = color.lerp(inner, face * 0.5)
			var spec := _sdf(px, py, half - hw * 0.26, half - hw * 0.46, hw * 0.36, hw * 0.15, hw * 0.14)
			if spec < 0.0:
				color = color.lerp(white, 0.16)
			color.a = alpha
			image.set_pixel(offset_x + x, y, color)


static func _paint_slot(cell_color: Color, edge_color: Color) -> Image:
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var half := SIZE * 0.5
	var hw := half - 6.0
	var base := cell_color
	var top := cell_color.lightened(0.16)
	var bottom := cell_color.darkened(0.22)
	for y in SIZE:
		for x in SIZE:
			var px := float(x) + 0.5
			var py := float(y) + 0.5
			var outside := _sdf(px, py, half, half, hw, hw, 18.0)
			if outside > 0.9:
				continue
			var alpha := clampf(0.5 - outside, 0.0, 1.0)
			var t := (py - 6.0) / float(SIZE - 12)
			var color := top.lerp(bottom, t)
			var rim := clampf(-outside / 6.0, 0.0, 1.0)
			if py < half:
				color = color.lerp(Color(1, 1, 1, 1), (1.0 - rim) * 0.06)
			var border := _sdf(px, py, half, half, hw - 2.0, hw - 2.0, 16.0)
			if border > -1.5:
				color = color.lerp(edge_color, 0.35)
			color.a = alpha
			image.set_pixel(x, y, color)
	return image


static func _paint_glow() -> Image:
	var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var half := SIZE * 0.5
	for y in SIZE:
		for x in SIZE:
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a
			image.set_pixel(x, y, Color(1, 1, 1, a))
	return image
