extends Node
## Global mission, story, and dialogue state machine for ರಾಕೇಶ್ – ನಮ್ಮೂರಿನ ಪಯಣ

signal state_changed()
signal dialogue_requested(speaker: String, lines: Array, on_done: Callable)
signal toast_requested(msg: String)
signal victory_reached()

# Mission progression flags (5 connected missions across Siddanahalli & Puravara)
var current_mission_idx := 0
var flags: Dictionary = {
	"met_shivanna": false,
	"met_manjanna": false,
	"talked_thimmanna": false,
	"picked_sports_kit": false,
	"reached_puravara": false,
	"met_karthik": false,
	"met_kavya": false,
	"banner_placed": false,
	"celebration_started": false,
}

# Active waypoint world coordinate (for HUD compass distance & in-game Kannada map!)
var waypoint_pos := Vector3(-310.0, 0.0, 18.0)
var waypoint_label := "ಶಿವಣ್ಣ (ಸಿದ್ದನಹಳ್ಳಿ)"

func reset_new_game() -> void:
	current_mission_idx = 0
	for k in flags.keys():
		flags[k] = false
	_recompute_progress()
	state_changed.emit()

func load_from_dict(d: Dictionary) -> void:
	current_mission_idx = int(d.get("mission_idx", 0))
	var saved_flags: Dictionary = d.get("flags", {})
	for k in saved_flags.keys():
		flags[k] = bool(saved_flags[k])
	_recompute_progress()
	state_changed.emit()

func to_save_dict(player_pos: Vector3) -> Dictionary:
	return {
		"mission_idx": current_mission_idx,
		"flags": flags.duplicate(true),
		"player_x": player_pos.x,
		"player_y": player_pos.y,
		"player_z": player_pos.z,
		"time_of_day": SaveManager.settings.get("time_of_day", 0),
	}

func set_flag(flag_name: String, val: bool = true) -> void:
	flags[flag_name] = val
	_recompute_progress()
	state_changed.emit()

func get_current_mission() -> Dictionary:
	return I18n.get_mission(min(current_mission_idx, 4))

func get_current_objective_text() -> String:
	match current_mission_idx:
		0:
			if not flags["met_shivanna"]: return I18n.t("missions")[0] if false else str(I18n.get_mission(0).get("objectives", [""])[0])
			return str(I18n.get_mission(0).get("objectives", ["", ""])[1])
		1:
			if not flags["talked_thimmanna"]: return str(I18n.get_mission(1).get("objectives", [""])[0])
			return str(I18n.get_mission(1).get("objectives", ["", ""])[1])
		2:
			return str(I18n.get_mission(2).get("objectives", [""])[0])
		3:
			if not flags["met_karthik"]: return str(I18n.get_mission(3).get("objectives", [""])[0])
			return str(I18n.get_mission(3).get("objectives", ["", ""])[1])
		4:
			if not flags["banner_placed"]: return str(I18n.get_mission(4).get("objectives", [""])[0])
			return str(I18n.get_mission(4).get("objectives", ["", ""])[1])
	return ""

func _recompute_progress() -> void:
	if flags["met_shivanna"] and flags["met_manjanna"] and current_mission_idx < 1:
		current_mission_idx = 1
	if flags["talked_thimmanna"] and flags["picked_sports_kit"] and current_mission_idx < 2:
		current_mission_idx = 2
	if flags["reached_puravara"] and current_mission_idx < 3:
		current_mission_idx = 3
	if flags["met_karthik"] and flags["met_kavya"] and current_mission_idx < 4:
		current_mission_idx = 4

	# Update Kannada GPS waypoint coordinates matching Siddanahalli (-324, 11) -> Puravara (+348, -28)
	match current_mission_idx:
		0:
			if not flags["met_shivanna"]:
				waypoint_pos = Vector3(-310, 0, 22); waypoint_label = "ಶಿವಣ್ಣ – ಸಿದ್ದನಹಳ್ಳಿ"
			else:
				waypoint_pos = Vector3(-280, 0, -6); waypoint_label = "ಮಂಜಣ್ಣ – ಕಿರಾಣಿ ಅಂಗಡಿ"
		1:
			if not flags["talked_thimmanna"]:
				waypoint_pos = Vector3(-232, 0, 44); waypoint_label = "ತಿಮ್ಮಣ್ಣ – ರಾಗಿ ಹೊಲ"
			else:
				waypoint_pos = Vector3(-262, 0, 14); waypoint_label = "ಕ್ರೀಡಾ ಸಾಮಗ್ರಿ ಚೀಲ"
		2:
			waypoint_pos = Vector3(260, 0, -24); waypoint_label = "ಪುರವರ ಪ್ರವೇಶ ದ್ವಾರ"
		3:
			if not flags["met_karthik"]:
				waypoint_pos = Vector3(315, 0, -18); waypoint_label = "ಕಾರ್ತಿಕ್ – ಪುರವರ"
			else:
				waypoint_pos = Vector3(346, 0, 16); waypoint_label = "ಕಾವ್ಯ – ಪುರವರ"
		4:
			if not flags["banner_placed"]:
				waypoint_pos = Vector3(0, 0, 38); waypoint_label = "ಕ್ರೀಡಾ ಮೈದಾನ"
			else:
				waypoint_pos = Vector3(-310, 0, 22); waypoint_label = "ಶಿವಣ್ಣ – ಕ್ರೀಡಾಕೂಟ ಚಾಲನೆ"

	if flags["celebration_started"]:
		victory_reached.emit()
