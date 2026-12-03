extends Node
## Theme palettes. Each theme redefines background, board, UI accents and
## the eight block colors. Block texture atlas is rebuilt on apply().

const ORDER := [
	"classic_blue", "midnight", "neon", "aurora", "rainbow",
	"candy", "crystal", "amoled", "minimal"
]

var current_id: String = "classic_blue"
var palette: Dictionary = {}

const THEMES := {
	"classic_blue": {
		"bg_top": Color(0.035, 0.098, 0.220),
		"bg_bottom": Color(0.012, 0.039, 0.102),
		"board": Color(0.043, 0.129, 0.278),
		"board_edge": Color(0.098, 0.235, 0.435),
		"cell": Color(0.082, 0.196, 0.360),
		"text": Color(0.960, 0.976, 1.0),
		"dim": Color(0.560, 0.650, 0.780),
		"accent": Color(0.310, 0.765, 0.969),
		"gold": Color(1.0, 0.788, 0.302),
		"danger": Color(1.0, 0.361, 0.424),
		"shadow": Color(0, 0, 0, 0.35),
		"blocks": [
			Color(0.290, 0.620, 1.0), Color(0.200, 0.878, 0.878),
			Color(0.294, 0.878, 0.478), Color(1.0, 0.851, 0.239),
			Color(1.0, 0.604, 0.235), Color(1.0, 0.361, 0.424),
			Color(0.706, 0.471, 1.0), Color(1.0, 0.435, 0.847)
		]
	},
	"midnight": {
		"bg_top": Color(0.015, 0.020, 0.070),
		"bg_bottom": Color(0.004, 0.006, 0.024),
		"board": Color(0.035, 0.043, 0.110),
		"board_edge": Color(0.129, 0.153, 0.310),
		"cell": Color(0.063, 0.075, 0.169),
		"text": Color(0.910, 0.925, 0.988),
		"dim": Color(0.470, 0.500, 0.630),
		"accent": Color(0.486, 0.620, 1.0),
		"gold": Color(0.980, 0.780, 0.360),
		"danger": Color(0.960, 0.360, 0.440),
		"shadow": Color(0, 0, 0, 0.45),
		"blocks": [
			Color(0.400, 0.478, 0.918), Color(0.290, 0.706, 0.855),
			Color(0.353, 0.741, 0.549), Color(0.878, 0.780, 0.337),
			Color(0.878, 0.557, 0.310), Color(0.855, 0.392, 0.478),
			Color(0.616, 0.435, 0.918), Color(0.855, 0.435, 0.749)
		]
	},
	"neon": {
		"bg_top": Color(0.043, 0.008, 0.094),
		"bg_bottom": Color(0.008, 0.004, 0.031),
		"board": Color(0.078, 0.020, 0.157),
		"board_edge": Color(0.400, 0.086, 0.560),
		"cell": Color(0.130, 0.035, 0.243),
		"text": Color(0.980, 0.960, 1.0),
		"dim": Color(0.600, 0.480, 0.700),
		"accent": Color(1.0, 0.184, 0.816),
		"gold": Color(0.941, 0.980, 0.220),
		"danger": Color(1.0, 0.235, 0.400),
		"shadow": Color(0, 0, 0, 0.5),
		"blocks": [
			Color(0.180, 0.760, 1.0), Color(0.180, 1.0, 0.900),
			Color(0.400, 1.0, 0.353), Color(0.980, 1.0, 0.220),
			Color(1.0, 0.580, 0.180), Color(1.0, 0.235, 0.400),
			Color(0.760, 0.280, 1.0), Color(1.0, 0.184, 0.816)
		]
	},
	"aurora": {
		"bg_top": Color(0.020, 0.075, 0.110),
		"bg_bottom": Color(0.008, 0.020, 0.055),
		"board": Color(0.027, 0.098, 0.125),
		"board_edge": Color(0.090, 0.290, 0.290),
		"cell": Color(0.055, 0.160, 0.180),
		"text": Color(0.930, 0.988, 0.976),
		"dim": Color(0.480, 0.650, 0.640),
		"accent": Color(0.360, 0.949, 0.769),
		"gold": Color(1.0, 0.831, 0.400),
		"danger": Color(1.0, 0.420, 0.480),
		"shadow": Color(0, 0, 0, 0.4),
		"blocks": [
			Color(0.290, 0.851, 0.878), Color(0.360, 0.949, 0.769),
			Color(0.482, 0.898, 0.518), Color(0.941, 0.910, 0.392),
			Color(0.980, 0.660, 0.380), Color(0.960, 0.451, 0.549),
			Color(0.639, 0.510, 0.988), Color(0.510, 0.780, 1.0)
		]
	},
	"rainbow": {
		"bg_top": Color(0.075, 0.035, 0.130),
		"bg_bottom": Color(0.020, 0.010, 0.045),
		"board": Color(0.110, 0.055, 0.170),
		"board_edge": Color(0.320, 0.190, 0.450),
		"cell": Color(0.180, 0.100, 0.270),
		"text": Color(1.0, 0.980, 1.0),
		"dim": Color(0.640, 0.560, 0.720),
		"accent": Color(1.0, 0.600, 0.300),
		"gold": Color(1.0, 0.870, 0.400),
		"danger": Color(1.0, 0.360, 0.420),
		"shadow": Color(0, 0, 0, 0.42),
		"blocks": [
			Color(1.0, 0.300, 0.330), Color(1.0, 0.560, 0.240),
			Color(1.0, 0.840, 0.260), Color(0.420, 0.870, 0.400),
			Color(0.260, 0.800, 0.900), Color(0.380, 0.520, 1.0),
			Color(0.720, 0.400, 1.0), Color(1.0, 0.400, 0.760)
		]
	},
	"candy": {
		"bg_top": Color(0.180, 0.055, 0.140),
		"bg_bottom": Color(0.060, 0.015, 0.055),
		"board": Color(0.220, 0.080, 0.170),
		"board_edge": Color(0.480, 0.200, 0.330),
		"cell": Color(0.300, 0.130, 0.230),
		"text": Color(1.0, 0.960, 0.980),
		"dim": Color(0.760, 0.580, 0.680),
		"accent": Color(1.0, 0.560, 0.760),
		"gold": Color(1.0, 0.850, 0.520),
		"danger": Color(1.0, 0.330, 0.400),
		"shadow": Color(0, 0, 0, 0.40),
		"blocks": [
			Color(1.0, 0.470, 0.620), Color(1.0, 0.680, 0.780),
			Color(0.680, 0.940, 0.760), Color(1.0, 0.900, 0.560),
			Color(1.0, 0.720, 0.480), Color(0.980, 0.400, 0.520),
			Color(0.760, 0.640, 1.0), Color(1.0, 0.760, 0.920)
		]
	},
	"crystal": {
		"bg_top": Color(0.055, 0.090, 0.150),
		"bg_bottom": Color(0.015, 0.030, 0.060),
		"board": Color(0.075, 0.125, 0.200),
		"board_edge": Color(0.200, 0.320, 0.460),
		"cell": Color(0.130, 0.200, 0.290),
		"text": Color(0.950, 0.985, 1.0),
		"dim": Color(0.560, 0.660, 0.760),
		"accent": Color(0.620, 0.880, 1.0),
		"gold": Color(0.960, 0.870, 0.620),
		"danger": Color(1.0, 0.420, 0.480),
		"shadow": Color(0.02, 0.05, 0.10, 0.45),
		"blocks": [
			Color(0.540, 0.760, 0.960), Color(0.560, 0.900, 0.940),
			Color(0.600, 0.900, 0.820), Color(0.980, 0.940, 0.700),
			Color(0.960, 0.800, 0.620), Color(0.960, 0.620, 0.680),
			Color(0.720, 0.680, 0.980), Color(0.860, 0.760, 0.980)
		]
	},
	"amoled": {
		"bg_top": Color(0, 0, 0),
		"bg_bottom": Color(0, 0, 0),
		"board": Color(0.020, 0.020, 0.020),
		"board_edge": Color(0.120, 0.120, 0.120),
		"cell": Color(0.055, 0.055, 0.055),
		"text": Color(1, 1, 1),
		"dim": Color(0.520, 0.520, 0.520),
		"accent": Color(0.224, 1.0, 0.533),
		"gold": Color(1.0, 0.820, 0.320),
		"danger": Color(1.0, 0.320, 0.380),
		"shadow": Color(0, 0, 0, 0.6),
		"blocks": [
			Color(0.180, 0.700, 1.0), Color(0.180, 1.0, 0.760),
			Color(0.224, 1.0, 0.533), Color(1.0, 0.900, 0.250),
			Color(1.0, 0.600, 0.200), Color(1.0, 0.300, 0.350),
			Color(0.700, 0.400, 1.0), Color(1.0, 0.400, 0.800)
		]
	},
	"minimal": {
		"bg_top": Color(0.105, 0.110, 0.120),
		"bg_bottom": Color(0.055, 0.058, 0.065),
		"board": Color(0.135, 0.140, 0.150),
		"board_edge": Color(0.240, 0.250, 0.265),
		"cell": Color(0.190, 0.196, 0.210),
		"text": Color(0.960, 0.965, 0.975),
		"dim": Color(0.590, 0.605, 0.630),
		"accent": Color(0.850, 0.870, 0.900),
		"gold": Color(0.980, 0.860, 0.540),
		"danger": Color(0.940, 0.420, 0.440),
		"shadow": Color(0, 0, 0, 0.35),
		"blocks": [
			Color(0.560, 0.600, 0.680), Color(0.500, 0.660, 0.700),
			Color(0.540, 0.680, 0.580), Color(0.800, 0.770, 0.560),
			Color(0.800, 0.650, 0.540), Color(0.780, 0.540, 0.560),
			Color(0.660, 0.600, 0.780), Color(0.760, 0.600, 0.720)
		]
	}
}


func _ready() -> void:
	apply(current_id)


func apply(id: String) -> void:
	if not THEMES.has(id):
		id = "classic_blue"
	current_id = id
	palette = (THEMES[id] as Dictionary).duplicate(true)
	BlockAtlas.build(palette["blocks"], palette["cell"], palette["board_edge"])


func color(key: String, fallback: Color = Color.WHITE) -> Color:
	return palette.get(key, fallback)


func palette_of(id: String) -> Dictionary:
	var entry: Dictionary = THEMES.get(id, THEMES["classic_blue"])
	return entry.duplicate(true)


func theme_order() -> Array[String]:
	var out: Array[String] = []
	for id in ORDER:
		out.append(id)
	return out


func block_color(index: int) -> Color:
	var blocks: Array = palette.get("blocks", [])
	if blocks.is_empty():
		return Color.WHITE
	return blocks[index % blocks.size()]


func display_name(id: String) -> String:
	return Loc.t("theme_" + id)


func unlocked_ids() -> Array[String]:
	var out: Array[String] = []
	for id in ORDER:
		if Save.is_theme_unlocked(id):
			out.append(id)
	if out.is_empty():
		out.append("classic_blue")
	return out
