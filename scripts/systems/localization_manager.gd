extends Node
## Lightweight localization. Dictionaries are plain JSON so new
## languages only require a new file in res://data/localization/.

const LANG_DIR := "res://data/localization/"
const LANGUAGES := ["pt_BR", "en"]

var language: String = "pt_BR"
var _table: Dictionary = {}
var _fallback: Dictionary = {}


func _ready() -> void:
	set_language(language)


func available_languages() -> Array[String]:
	var out: Array[String] = []
	for code in LANGUAGES:
		out.append(code)
	return out


func set_language(code: String) -> void:
	if not LANGUAGES.has(code):
		code = "en"
	language = code
	_table = _load_table(code)
	_fallback = _load_table("en")


func _load_table(code: String) -> Dictionary:
	var path := LANG_DIR + code + ".json"
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		return parsed
	return {}


func t(key: String) -> String:
	if _table.has(key):
		return str(_table[key])
	if _fallback.has(key):
		return str(_fallback[key])
	return key


func tf(key: String, args: Array) -> String:
	return t(key) % args


func format_number(value: int) -> String:
	var separator := "." if language == "pt_BR" else ","
	var digits := absi(value)
	var text := str(digits)
	var out := ""
	var counter := 0
	for i in range(text.length() - 1, -1, -1):
		out = text[i] + out
		counter += 1
		if counter % 3 == 0 and i > 0:
			out = separator + out
	return ("-" if value < 0 else "") + out


func format_time(seconds: int) -> String:
	var hours := seconds / 3600
	var minutes := (seconds % 3600) / 60
	if hours > 0:
		return "%dh %02dm" % [hours, minutes]
	return "%dm" % minutes
