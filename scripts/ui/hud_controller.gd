extends CanvasLayer
## Complete Kannada In-Game HUD, Dialogue Box, Interactive Village Map, Pause Menu, Settings & Victory Screen.

var player_ref: Node3D = null
var lbl_village: Label
var lbl_mission_title: Label
var lbl_objective: Label
var lbl_distance: Label
var lbl_prompt: Label
var stamina_bar: ProgressBar
var toast_panel: PanelContainer
var lbl_toast: Label
var toast_timer := 0.0

var dlg_panel: PanelContainer
var lbl_speaker: Label
var lbl_dlg_text: Label
var dlg_lines: Array = []
var dlg_idx := 0
var dlg_done: Callable

var pause_panel: PanelContainer
var map_panel: PanelContainer
var map_canvas: Control
var victory_panel: PanelContainer
var is_paused := false
var is_map_open := false
var is_dlg_open := false

signal time_of_day_changed(tod: int)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.theme = I18n.make_font_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# 1. Top-Left: Village badge & Mission Card (Kannada)
	var tl := PanelContainer.new()
	tl.position = Vector2(20, 18)
	tl.custom_minimum_size = Vector2(360, 0)
	tl.add_theme_stylebox_override("panel", _glass_box(Color(0.08, 0.06, 0.05, 0.72), Color(0.92, 0.74, 0.36, 0.75)))
	root.add_child(tl)
	var tlv := VBoxContainer.new(); tlv.add_theme_constant_override("separation", 4); tl.add_child(tlv)
	lbl_village = _mk_lbl(I18n.t("villages.siddanahalli"), 22, true, Color(1.0, 0.88, 0.56))
	tlv.add_child(lbl_village)
	lbl_mission_title = _mk_lbl("", 17, true, Color(0.98, 0.96, 0.92))
	tlv.add_child(lbl_mission_title)
	lbl_objective = _mk_lbl("", 15, false, Color(0.88, 0.86, 0.80))
	lbl_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tlv.add_child(lbl_objective)
	lbl_distance = _mk_lbl("", 14, false, Color(0.95, 0.78, 0.38))
	tlv.add_child(lbl_distance)

	# 2. Top-Right: Compact Controls Hint & Stamina
	var tr := PanelContainer.new()
	tr.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tr.offset_left = -255; tr.offset_right = -20; tr.offset_top = 18; tr.offset_bottom = 86
	tr.add_theme_stylebox_override("panel", _glass_box(Color(0.08, 0.06, 0.05, 0.65), Color(0.7, 0.6, 0.4, 0.4)))
	root.add_child(tr)
	var trv := VBoxContainer.new(); tr.add_child(trv)
	trv.add_child(_mk_lbl(I18n.t("hud.stamina"), 14, true, Color(0.95, 0.92, 0.85)))
	stamina_bar = ProgressBar.new()
	stamina_bar.min_value = 0; stamina_bar.max_value = 100; stamina_bar.value = 100
	stamina_bar.show_percentage = false
	stamina_bar.custom_minimum_size = Vector2(210, 12)
	var st_bg := StyleBoxFlat.new()
	st_bg.bg_color = Color(0.16, 0.14, 0.12, 0.90)
	st_bg.set_corner_radius_all(5)
	var st_fill := StyleBoxFlat.new()
	st_fill.bg_color = Color(0.28, 0.80, 0.42, 0.95)
	st_fill.set_corner_radius_all(5)
	stamina_bar.add_theme_stylebox_override("background", st_bg)
	stamina_bar.add_theme_stylebox_override("fill", st_fill)
	trv.add_child(stamina_bar)

	# 3. Bottom-Center: Controls bar + Interaction Prompt
	lbl_prompt = _mk_lbl("", 21, true, Color(1.0, 0.92, 0.60))
	lbl_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	lbl_prompt.offset_left = -300; lbl_prompt.offset_right = 300
	lbl_prompt.offset_top = -112; lbl_prompt.offset_bottom = -76
	lbl_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_prompt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	lbl_prompt.add_theme_constant_override("outline_size", 6)
	root.add_child(lbl_prompt)

	var hint_bg := PanelContainer.new()
	hint_bg.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint_bg.offset_left = -390; hint_bg.offset_right = 390
	hint_bg.offset_top = -46; hint_bg.offset_bottom = -8
	var hsb := StyleBoxFlat.new()
	hsb.bg_color = Color(0.07, 0.06, 0.05, 0.78)
	hsb.border_color = Color(0.86, 0.70, 0.36, 0.45)
	hsb.set_border_width_all(1); hsb.set_corner_radius_all(8)
	hsb.content_margin_left = 14; hsb.content_margin_right = 14
	hsb.content_margin_top = 4; hsb.content_margin_bottom = 4
	hint_bg.add_theme_stylebox_override("panel", hsb)
	root.add_child(hint_bg)
	var hint := _mk_lbl(I18n.t("hud.controls_hint"), 14, false, Color(0.96, 0.94, 0.88, 0.95))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_bg.add_child(hint)

	# 4. Toast Notification
	toast_panel = PanelContainer.new()
	toast_panel.visible = false
	toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast_panel.offset_left = -280; toast_panel.offset_right = 280; toast_panel.offset_top = 86; toast_panel.offset_bottom = 140
	toast_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.50, 0.14, 0.18, 0.92), Color(0.96, 0.80, 0.42, 0.9)))
	root.add_child(toast_panel)
	lbl_toast = _mk_lbl("", 18, true, Color(1, 0.97, 0.9))
	lbl_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_panel.add_child(lbl_toast)

	# 5. Dialogue Panel
	dlg_panel = PanelContainer.new()
	dlg_panel.visible = false
	dlg_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	dlg_panel.offset_left = -430; dlg_panel.offset_right = 430; dlg_panel.offset_top = -215; dlg_panel.offset_bottom = -52
	dlg_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.07, 0.06, 0.05, 0.92), Color(0.94, 0.76, 0.38, 0.9)))
	root.add_child(dlg_panel)
	var dv := VBoxContainer.new(); dv.add_theme_constant_override("separation", 8); dlg_panel.add_child(dv)
	lbl_speaker = _mk_lbl("", 21, true, Color(1.0, 0.84, 0.45))
	dv.add_child(lbl_speaker)
	lbl_dlg_text = _mk_lbl("", 19, false, Color(0.98, 0.96, 0.92))
	lbl_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(lbl_dlg_text)
	var nxt_hint := _mk_lbl("[E] / [Space] – ಮುಂದೆ", 14, true, Color(0.88, 0.78, 0.56))
	nxt_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dv.add_child(nxt_hint)

	# 6. Kannada Village Map Overlay (M)
	_build_map_panel(root)
	# 7. Kannada Pause Menu (ESC)
	_build_pause_panel(root)
	# 8. Victory Celebration Screen
	_build_victory_panel(root)

	GameState.state_changed.connect(_refresh_mission_ui)
	GameState.dialogue_requested.connect(_open_dialogue)
	GameState.toast_requested.connect(_show_toast)
	GameState.victory_reached.connect(func():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		victory_panel.visible = true
	)
	_refresh_mission_ui()

func bind_player(p: Node3D) -> void:
	player_ref = p
	p.interact_prompt_changed.connect(func(txt): lbl_prompt.text = txt)
	p.village_changed.connect(func(vname): lbl_village.text = vname)
	p.stamina_changed.connect(func(v): stamina_bar.value = v)

func _mk_lbl(txt: String, sz: int, bold: bool, col: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", I18n.font_bold if bold else I18n.font_regular)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l

func _glass_box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg; sb.border_color = border
	sb.set_border_width_all(2); sb.set_corner_radius_all(10)
	sb.set_content_margin_all(14)
	return sb

func _mk_btn(txt: String, primary := false) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(280, 48)
	b.add_theme_font_override("font", I18n.font_bold)
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_stylebox_override("normal", _glass_box(Color(0.52, 0.14, 0.19, 0.94) if primary else Color(0.16, 0.14, 0.12, 0.9), Color(0.92, 0.74, 0.36, 0.85)))
	return b

func _build_map_panel(root: Control) -> void:
	map_panel = PanelContainer.new()
	map_panel.visible = false
	map_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	map_panel.offset_left = -430; map_panel.offset_right = 430; map_panel.offset_top = -265; map_panel.offset_bottom = 265
	map_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.09, 0.08, 0.06, 0.95), Color(0.92, 0.74, 0.38, 0.9)))
	root.add_child(map_panel)
	var vb := VBoxContainer.new(); map_panel.add_child(vb)
	vb.add_child(_mk_lbl(I18n.t("hud.map_title"), 24, true, Color(1.0, 0.88, 0.56)))
	map_canvas = Control.new()
	map_canvas.custom_minimum_size = Vector2(820, 420)
	map_canvas.draw.connect(_draw_map)
	vb.add_child(map_canvas)
	var close_lbl := _mk_lbl(I18n.t("hud.map_close"), 15, false, Color(0.86, 0.82, 0.72))
	close_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(close_lbl)

func _world_to_map(x: float, z: float, sz: Vector2) -> Vector2:
	var u := (x + 480.0) / 960.0
	var v := (z + 240.0) / 480.0
	return Vector2(clampf(u, 0.04, 0.96) * sz.x, clampf(v, 0.06, 0.94) * sz.y)

func _draw_map() -> void:
	var sz := map_canvas.size
	map_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.24, 0.21, 0.14))
	# Green agricultural zones around road
	map_canvas.draw_rect(Rect2(sz * Vector2(0.04, 0.12), sz * Vector2(0.92, 0.28)), Color(0.20, 0.30, 0.16, 0.65))
	map_canvas.draw_rect(Rect2(sz * Vector2(0.04, 0.58), sz * Vector2(0.92, 0.32)), Color(0.22, 0.32, 0.16, 0.65))
	# Village tank
	var tank := _world_to_map(-280, 125, sz)
	map_canvas.draw_circle(tank, 32, Color(0.18, 0.42, 0.60))
	# Connecting road (OSM Siddanahalli -> Puravara)
	var r1 := _world_to_map(-460, 18, sz)
	var r2 := _world_to_map(-324, 11, sz)
	var r3 := _world_to_map(0, -10, sz)
	var r4 := _world_to_map(328, -34, sz)
	var r5 := _world_to_map(460, -28, sz)
	map_canvas.draw_polyline(PackedVector2Array([r1, r2, r3, r4, r5]), Color(0.42, 0.40, 0.38), 11.0)
	# Puravara North-South primary road
	map_canvas.draw_line(_world_to_map(335, -220, sz), _world_to_map(322, 220, sz), Color(0.42, 0.40, 0.38), 11.0)
	# Village circles & Kannada labels
	var sid := _world_to_map(-324, 11, sz)
	var pur := _world_to_map(340, 10, sz)
	var spg := _world_to_map(0, 42, sz)
	map_canvas.draw_circle(sid, 42, Color(0.68, 0.32, 0.22, 0.42))
	map_canvas.draw_circle(pur, 46, Color(0.68, 0.32, 0.22, 0.42))
	map_canvas.draw_rect(Rect2(spg - Vector2(30, 18), Vector2(60, 36)), Color(0.76, 0.60, 0.22, 0.50))
	if I18n.font_bold:
		map_canvas.draw_string(I18n.font_bold, sid + Vector2(-46, -50), I18n.t("villages.siddanahalli"), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.94, 0.78))
		map_canvas.draw_string(I18n.font_bold, pur + Vector2(-28, -54), I18n.t("villages.puravara"), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.94, 0.78))
		map_canvas.draw_string(I18n.font_bold, spg + Vector2(-48, 36), I18n.t("villages.sports_ground"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 0.92, 0.55))
		map_canvas.draw_string(I18n.font_bold, tank + Vector2(-36, 48), I18n.t("villages.water_tank"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.75, 0.90, 1.0))
	# Mission Waypoint Marker
	var wp := _world_to_map(GameState.waypoint_pos.x, GameState.waypoint_pos.z, sz)
	map_canvas.draw_circle(wp, 10, Color(1.0, 0.80, 0.16))
	map_canvas.draw_circle(wp, 5, Color(0.85, 0.15, 0.15))
	# Player Dot
	if player_ref and player_ref.is_inside_tree():
		var pp := _world_to_map(player_ref.global_position.x, player_ref.global_position.z, sz)
		map_canvas.draw_circle(pp, 8, Color(0.25, 0.95, 0.45))
		map_canvas.draw_circle(pp, 4, Color(1, 1, 1))

func _build_pause_panel(root: Control) -> void:
	pause_panel = PanelContainer.new()
	pause_panel.visible = false
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_panel.offset_left = -200; pause_panel.offset_right = 200; pause_panel.offset_top = -185; pause_panel.offset_bottom = 185
	pause_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.08, 0.06, 0.05, 0.94), Color(0.92, 0.74, 0.36, 0.85)))
	root.add_child(pause_panel)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 12); pause_panel.add_child(vb)
	var hdr := _mk_lbl(I18n.t("menu.pause_title"), 26, true, Color(1, 0.92, 0.72))
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hdr)
	var b_res := _mk_btn(I18n.t("menu.resume"), true)
	b_res.pressed.connect(_toggle_pause); vb.add_child(b_res)
	var b_save := _mk_btn(I18n.t("menu.save_game"))
	b_save.pressed.connect(func():
		if player_ref and SaveManager.save_game(GameState.to_save_dict(player_ref.global_position)):
			_show_toast(I18n.t("menu.saved_toast"))
	); vb.add_child(b_save)
	# Quick Time-of-Day Cycle Button (Morning -> Noon -> Evening -> Night!)
	var opt_t := OptionButton.new()
	for k in ["tod_morning", "tod_noon", "tod_evening", "tod_night"]:
		opt_t.add_item(I18n.t("hud.time_label") + ": " + I18n.t("settings." + k))
	opt_t.selected = int(SaveManager.settings.get("time_of_day", 0))
	opt_t.item_selected.connect(func(i):
		SaveManager.settings["time_of_day"] = i
		SaveManager.save_settings()
		time_of_day_changed.emit(i)
	)
	vb.add_child(opt_t)
	var b_mm := _mk_btn(I18n.t("menu.main_menu"))
	b_mm.pressed.connect(func():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main_menu/main_menu.tscn")
	); vb.add_child(b_mm)

func _build_victory_panel(root: Control) -> void:
	victory_panel = PanelContainer.new()
	victory_panel.visible = false
	victory_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	victory_panel.offset_left = -330; victory_panel.offset_right = 330; victory_panel.offset_top = -170; victory_panel.offset_bottom = 170
	victory_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.28, 0.08, 0.11, 0.96), Color(1.0, 0.82, 0.32, 0.95)))
	root.add_child(victory_panel)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 16); victory_panel.add_child(vb)
	var t := _mk_lbl(I18n.t("menu.victory_title"), 30, true, Color(1.0, 0.88, 0.42))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; vb.add_child(t)
	var b := _mk_lbl(I18n.t("menu.victory_body"), 19, false, Color(1, 0.96, 0.9))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; vb.add_child(b)
	var bp := _mk_btn(I18n.t("menu.play_again"), true)
	bp.pressed.connect(func():
		GameState.reset_new_game()
		get_tree().change_scene_to_file("res://scenes/village/world.tscn")
	); vb.add_child(bp)

func _open_dialogue(speaker: String, lines: Array, on_done: Callable) -> void:
	is_dlg_open = true
	dlg_lines = lines
	dlg_idx = 0
	dlg_done = on_done
	lbl_speaker.text = speaker
	lbl_dlg_text.text = str(dlg_lines[0]) if dlg_lines.size() > 0 else ""
	dlg_panel.visible = true

func _advance_dialogue() -> void:
	dlg_idx += 1
	if dlg_idx >= dlg_lines.size():
		is_dlg_open = false
		dlg_panel.visible = false
		if dlg_done.is_valid():
			dlg_done.call()
	else:
		lbl_dlg_text.text = str(dlg_lines[dlg_idx])

func _show_toast(msg: String) -> void:
	lbl_toast.text = msg
	toast_panel.visible = true
	toast_timer = 4.2

func _toggle_pause() -> void:
	is_paused = not is_paused
	pause_panel.visible = is_paused
	get_tree().paused = is_paused
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_paused else Input.MOUSE_MODE_CAPTURED

func _refresh_mission_ui() -> void:
	var m := GameState.get_current_mission()
	lbl_mission_title.text = str(m.get("title", ""))
	lbl_objective.text = I18n.t("hud.objective_prefix") + " " + GameState.get_current_objective_text()

func _input(event: InputEvent) -> void:
	if is_dlg_open:
		if event.is_action_pressed("interact") or event.is_action_pressed("jump"):
			_advance_dialogue()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_map") and not is_paused:
		is_map_open = not is_map_open
		map_panel.visible = is_map_open
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_map_open else Input.MOUSE_MODE_CAPTURED
		if is_map_open: map_canvas.queue_redraw()
	elif event.is_action_pressed("pause"):
		if is_map_open:
			is_map_open = false
			map_panel.visible = false
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			_toggle_pause()

func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0: toast_panel.visible = false
	if is_map_open:
		map_canvas.queue_redraw()
	if player_ref and player_ref.is_inside_tree():
		var d := Vector2(player_ref.global_position.x - GameState.waypoint_pos.x,
						 player_ref.global_position.z - GameState.waypoint_pos.z).length()
		lbl_distance.text = I18n.t("hud.distance_m").replace("{0}", str(int(d))) + " – " + GameState.waypoint_label
