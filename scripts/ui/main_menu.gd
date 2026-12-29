extends Control
## 100% Kannada Main Menu for ರಾಕೇಶ್ – ನಮ್ಮೂರಿನ ಪಯಣ with live animated 3D village backdrop!

var world_cam: Camera3D
var angle := 0.0
var settings_panel: PanelContainer

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	theme = I18n.make_font_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Rich warm gradient backdrop / live 3D village preview viewport
	var bg_vp_cont := SubViewportContainer.new()
	bg_vp_cont.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_vp_cont.stretch = true
	add_child(bg_vp_cont)

	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	bg_vp_cont.add_child(vp)

	_build_preview_stage(vp)

	# Subtle dark-warm vignette overlay for crisp Kannada legibility
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.06, 0.04, 0.03, 0.42)
	add_child(shade)

	# Centered Main Menu Card
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	margin.add_theme_constant_override("margin_left", 72)
	margin.add_theme_constant_override("margin_top", 80)
	margin.add_theme_constant_override("margin_bottom", 80)
	margin.custom_minimum_size.x = 520
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vbox)

	var title := Label.new()
	title.text = I18n.t("game_title")
	title.add_theme_font_override("font", I18n.font_bold)
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	title.add_theme_constant_override("shadow_offset_y", 4)
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = I18n.t("subtitle")
	sub.add_theme_font_override("font", I18n.font_medium)
	sub.add_theme_font_size_override("font_size", 22)
	sub.add_theme_color_override("font_color", Color(0.95, 0.82, 0.56))
	vbox.add_child(sub)

	var sp := Control.new(); sp.custom_minimum_size.y = 20; vbox.add_child(sp)

	var b_new := _mk_btn(I18n.t("menu.new_game"), true)
	b_new.pressed.connect(func():
		GameState.reset_new_game()
		get_tree().change_scene_to_file("res://scenes/village/world.tscn")
	)
	vbox.add_child(b_new)

	var b_cont := _mk_btn(I18n.t("menu.continue"), false)
	b_cont.disabled = not SaveManager.has_save()
	b_cont.pressed.connect(func():
		var sd := SaveManager.load_game()
		if not sd.is_empty():
			GameState.load_from_dict(sd)
			get_tree().change_scene_to_file("res://scenes/village/world.tscn")
	)
	vbox.add_child(b_cont)

	var b_set := _mk_btn(I18n.t("menu.settings"), false)
	b_set.pressed.connect(func(): settings_panel.visible = not settings_panel.visible)
	vbox.add_child(b_set)

	var b_exit := _mk_btn(I18n.t("menu.exit"), false)
	if OS.has_feature("web"):
		b_exit.visible = false
	b_exit.pressed.connect(func(): get_tree().quit())
	vbox.add_child(b_exit)

	_build_settings_overlay()

func _mk_btn(label: String, primary: bool) -> Button:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(276, 40)
	b.add_theme_font_override("font", I18n.font_bold if primary else I18n.font_medium)
	b.add_theme_font_size_override("font_size", 17)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.54, 0.14, 0.19, 0.88) if primary else Color(0.12, 0.10, 0.09, 0.74)
	sb.border_color = Color(0.95, 0.78, 0.42, 0.82) if primary else Color(0.65, 0.56, 0.44, 0.42)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14; sb.content_margin_right = 14
	sb.content_margin_top = 4; sb.content_margin_bottom = 4
	b.add_theme_stylebox_override("normal", sb)
	var hsb := sb.duplicate() as StyleBoxFlat
	hsb.bg_color = Color(0.68, 0.20, 0.26, 0.98) if primary else Color(0.24, 0.20, 0.18, 0.92)
	b.add_theme_stylebox_override("hover", hsb)
	b.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
	return b

func _build_settings_overlay() -> void:
	settings_panel = PanelContainer.new()
	settings_panel.visible = false
	settings_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	settings_panel.offset_left = -460; settings_panel.offset_right = -60
	settings_panel.offset_top = -190; settings_panel.offset_bottom = 190
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.06, 0.92)
	sb.border_color = Color(0.88, 0.70, 0.36, 0.8)
	sb.set_border_width_all(2); sb.set_corner_radius_all(12)
	sb.set_content_margin_all(26)
	settings_panel.add_theme_stylebox_override("panel", sb)
	add_child(settings_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	settings_panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = I18n.t("settings.title")
	hdr.add_theme_font_override("font", I18n.font_bold)
	hdr.add_theme_font_size_override("font_size", 26)
	vb.add_child(hdr)

	var lbl_t := Label.new(); lbl_t.text = I18n.t("settings.time_of_day")
	vb.add_child(lbl_t)
	var opt_t := OptionButton.new()
	for k in ["tod_morning", "tod_noon", "tod_evening", "tod_night"]:
		opt_t.add_item(I18n.t("settings." + k))
	opt_t.selected = int(SaveManager.settings.get("time_of_day", 0))
	opt_t.item_selected.connect(func(i):
		SaveManager.settings["time_of_day"] = i
		SaveManager.save_settings()
	)
	vb.add_child(opt_t)

	var lbl_q := Label.new(); lbl_q.text = I18n.t("settings.graphics")
	vb.add_child(lbl_q)
	var opt_q := OptionButton.new()
	for k in ["quality_low", "quality_medium", "quality_high"]:
		opt_q.add_item(I18n.t("settings." + k))
	opt_q.selected = int(SaveManager.settings.get("graphics_quality", 2))
	opt_q.item_selected.connect(func(i):
		SaveManager.settings["graphics_quality"] = i
		SaveManager.save_settings()
	)
	vb.add_child(opt_q)

	var b_close := _mk_btn(I18n.t("menu.back"), false)
	b_close.custom_minimum_size = Vector2(200, 44)
	b_close.pressed.connect(func(): settings_panel.visible = false)
	vb.add_child(b_close)

func _build_preview_stage(vp: SubViewport) -> void:
	# Photorealistic golden-hour Karnataka backdrop showcasing Rakesh + house + neem tree!
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var smat := ProceduralSkyMaterial.new()
	smat.sky_top_color = Color(0.24, 0.45, 0.72)
	smat.sky_horizon_color = Color(0.95, 0.74, 0.50)
	smat.ground_bottom_color = Color(0.32, 0.20, 0.14)
	smat.ground_horizon_color = Color(0.86, 0.68, 0.46)
	sky.sky_material = smat
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.tonemap_mode = Environment.TONE_MAPPER_ACES
	e.tonemap_exposure = 0.78 if OS.has_feature("web") else 1.0
	e.ssao_enabled = true
	e.fog_enabled = true
	e.fog_light_color = Color(0.92, 0.78, 0.60)
	e.fog_density = 0.0014
	env.environment = e
	vp.add_child(env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-24, 42, 0)
	sun.light_color = Color(1.0, 0.87, 0.68)
	sun.light_energy = 2.4
	sun.shadow_enabled = true
	vp.add_child(sun)

	# Ground plane with red Tumakuru soil
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(90, 90)
	g.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_texture = load("res://assets/textures/env/red_soil_albedo.png")
	gm.normal_enabled = true
	gm.normal_texture = load("res://assets/textures/env/red_soil_normal.png")
	gm.normal_scale = 0.22
	gm.roughness = 0.94
	gm.uv1_scale = Vector3(18, 18, 18)
	g.material_override = gm
	vp.add_child(g)

	# Place Mangalore tiled house, Neem tree, Motorcycle, and Hero Rakesh (framed cleanly right of buttons!)
	var h := (load("res://assets/buildings/house_mangalore_cream.glb") as PackedScene).instantiate()
	h.position = Vector3(-3.8, 0, -9.8); h.rotation_degrees.y = 20
	vp.add_child(h)

	var tr := (load("res://assets/environments/tree_neem_lush.glb") as PackedScene).instantiate()
	tr.position = Vector3(5.6, 0, -8.2)
	vp.add_child(tr)

	var bike := (load("res://assets/vehicles/motorcycle_hero.glb") as PackedScene).instantiate()
	bike.position = Vector3(3.2, 0, -1.5); bike.rotation_degrees.y = -48
	vp.add_child(bike)

	var rak := (load("res://assets/characters/Rakesh.glb") as PackedScene).instantiate()
	rak.position = Vector3(1.55, 0, -0.35); rak.rotation_degrees.y = -18
	vp.add_child(rak)
	_setup_preview_char(rak)

	world_cam = Camera3D.new()
	world_cam.fov = 46.0
	vp.add_child(world_cam)
	world_cam.look_at_from_position(Vector3(0.45, 1.48, 3.65), Vector3(1.05, 1.12, -0.35))

func _setup_preview_char(n: Node) -> void:
	if n is AnimationPlayer:
		var target := "Idle"
		if not n.has_animation(target):
			for an in n.get_animation_list():
				if an.to_lower().contains("idle"):
					target = an; break
		if n.has_animation(target):
			n.get_animation(target).loop_mode = Animation.LOOP_LINEAR
			n.play(target)
	elif n is MeshInstance3D and n.mesh:
		for s in range(n.mesh.get_surface_count()):
			var mat: Material = n.get_active_material(s)
			if mat is BaseMaterial3D:
				var mn: String = mat.resource_name.to_lower()
				if "eyebrow" in mn:
					mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					mat.alpha_scissor_threshold = 0.18
					mat.cull_mode = BaseMaterial3D.CULL_DISABLED
					mat.roughness = 0.72; mat.metallic_specular = 0.18
				elif "hair" in mn or "eyelash" in mn:
					mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					mat.alpha_scissor_threshold = 0.30
					mat.cull_mode = BaseMaterial3D.CULL_DISABLED
					mat.roughness = 0.62; mat.metallic_specular = 0.28
				elif "skin" in mn:
					mat.roughness = 0.74; mat.metallic_specular = 0.18; mat.roughness_texture = null
				elif "eye" in mn:
					mat.roughness = 0.05; mat.clearcoat_enabled = true; mat.clearcoat = 1.0
	for c in n.get_children():
		_setup_preview_char(c)

func _process(delta: float) -> void:
	if world_cam:
		angle += delta * 0.14
		world_cam.position = Vector3(0.95 + sin(angle) * 0.85, 1.58 + sin(angle * 0.7) * 0.08, 3.45 + cos(angle) * 0.25)
		world_cam.look_at(Vector3(0.85, 1.18, -0.5))
