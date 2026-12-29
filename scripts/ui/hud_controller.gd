extends CanvasLayer
## Complete Kannada In-Game HUD, Dialogue Box, Interactive Village Map, Pause Menu, Settings,
## Victory Screen AND Full Multi-Touch Android/Mobile Controls (Virtual Joystick + Look Pad + Action Buttons)!

var player_ref: Node3D = null
var lbl_village: Label
var lbl_mission_title: Label
var lbl_objective: Label
var lbl_distance: Label
var lbl_prompt: Label
var hint_bg: PanelContainer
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

# Mobile / Touch Controls
var _showing_tv_hint := false
var touch_layer: Control
var joy_center := Vector2.ZERO
var joy_radius := 56.0
var joy_base: Panel
var joy_knob: Panel
var joy_touch_id := -1
var look_touch_id := -1
var look_last_pos := Vector2.ZERO
var btn_interact: Button
var btn_jump: Button
var btn_run: Button
var btn_map_touch: Button
var btn_pause_touch: Button
var rotate_banner: PanelContainer
var touch_enabled := false
var touch_override_used := false
var active_prompt_nonempty := false
var in_vehicle_ui := false

# Bike Ride MP3 Music Player + Rakesh House Smart TV Menu + Motion Blur Shader!
var house_ref: Node3D = null
var song_panel: PanelContainer
var song_player: AudioStreamPlayer
var song_idx := 0
var song_playing := false
var song_status_lbl: Label
var song_play_btn: Button
var songs := [
	["ಹೊಸ ಹಾದಿಯ ಕನಸು", "res://assets/audio/songs/hosa_haadiya_kanasu.mp3"],
	["ಮನೆ ದೀಪ", "res://assets/audio/songs/mane_deepa.mp3"],
	["ಬಡಕನಹಳ್ಳಿ ಸಿದ್ದನಹಳ್ಳಿ", "res://assets/audio/songs/badaknaali_siddhanaali.mp3"],
]
var tv_panel: PanelContainer
var tv_status_lbl: Label
var tv_btn_v1: Button
var tv_btn_v2: Button
var tv_btn_stand: Button
var blur_rect: ColorRect
var blur_mat: ShaderMaterial

signal time_of_day_changed(tod: int)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.theme = I18n.make_font_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# 1. Top-Left: Slim Village badge & Mission Card (Kannada)
	var tl := PanelContainer.new()
	tl.position = Vector2(12, 10)
	tl.custom_minimum_size = Vector2(236, 0)
	tl.add_theme_stylebox_override("panel", _glass_box(Color(0.08, 0.06, 0.05, 0.66), Color(0.92, 0.74, 0.36, 0.65)))
	root.add_child(tl)
	var tlv := VBoxContainer.new(); tlv.add_theme_constant_override("separation", 1); tl.add_child(tlv)
	lbl_village = _mk_lbl(I18n.t("villages.siddanahalli"), 16, true, Color(1.0, 0.88, 0.56))
	tlv.add_child(lbl_village)
	lbl_mission_title = _mk_lbl("", 13, true, Color(0.98, 0.96, 0.92))
	tlv.add_child(lbl_mission_title)
	lbl_objective = _mk_lbl("", 12, false, Color(0.88, 0.86, 0.80))
	lbl_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_objective.custom_minimum_size.x = 220
	tlv.add_child(lbl_objective)
	lbl_distance = _mk_lbl("", 11, false, Color(0.95, 0.78, 0.38))
	tlv.add_child(lbl_distance)

	# 2. Top-Right: Slim Stamina Bar + Compact Map/Pause Buttons
	var tr_vbox := VBoxContainer.new()
	tr_vbox.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tr_vbox.offset_left = -188; tr_vbox.offset_right = -12; tr_vbox.offset_top = 10; tr_vbox.offset_bottom = 96
	tr_vbox.add_theme_constant_override("separation", 5)
	root.add_child(tr_vbox)

	var tr := PanelContainer.new()
	tr.add_theme_stylebox_override("panel", _glass_box(Color(0.08, 0.06, 0.05, 0.62), Color(0.7, 0.6, 0.4, 0.40)))
	tr_vbox.add_child(tr)
	var trv := VBoxContainer.new(); trv.add_theme_constant_override("separation", 2); tr.add_child(trv)
	trv.add_child(_mk_lbl(I18n.t("hud.stamina"), 11, true, Color(0.95, 0.92, 0.85)))
	stamina_bar = ProgressBar.new()
	stamina_bar.min_value = 0; stamina_bar.max_value = 100; stamina_bar.value = 100
	stamina_bar.show_percentage = false
	stamina_bar.custom_minimum_size = Vector2(150, 7)
	var st_bg := StyleBoxFlat.new()
	st_bg.bg_color = Color(0.16, 0.14, 0.12, 0.90)
	st_bg.set_corner_radius_all(5)
	var st_fill := StyleBoxFlat.new()
	st_fill.bg_color = Color(0.28, 0.80, 0.42, 0.95)
	st_fill.set_corner_radius_all(5)
	stamina_bar.add_theme_stylebox_override("background", st_bg)
	stamina_bar.add_theme_stylebox_override("fill", st_fill)
	trv.add_child(stamina_bar)

	# Quick top-right touch/click buttons (always handy on phones & tablets!)
	var quick_row := HBoxContainer.new()
	quick_row.alignment = BoxContainer.ALIGNMENT_END
	quick_row.add_theme_constant_override("separation", 8)
	tr_vbox.add_child(quick_row)

	btn_map_touch = _mk_small_btn(I18n.t("hud.touch_map", "ನಕ್ಷೆ"))
	btn_map_touch.pressed.connect(_toggle_map)
	quick_row.add_child(btn_map_touch)

	btn_pause_touch = _mk_small_btn(I18n.t("hud.touch_pause", "ನಿಲ್ಲಿಸಿ"))
	btn_pause_touch.pressed.connect(_toggle_pause)
	quick_row.add_child(btn_pause_touch)

	# 3. Bottom-Center: Interaction Prompt + Desktop Controls Pill
	lbl_prompt = _mk_lbl("", 20, true, Color(1.0, 0.92, 0.60))
	lbl_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	lbl_prompt.offset_left = -300; lbl_prompt.offset_right = 300
	lbl_prompt.offset_top = -126; lbl_prompt.offset_bottom = -86
	lbl_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_prompt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	lbl_prompt.add_theme_constant_override("outline_size", 6)
	root.add_child(lbl_prompt)

	hint_bg = PanelContainer.new()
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

	# 4. Portrait Phone Orientation Helper Banner (shown only on tall portrait screens)
	rotate_banner = PanelContainer.new()
	rotate_banner.visible = false
	rotate_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	rotate_banner.offset_left = -220; rotate_banner.offset_right = 220; rotate_banner.offset_top = 135; rotate_banner.offset_bottom = 178
	rotate_banner.add_theme_stylebox_override("panel", _glass_box(Color(0.18, 0.12, 0.04, 0.90), Color(0.96, 0.78, 0.34, 0.85)))
	var rlbl := _mk_lbl(I18n.t("hud.rotate_hint", "ಫೋನ್ ಅನ್ನು ಅಡ್ಡವಾಗಿ ತಿರುಗಿಸಿ"), 13, true, Color(1, 0.94, 0.78))
	rlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rlbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rotate_banner.add_child(rlbl)
	root.add_child(rotate_banner)

	# 5. Toast Notification
	toast_panel = PanelContainer.new()
	toast_panel.visible = false
	toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast_panel.offset_left = -280; toast_panel.offset_right = 280; toast_panel.offset_top = 86; toast_panel.offset_bottom = 140
	toast_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.50, 0.14, 0.18, 0.92), Color(0.96, 0.80, 0.42, 0.9)))
	root.add_child(toast_panel)
	lbl_toast = _mk_lbl("", 17, true, Color(1, 0.97, 0.9))
	lbl_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_panel.add_child(lbl_toast)

	# 6. Mobile Multi-Touch Controls Layer (Joystick + Camera Look + Action Buttons)
	_build_touch_controls(root)

	# 7. Dialogue Panel (tap anywhere to advance!)
	dlg_panel = PanelContainer.new()
	dlg_panel.visible = false
	dlg_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	dlg_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	dlg_panel.offset_left = -360; dlg_panel.offset_right = 360; dlg_panel.offset_top = -225; dlg_panel.offset_bottom = -58
	dlg_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.07, 0.06, 0.05, 0.93), Color(0.94, 0.76, 0.38, 0.9)))
	dlg_panel.gui_input.connect(func(ev):
		if (ev is InputEventScreenTouch and ev.pressed) or (ev is InputEventMouseButton and ev.pressed):
			_advance_dialogue()
	)
	root.add_child(dlg_panel)
	var dv := VBoxContainer.new(); dv.add_theme_constant_override("separation", 6); dlg_panel.add_child(dv)
	lbl_speaker = _mk_lbl("", 20, true, Color(1.0, 0.84, 0.45))
	dv.add_child(lbl_speaker)
	lbl_dlg_text = _mk_lbl("", 18, false, Color(0.98, 0.96, 0.92))
	lbl_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(lbl_dlg_text)
	var nxt_hint := _mk_lbl("[E] / [Space] / ಟ್ಯಾಪ್ – ಮುಂದೆ", 14, true, Color(0.88, 0.78, 0.56))
	nxt_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dv.add_child(nxt_hint)

	# 8. Kannada Village Map Overlay (M or button)
	_build_map_panel(root)
	# 9. Kannada Pause Menu (ESC or button)
	_build_pause_panel(root)
	# 10. Victory Celebration Screen
	_build_victory_panel(root)
	# 11. Velocity-based Motion Blur Speed Shader (subtle radial smear at sprint / high bike speed!)
	_build_motion_blur(root)
	# 12. Bike Ride MP3 Song Popup Player (auto-pops when riding motorcycle!)
	_build_song_player(root)
	# 13. Rakesh's House Smart TV Video Menu (Village Story & Horror Story!)
	_build_tv_menu(root)

	GameState.state_changed.connect(_refresh_mission_ui)
	GameState.dialogue_requested.connect(_open_dialogue)
	GameState.toast_requested.connect(_show_toast)
	GameState.victory_reached.connect(func():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		victory_panel.visible = true
	)
	_refresh_mission_ui()
	_update_layout_for_viewport()
	get_viewport().size_changed.connect(_update_layout_for_viewport)

func _build_touch_controls(root: Control) -> void:
	touch_layer = Control.new()
	touch_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_layer.visible = false
	root.add_child(touch_layer)

	# Virtual Joystick Base (slim, crisp bottom-left Android control)
	joy_base = Panel.new()
	joy_base.custom_minimum_size = Vector2(126, 126)
	joy_base.size = Vector2(126, 126)
	joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var jb := StyleBoxFlat.new()
	jb.bg_color = Color(0.08, 0.07, 0.06, 0.34)
	jb.border_color = Color(0.95, 0.80, 0.42, 0.58)
	jb.set_border_width_all(1); jb.set_corner_radius_all(63)
	joy_base.add_theme_stylebox_override("panel", jb)
	touch_layer.add_child(joy_base)

	joy_knob = Panel.new()
	joy_knob.size = Vector2(52, 52)
	joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var jk := StyleBoxFlat.new()
	jk.bg_color = Color(0.95, 0.80, 0.42, 0.68)
	jk.border_color = Color(1, 0.96, 0.85, 0.85)
	jk.set_border_width_all(1); jk.set_corner_radius_all(26)
	joy_knob.add_theme_stylebox_override("panel", jk)
	joy_base.add_child(joy_knob)

	# Bottom-Right Action Buttons (sleek thin Android touch circles)
	btn_interact = _mk_round_btn(I18n.t("hud.touch_interact", "ಬಳಕೆ"), 68, Color(0.56, 0.16, 0.20, 0.72))
	btn_interact.pressed.connect(func():
		if is_dlg_open:
			_advance_dialogue()
		elif house_ref and house_ref.is_sitting_on_sofa:
			_open_tv_menu(house_ref.has_remote)
		elif player_ref:
			player_ref.trigger_interact()
	)
	touch_layer.add_child(btn_interact)

	btn_jump = _mk_round_btn(I18n.t("hud.touch_jump", "ಜಿಗಿತ"), 58, Color(0.14, 0.14, 0.16, 0.66))
	btn_jump.button_down.connect(func():
		if player_ref: player_ref.trigger_jump_or_brake(true)
	)
	btn_jump.button_up.connect(func():
		if player_ref: player_ref.trigger_jump_or_brake(false)
	)
	touch_layer.add_child(btn_jump)

	btn_run = _mk_round_btn(I18n.t("hud.touch_run", "ಓಟ"), 54, Color(0.12, 0.26, 0.16, 0.66))
	btn_run.toggle_mode = true
	btn_run.toggled.connect(func(on):
		if player_ref: player_ref.touch_sprint = on
	)
	touch_layer.add_child(btn_run)

func _mk_round_btn(label: String, diam: int, col: Color) -> Button:
	var b := Button.new()
	b.text = label
	b.size = Vector2(diam, diam)
	b.custom_minimum_size = Vector2(diam, diam)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", I18n.font_bold)
	b.add_theme_font_size_override("font_size", 13)
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = Color(0.95, 0.80, 0.42, 0.72)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(int(diam * 0.5))
	b.add_theme_stylebox_override("normal", sb)
	var pr := sb.duplicate() as StyleBoxFlat
	pr.bg_color = col.lightened(0.24)
	b.add_theme_stylebox_override("pressed", pr)
	b.add_theme_stylebox_override("hover", pr)
	b.add_theme_color_override("font_color", Color(1, 0.96, 0.88))
	return b

func _mk_small_btn(label: String) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(72, 26)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", I18n.font_bold)
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_stylebox_override("normal", _glass_box(Color(0.10, 0.09, 0.08, 0.72), Color(0.90, 0.74, 0.38, 0.65)))
	b.add_theme_color_override("font_color", Color(1, 0.95, 0.82))
	return b

func _update_layout_for_viewport() -> void:
	var vs := get_viewport().get_visible_rect().size
	var is_portrait := vs.y > vs.x * 1.05
	if rotate_banner:
		rotate_banner.visible = touch_enabled and is_portrait
	if joy_base:
		joy_base.position = Vector2(22, vs.y - 150)
		joy_center = joy_base.position + joy_base.size * 0.5
		if joy_touch_id < 0:
			joy_knob.position = (joy_base.size - joy_knob.size) * 0.5
	if btn_interact:
		btn_interact.position = Vector2(vs.x - 94, vs.y - 156)
	if btn_jump:
		btn_jump.position = Vector2(vs.x - 156, vs.y - 84)
	if btn_run:
		btn_run.position = Vector2(vs.x - 80, vs.y - 78)
	if hint_bg:
		hint_bg.visible = not touch_enabled

func _set_touch_ui(enabled: bool) -> void:
	touch_enabled = enabled
	if touch_layer:
		touch_layer.visible = enabled and not is_paused and not is_map_open
	if hint_bg:
		hint_bg.visible = not enabled
	_update_layout_for_viewport()

func bind_player(p: Node3D) -> void:
	player_ref = p
	p.interact_prompt_changed.connect(func(txt):
		lbl_prompt.text = txt
		active_prompt_nonempty = not txt.is_empty()
		_refresh_interact_glow()
	)
	p.village_changed.connect(func(vname): lbl_village.text = vname)
	p.stamina_changed.connect(func(v): stamina_bar.value = v)
	p.vehicle_mode_changed.connect(func(on_bike):
		in_vehicle_ui = on_bike
		if btn_jump:
			btn_jump.text = I18n.t("hud.touch_brake", "ಬ್ರೇಕ್") if on_bike else I18n.t("hud.touch_jump", "ಜಿಗಿತ")
		if btn_run:
			btn_run.visible = not on_bike
		if btn_interact:
			btn_interact.text = I18n.t("hud.touch_exit_bike", "ಇಳಿಯಿರಿ") if on_bike else I18n.t("hud.touch_interact", "ಬಳಕೆ")
		if song_panel:
			song_panel.visible = on_bike
			if not on_bike:
				_stop_song()
		_refresh_interact_glow()
	)
	if p.is_touch_device:
		_set_touch_ui(true)

func bind_house(h: Node3D) -> void:
	house_ref = h
	h.tv_menu_requested.connect(_open_tv_menu)
	h.video_state_changed.connect(func(title_kn, playing):
		if tv_status_lbl:
			tv_status_lbl.text = (I18n.t("hud.tv_playing") + " " + title_kn) if playing else ""
	)

func _build_motion_blur(root: Control) -> void:
	blur_rect = ColorRect.new()
	blur_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blur_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength = 0.0;
void fragment() {
	if (strength <= 0.001) {
		COLOR = texture(screen_tex, SCREEN_UV);
	} else {
		vec2 dir = (SCREEN_UV - vec2(0.5)) * strength * 0.018;
		vec4 col = vec4(0.0);
		for (int i = 0; i < 6; i++) {
			col += texture(screen_tex, clamp(SCREEN_UV - dir * float(i), vec2(0.0), vec2(1.0)));
		}
		COLOR = col / 6.0;
	}
}
"""
	blur_mat = ShaderMaterial.new(); blur_mat.shader = sh
	blur_mat.set_shader_parameter("strength", 0.0)
	blur_rect.material = blur_mat
	blur_rect.visible = false
	# Place behind HUD UI panels so text stays razor sharp!
	root.add_child(blur_rect)
	root.move_child(blur_rect, 0)

func _build_song_player(root: Control) -> void:
	song_player = AudioStreamPlayer.new()
	song_player.volume_db = -2.0
	song_player.finished.connect(func():
		song_idx = (song_idx + 1) % songs.size()
		_play_song(song_idx)
	)
	add_child(song_player)

	song_panel = PanelContainer.new()
	song_panel.visible = false
	song_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	song_panel.offset_left = 12; song_panel.offset_right = 248
	song_panel.offset_top = 136; song_panel.offset_bottom = 290
	song_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.12, 0.06, 0.07, 0.80), Color(0.95, 0.78, 0.36, 0.78)))
	root.add_child(song_panel)

	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 4); song_panel.add_child(vb)
	var hdr := HBoxContainer.new(); vb.add_child(hdr)
	var title := _mk_lbl(I18n.t("hud.songs_title", "ಬೈಕ್ ಹಾಡುಗಳು (MP3)"), 13, true, Color(1.0, 0.88, 0.50))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)
	var b_hide := _mk_small_btn("×")
	b_hide.custom_minimum_size = Vector2(28, 22)
	b_hide.pressed.connect(func(): song_panel.visible = false)
	hdr.add_child(b_hide)

	for i in range(songs.size()):
		var sb := _mk_small_btn(str(i + 1) + ". " + songs[i][0])
		sb.custom_minimum_size = Vector2(210, 24)
		var idx := i
		sb.pressed.connect(func(): _play_song(idx))
		vb.add_child(sb)

	var ctrl := HBoxContainer.new(); ctrl.alignment = BoxContainer.ALIGNMENT_CENTER; ctrl.add_theme_constant_override("separation", 8)
	vb.add_child(ctrl)
	song_play_btn = _mk_small_btn(I18n.t("hud.song_play", "ಪ್ಲೇ"))
	song_play_btn.pressed.connect(func():
		if song_player.playing:
			song_player.stream_paused = not song_player.stream_paused
			song_play_btn.text = I18n.t("hud.song_play") if song_player.stream_paused else I18n.t("hud.song_pause")
		else:
			_play_song(song_idx)
	)
	ctrl.add_child(song_play_btn)
	var b_stop := _mk_small_btn(I18n.t("hud.song_stop", "ನಿಲ್ಲಿಸಿ"))
	b_stop.pressed.connect(_stop_song)
	ctrl.add_child(b_stop)
	song_status_lbl = _mk_lbl("", 12, false, Color(0.92, 0.88, 0.72))
	song_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(song_status_lbl)

func _play_song(idx: int) -> void:
	song_idx = idx
	var p: String = songs[idx][1]
	if ResourceLoader.exists(p):
		var s := load(p) as AudioStream
		if s:
			song_player.stream = s
			song_player.stream_paused = false
			song_player.play()
			song_playing = true
			if song_play_btn: song_play_btn.text = I18n.t("hud.song_pause", "ವಿರಾಮ")
			if song_status_lbl: song_status_lbl.text = songs[idx][0]

func _stop_song() -> void:
	if song_player: song_player.stop()
	song_playing = false
	if song_play_btn: song_play_btn.text = I18n.t("hud.song_play", "ಪ್ಲೇ")
	if song_status_lbl: song_status_lbl.text = ""

func _build_tv_menu(root: Control) -> void:
	tv_panel = PanelContainer.new()
	tv_panel.visible = false
	tv_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	tv_panel.offset_left = -180; tv_panel.offset_right = 180
	tv_panel.offset_top = -140; tv_panel.offset_bottom = 140
	tv_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.06, 0.05, 0.08, 0.90), Color(0.95, 0.78, 0.38, 0.82)))
	root.add_child(tv_panel)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 6); tv_panel.add_child(vb)
	var hdr := _mk_lbl(I18n.t("hud.tv_title", "ರಾಕೇಶ್ ಮನೆ – ಸ್ಮಾರ್ಟ್ ಟಿವಿ"), 16, true, Color(1.0, 0.88, 0.50))
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hdr)
	tv_status_lbl = _mk_lbl("", 11, false, Color(0.55, 0.95, 0.65))
	tv_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(tv_status_lbl)

	tv_btn_v1 = _mk_btn(I18n.t("hud.tv_video_1", "ಗ್ರಾಮದ ಕಥೆ (Village Story)"), true)
	tv_btn_v1.pressed.connect(func():
		if house_ref: house_ref.play_video("village_story")
		tv_panel.visible = false
	)
	vb.add_child(tv_btn_v1)

	tv_btn_v2 = _mk_btn(I18n.t("hud.tv_video_2", "ರಾಕಿ ಕಥೆ (Raki Story)"), false)
	tv_btn_v2.pressed.connect(func():
		if house_ref: house_ref.play_video("raki_story")
		tv_panel.visible = false
	)
	vb.add_child(tv_btn_v2)

	var b_vstop := _mk_btn(I18n.t("hud.tv_stop", "ವೀಡಿಯೊ ನಿಲ್ಲಿಸಿ"))
	b_vstop.pressed.connect(func():
		if house_ref: house_ref.stop_video()
	)
	vb.add_child(b_vstop)

	tv_btn_stand = _mk_btn(I18n.t("hud.sofa_stand", "ಸೋಫಾದಿಂದ ಏಳಿ"))
	tv_btn_stand.pressed.connect(func():
		tv_panel.visible = false
		if house_ref:
			house_ref.stop_video()
			house_ref.stand_up_from_sofa()
		if not touch_enabled: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	)
	vb.add_child(tv_btn_stand)

	var b_tclose := _mk_small_btn(I18n.t("hud.tv_close", "ಮುಚ್ಚಿ"))
	b_tclose.pressed.connect(func():
		tv_panel.visible = false
		if not touch_enabled and (not house_ref or not house_ref.is_sitting_on_sofa):
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	)
	vb.add_child(b_tclose)

func _open_tv_menu(has_rem: bool) -> void:
	if not tv_panel: return
	if not has_rem and tv_status_lbl:
		tv_status_lbl.text = I18n.t("hud.tv_need_remote", "ಮೊದಲು ಮೇಜಿನ ಮೇಲಿರುವ ರಿಮೋಟ್ ತೆಗೆದುಕೊಳ್ಳಿ!")
	if tv_btn_v1: tv_btn_v1.disabled = not has_rem
	if tv_btn_v2: tv_btn_v2.disabled = not has_rem
	if tv_btn_stand: tv_btn_stand.visible = (house_ref != null and house_ref.is_sitting_on_sofa)
	tv_panel.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _refresh_interact_glow() -> void:
	if not btn_interact: return
	var hi := active_prompt_nonempty or is_dlg_open or in_vehicle_ui
	btn_interact.modulate = Color(1.2, 1.15, 0.85, 1.0) if hi else Color(1, 1, 1, 0.72)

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
	sb.set_border_width_all(1); sb.set_corner_radius_all(7)
	sb.content_margin_left = 8; sb.content_margin_right = 8
	sb.content_margin_top = 5; sb.content_margin_bottom = 5
	return sb

func _mk_btn(txt: String, primary := false) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(220, 34)
	b.add_theme_font_override("font", I18n.font_bold)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_stylebox_override("normal", _glass_box(Color(0.52, 0.14, 0.19, 0.90) if primary else Color(0.14, 0.12, 0.11, 0.84), Color(0.92, 0.74, 0.36, 0.75)))
	return b

func _build_map_panel(root: Control) -> void:
	map_panel = PanelContainer.new()
	map_panel.visible = false
	map_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	map_panel.offset_left = -380; map_panel.offset_right = 380; map_panel.offset_top = -255; map_panel.offset_bottom = 255
	map_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.09, 0.08, 0.06, 0.95), Color(0.92, 0.74, 0.38, 0.9)))
	root.add_child(map_panel)
	var vb := VBoxContainer.new(); map_panel.add_child(vb)
	var hdr := HBoxContainer.new(); vb.add_child(hdr)
	var ml := _mk_lbl(I18n.t("hud.map_title"), 22, true, Color(1.0, 0.88, 0.56))
	ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(ml)
	var b_close := _mk_small_btn(I18n.t("controls_help.close", "ಮುಚ್ಚಿ"))
	b_close.pressed.connect(_toggle_map)
	hdr.add_child(b_close)
	map_canvas = Control.new()
	map_canvas.custom_minimum_size = Vector2(720, 390)
	map_canvas.draw.connect(_draw_map)
	vb.add_child(map_canvas)
	var close_lbl := _mk_lbl(I18n.t("hud.map_close"), 14, false, Color(0.86, 0.82, 0.72))
	close_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(close_lbl)

func _world_to_map(x: float, z: float, sz: Vector2) -> Vector2:
	var u := (x + 480.0) / 960.0
	var v := (z + 240.0) / 480.0
	return Vector2(clampf(u, 0.04, 0.96) * sz.x, clampf(v, 0.06, 0.94) * sz.y)

func _draw_map() -> void:
	var sz := map_canvas.size
	map_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.24, 0.21, 0.14))
	map_canvas.draw_rect(Rect2(sz * Vector2(0.04, 0.12), sz * Vector2(0.92, 0.28)), Color(0.20, 0.30, 0.16, 0.65))
	map_canvas.draw_rect(Rect2(sz * Vector2(0.04, 0.58), sz * Vector2(0.92, 0.32)), Color(0.22, 0.32, 0.16, 0.65))
	var tank := _world_to_map(-280, 125, sz)
	map_canvas.draw_circle(tank, 30, Color(0.18, 0.42, 0.60))
	var r1 := _world_to_map(-460, 18, sz)
	var r2 := _world_to_map(-324, 11, sz)
	var r3 := _world_to_map(0, -10, sz)
	var r4 := _world_to_map(328, -34, sz)
	var r5 := _world_to_map(460, -28, sz)
	map_canvas.draw_polyline(PackedVector2Array([r1, r2, r3, r4, r5]), Color(0.42, 0.40, 0.38), 10.0)
	map_canvas.draw_line(_world_to_map(335, -220, sz), _world_to_map(322, 220, sz), Color(0.42, 0.40, 0.38), 10.0)
	var sid := _world_to_map(-324, 11, sz)
	var pur := _world_to_map(340, 10, sz)
	var spg := _world_to_map(0, 42, sz)
	map_canvas.draw_circle(sid, 40, Color(0.68, 0.32, 0.22, 0.42))
	map_canvas.draw_circle(pur, 44, Color(0.68, 0.32, 0.22, 0.42))
	map_canvas.draw_rect(Rect2(spg - Vector2(28, 16), Vector2(56, 32)), Color(0.76, 0.60, 0.22, 0.50))
	if I18n.font_bold:
		map_canvas.draw_string(I18n.font_bold, sid + Vector2(-46, -46), I18n.t("villages.siddanahalli"), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 0.94, 0.78))
		map_canvas.draw_string(I18n.font_bold, pur + Vector2(-28, -50), I18n.t("villages.puravara"), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 0.94, 0.78))
		map_canvas.draw_string(I18n.font_bold, spg + Vector2(-48, 34), I18n.t("villages.sports_ground"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.92, 0.55))
		map_canvas.draw_string(I18n.font_bold, tank + Vector2(-36, 46), I18n.t("villages.water_tank"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.75, 0.90, 1.0))
	var wp := _world_to_map(GameState.waypoint_pos.x, GameState.waypoint_pos.z, sz)
	map_canvas.draw_circle(wp, 10, Color(1.0, 0.80, 0.16))
	map_canvas.draw_circle(wp, 5, Color(0.85, 0.15, 0.15))
	if player_ref and player_ref.is_inside_tree():
		var pp := _world_to_map(player_ref.global_position.x, player_ref.global_position.z, sz)
		map_canvas.draw_circle(pp, 8, Color(0.25, 0.95, 0.45))
		map_canvas.draw_circle(pp, 4, Color(1, 1, 1))

func _build_pause_panel(root: Control) -> void:
	pause_panel = PanelContainer.new()
	pause_panel.visible = false
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	pause_panel.offset_left = -160; pause_panel.offset_right = 160; pause_panel.offset_top = -155; pause_panel.offset_bottom = 155
	pause_panel.add_theme_stylebox_override("panel", _glass_box(Color(0.08, 0.06, 0.05, 0.90), Color(0.92, 0.74, 0.36, 0.78)))
	root.add_child(pause_panel)
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 6); pause_panel.add_child(vb)
	var hdr := _mk_lbl(I18n.t("menu.pause_title"), 17, true, Color(1, 0.92, 0.72))
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hdr)
	var b_res := _mk_btn(I18n.t("menu.resume"), true)
	b_res.pressed.connect(_toggle_pause); vb.add_child(b_res)
	var b_save := _mk_btn(I18n.t("menu.save_game"))
	b_save.pressed.connect(func():
		if player_ref and SaveManager.save_game(GameState.to_save_dict(player_ref.global_position)):
			_show_toast(I18n.t("menu.saved_toast"))
	); vb.add_child(b_save)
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
	var b_touch := _mk_btn(I18n.t("hud.touch_toggle", "ಸ್ಪರ್ಶ ನಿಯಂತ್ರಣ"))
	b_touch.pressed.connect(func():
		touch_override_used = true
		_set_touch_ui(not touch_enabled)
		_show_toast(I18n.t("hud.touch_toggle", "ಸ್ಪರ್ಶ ನಿಯಂತ್ರಣ") + (": ON" if touch_enabled else ": OFF"))
	)
	vb.add_child(b_touch)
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
	var t := _mk_lbl(I18n.t("menu.victory_title"), 28, true, Color(1.0, 0.88, 0.42))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; vb.add_child(t)
	var b := _mk_lbl(I18n.t("menu.victory_body"), 18, false, Color(1, 0.96, 0.9))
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
	_refresh_interact_glow()

func _advance_dialogue() -> void:
	dlg_idx += 1
	if dlg_idx >= dlg_lines.size():
		is_dlg_open = false
		dlg_panel.visible = false
		_refresh_interact_glow()
		if dlg_done.is_valid():
			dlg_done.call()
	else:
		lbl_dlg_text.text = str(dlg_lines[dlg_idx])

func _show_toast(msg: String) -> void:
	lbl_toast.text = msg
	toast_panel.visible = true
	toast_timer = 4.2

func _toggle_map() -> void:
	if is_paused: return
	is_map_open = not is_map_open
	map_panel.visible = is_map_open
	if touch_layer: touch_layer.visible = touch_enabled and not is_map_open and not is_paused
	if not touch_enabled:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_map_open else Input.MOUSE_MODE_CAPTURED
	if is_map_open: map_canvas.queue_redraw()

func _toggle_pause() -> void:
	is_paused = not is_paused
	pause_panel.visible = is_paused
	get_tree().paused = is_paused
	if touch_layer: touch_layer.visible = touch_enabled and not is_paused and not is_map_open
	if not touch_enabled:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_paused else Input.MOUSE_MODE_CAPTURED

func _refresh_mission_ui() -> void:
	var m := GameState.get_current_mission()
	lbl_mission_title.text = str(m.get("title", ""))
	lbl_objective.text = I18n.t("hud.objective_prefix") + " " + GameState.get_current_objective_text()

func _input(event: InputEvent) -> void:
	# Multi-touch virtual joystick + smooth touch camera orbit!
	if event is InputEventScreenTouch:
		# Auto-enable touch HUD on first real finger touch!
		if not touch_enabled and not touch_override_used:
			_set_touch_ui(true)
		if is_paused or is_map_open or is_dlg_open:
			return
		var pos: Vector2 = event.position
		if event.pressed:
			var jr := Rect2(joy_base.position - Vector2(28, 28), joy_base.size + Vector2(56, 56))
			if joy_touch_id < 0 and jr.has_point(pos):
				joy_touch_id = event.index
				_update_joy(pos)
			elif look_touch_id < 0 and pos.x > get_viewport().get_visible_rect().size.x * 0.35:
				# Ignore touches starting directly on action/top buttons
				var over_btn := (btn_interact.get_global_rect().has_point(pos) or
					btn_jump.get_global_rect().has_point(pos) or
					(btn_run.visible and btn_run.get_global_rect().has_point(pos)) or
					btn_map_touch.get_global_rect().has_point(pos) or
					btn_pause_touch.get_global_rect().has_point(pos))
				if not over_btn:
					look_touch_id = event.index
					look_last_pos = pos
		else:
			if event.index == joy_touch_id:
				joy_touch_id = -1
				joy_knob.position = (joy_base.size - joy_knob.size) * 0.5
				if player_ref: player_ref.touch_move = Vector2.ZERO
			elif event.index == look_touch_id:
				look_touch_id = -1
		return
	elif event is InputEventScreenDrag:
		if is_paused or is_map_open or is_dlg_open:
			return
		if event.index == joy_touch_id:
			_update_joy(event.position)
		elif event.index == look_touch_id:
			var d: Vector2 = event.position - look_last_pos
			look_last_pos = event.position
			if player_ref and player_ref.has_method("add_look_delta"):
				player_ref.add_look_delta(d.x * 1.65, d.y * 1.65)
		return

	if is_dlg_open:
		if event.is_action_pressed("interact") or event.is_action_pressed("jump"):
			_advance_dialogue()
			get_viewport().set_input_as_handled()
		return
	if house_ref and house_ref.is_sitting_on_sofa and not tv_panel.visible and event.is_action_pressed("interact"):
		_open_tv_menu(house_ref.has_remote)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_map") and not is_paused:
		_toggle_map()
	elif event.is_action_pressed("pause"):
		if is_map_open:
			_toggle_map()
		else:
			_toggle_pause()

func _update_joy(pos: Vector2) -> void:
	var delta_v := pos - joy_center
	if delta_v.length() > joy_radius:
		delta_v = delta_v.normalized() * joy_radius
	joy_knob.position = (joy_base.size - joy_knob.size) * 0.5 + delta_v
	if player_ref:
		player_ref.touch_move = delta_v / joy_radius

func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0: toast_panel.visible = false
	if is_map_open:
		map_canvas.queue_redraw()
	if house_ref and house_ref.is_sitting_on_sofa and not tv_panel.visible:
		lbl_prompt.text = "[E] ಟಿವಿ ಮೆನು / ಸೋಫಾದಿಂದ ಏಳಲು"
		_showing_tv_hint = true
	elif _showing_tv_hint:
		lbl_prompt.text = ""
		_showing_tv_hint = false
	if player_ref and player_ref.is_inside_tree():
		var d := Vector2(player_ref.global_position.x - GameState.waypoint_pos.x,
						 player_ref.global_position.z - GameState.waypoint_pos.z).length()
		lbl_distance.text = I18n.t("hud.distance_m").replace("{0}", str(int(d))) + " – " + GameState.waypoint_label
		# Velocity-based motion blur ramping smoothly at high bike speed / sprinting!
		if blur_rect and blur_mat:
			var sp := 0.0
			if player_ref.in_vehicle and player_ref.current_vehicle:
				sp = absf(float(player_ref.current_vehicle.speed))
			else:
				sp = Vector2(player_ref.velocity.x, player_ref.velocity.z).length()
			var bs := clampf((sp - 6.2) / 10.0, 0.0, 0.85)
			blur_rect.visible = (bs > 0.02)
			if blur_rect.visible:
				blur_mat.set_shader_parameter("strength", bs)
