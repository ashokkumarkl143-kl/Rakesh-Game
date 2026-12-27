extends Node
## Persistent Save / Load & Settings Manager (user://rakesh_save.json)

const SAVE_PATH := "user://rakesh_save.json"
const SETTINGS_PATH := "user://rakesh_settings.json"

var settings: Dictionary = {
	"graphics_quality": 2, # 0=Low, 1=Medium, 2=High
	"master_volume": 0.80,
	"ambience_volume": 0.70,
	"mouse_sensitivity": 0.0028,
	"time_of_day": 0, # 0=Morning, 1=Noon, 2=Evening, 3=Night
}

signal settings_changed(new_settings: Dictionary)

func _ready() -> void:
	load_settings()

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_game(state: Dictionary) -> bool:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify(state, "\t"))
	f.close()
	return true

func load_game() -> Dictionary:
	if not has_save():
		return {}
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}

func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings, "\t"))
		f.close()
	settings_changed.emit(settings)

func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if not f:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		for k in parsed.keys():
			settings[k] = parsed[k]
