extends Node
## Kannada Unicode Localization Autoload (loads res://localization/kannada/strings_kn.json)

var data: Dictionary = {}
var font_regular: FontFile
var font_medium: FontFile
var font_bold: FontFile

func _ready() -> void:
	font_regular = load("res://assets/fonts/NotoSansKannada-Regular.ttf")
	font_medium = load("res://assets/fonts/NotoSansKannada-Medium.ttf")
	font_bold = load("res://assets/fonts/NotoSansKannada-Bold.ttf")
	# Attach SIL-OFL Latin fallback so key caps (WASD, Shift, Space, E, M, ESC) render cleanly on Web/HTML5 without OS system fonts
	var latin_reg: FontFile = load("res://assets/fonts/NotoSans-Regular.ttf")
	var latin_bold: FontFile = load("res://assets/fonts/NotoSans-Bold.ttf")
	if font_regular and latin_reg:
		font_regular.fallbacks = [latin_reg]
	if font_medium and latin_reg:
		font_medium.fallbacks = [latin_reg]
	if font_bold and latin_bold:
		font_bold.fallbacks = [latin_bold]
	elif font_bold and latin_reg:
		font_bold.fallbacks = [latin_reg]
	var f := FileAccess.open("res://localization/kannada/strings_kn.json", FileAccess.READ)
	if f:
		var parsed = JSON.parse_string(f.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			data = parsed
		f.close()

func t(path: String, fallback: String = "") -> String:
	var parts := path.split(".")
	var cur = data
	for p in parts:
		if typeof(cur) == TYPE_DICTIONARY and cur.has(p):
			cur = cur[p]
		else:
			return fallback
	return str(cur)

func get_mission(idx: int) -> Dictionary:
	var ms: Array = data.get("missions", [])
	if idx >= 0 and idx < ms.size():
		return ms[idx]
	return {}

func get_npc(npc_id: String) -> Dictionary:
	var npcs: Dictionary = data.get("npcs", {})
	return npcs.get(npc_id, {})

func make_font_theme() -> Theme:
	var th := Theme.new()
	if font_regular:
		th.default_font = font_regular
		th.default_font_size = 18
	return th
