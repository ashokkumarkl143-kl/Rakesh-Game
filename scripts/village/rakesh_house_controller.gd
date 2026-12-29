extends Node3D
## Rakesh's House (ರಾಕೇಶ್ ಮನೆ) — Walkable living-room interior with:
## - Hollow-wall colliders + easy porch ramp so Rakesh walks straight inside!
## - Sofa sit / stand interaction (plays Rakesh's Sit animation facing TV!)
## - Pickable 3D TV Remote on the coffee desk
## - Wall-mounted 55" Smart TV playing "Village Story" (RR.mp4) & "Horror story" (stroy.mp4)
##   * Desktop Windows: live VideoStreamTheora (.ogv) mapped as emissive 3D TV screen texture!
##   * Web / Android: hardware-accelerated HTML5 <video> overlay streaming H.264 MP4!
## - ReflectionProbe (IBL + glossy tile reflections), warm emissive lighting, spinning Ceiling_Fan,
##   and sunlit GPUParticles3D dust motes!

signal tv_menu_requested(has_remote: bool)
signal video_state_changed(title_kn: String, playing: bool)

var has_remote := false
var is_sitting_on_sofa := false
var seated_player: Node3D = null
var remote_node: Node3D = null
var fan_node: Node3D = null
var tv_screen: MeshInstance3D = null
var tv_mat: StandardMaterial3D = null
var video_player: VideoStreamPlayer = null
var porch_light: OmniLight3D = null
var interior_light: OmniLight3D = null
var current_video_key := ""
var sofa_watch_cam: Camera3D = null
var web_tv_playing := false
var web_tv_poll := 0.0
var web_tv_img: Image = null
var web_tv_tex: ImageTexture = null

var sofa_sit_local := Vector3(0.0, 0.35, 0.16)
var prev_player_pos := Vector3.ZERO
var prev_player_rot := 0.0

func _ready() -> void:
	# Load anchors exported from Blender 5.3.1
	var af := FileAccess.open("res://assets/buildings/rakesh_house_anchors.json", FileAccess.READ)
	if af:
		var parsed = JSON.parse_string(af.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY and parsed.has("sofa_sit_local"):
			var sl: Array = parsed["sofa_sit_local"]
			sofa_sit_local = Vector3(float(sl[0]), float(sl[1]), float(sl[2]))
		af.close()

	# Instantiate rakesh_house.glb
	var ps := load("res://assets/buildings/rakesh_house.glb") as PackedScene
	if ps:
		var inst := ps.instantiate() as Node3D
		add_child(inst)
		remote_node = _find_node(inst, "TV_Remote")
		fan_node = _find_node(inst, "Ceiling_Fan")
		tv_screen = _find_mesh(inst, "TV_Screen")
		_enhance_materials(inst)

	# Crisp HarfBuzz Kannada Nameplate right above front porch!
	var sign_lbl := Label3D.new()
	sign_lbl.text = I18n.t("hud.house_name", "ರಾಕೇಶ್ ಮನೆ")
	sign_lbl.font = I18n.font_bold
	sign_lbl.font_size = 64
	sign_lbl.pixel_size = 0.0072
	sign_lbl.position = Vector3(0.0, 3.40, 5.72)
	sign_lbl.modulate = Color(1.0, 0.92, 0.58)
	sign_lbl.outline_modulate = Color(0.22, 0.03, 0.03)
	sign_lbl.outline_size = 10
	add_child(sign_lbl)

	# Hollow-wall physics colliders leaving the 1.65m front doorway WIDE OPEN!
	_build_colliders()

	# Cozy interior lighting + ReflectionProbe (IBL + glossy ceramic floor reflection!)
	_build_lighting_and_probe()

	# Golden sunlit floating dust motes (GPUParticles3D) inside living room!
	_build_interior_dust_particles()

	# VideoStreamPlayer for Desktop 3D TV Screen playback (.ogv)
	video_player = VideoStreamPlayer.new()
	video_player.visible = false
	video_player.expand = false
	video_player.loop = false
	video_player.volume_db = 0.0
	add_child(video_player)
	video_player.finished.connect(func(): stop_video())

	if tv_screen:
		tv_mat = StandardMaterial3D.new()
		tv_mat.albedo_color = Color(0.06, 0.08, 0.12)
		tv_mat.roughness = 0.10
		tv_mat.emission_enabled = true
		tv_mat.emission = Color(0.08, 0.12, 0.22)
		tv_mat.emission_energy_multiplier = 0.45
		tv_screen.material_override = tv_mat

	# Cozy sofa-watch camera facing the glowing TV screen inside Rakesh's house (local coords!)
	sofa_watch_cam = Camera3D.new()
	sofa_watch_cam.position = Vector3(0.0, 1.58, 1.45)
	sofa_watch_cam.fov = 56.0
	sofa_watch_cam.far = 200.0
	add_child(sofa_watch_cam)

	# Interactive Areas: Sofa, Coffee Desk Remote, and TV viewing
	_build_interact_zone("SofaZone", Vector3(0.0, 0.85, 0.35), 1.65, "sofa")
	_build_interact_zone("RemoteZone", Vector3(0.28, 0.72, -0.85), 1.35, "remote")

func _find_node(n: Node, nm: String) -> Node3D:
	if n is Node3D and n.name == nm:
		return n
	for c in n.get_children():
		var r := _find_node(c, nm)
		if r: return r
	return null

func _find_mesh(n: Node, nm: String) -> MeshInstance3D:
	if n is MeshInstance3D and n.name == nm:
		return n
	for c in n.get_children():
		var r := _find_mesh(c, nm)
		if r: return r
	return null

func _enhance_materials(n: Node) -> void:
	if n is MeshInstance3D and n.mesh:
		for si in range(n.mesh.get_surface_count()):
			var mt: Material = n.get_active_material(si)
			if mt is BaseMaterial3D:
				var mn: String = mt.resource_name.to_lower()
				if "curtain" in mn or "deskglass" in mn:
					mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					mt.cull_mode = BaseMaterial3D.CULL_DISABLED
				elif "floortile" in mn:
					mt.roughness = 0.08
					mt.metallic = 0.08
					mt.clearcoat_enabled = true
					mt.clearcoat = 0.92
					mt.clearcoat_roughness = 0.04
				elif "emissivelamp" in mn:
					mt.emission_enabled = true
					mt.emission = Color(1.0, 0.86, 0.56)
					mt.emission_energy_multiplier = 3.2
	for c in n.get_children():
		_enhance_materials(c)

func _add_box_col(body: StaticBody3D, sz: Vector3, pos: Vector3, rot_x := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new(); bx.size = sz
	cs.shape = bx; cs.position = pos; cs.rotation.x = rot_x
	body.add_child(cs)

func _build_colliders() -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	add_child(sb)
	var fz := 0.32
	# Floor plinth + porch + gentle sloped ramp so player walks up onto porch smoothly without snagging!
	_add_box_col(sb, Vector3(9.8, fz, 9.8), Vector3(0.0, fz * 0.5, 0.55))
	_add_box_col(sb, Vector3(2.8, 0.14, 1.35), Vector3(0.0, fz * 0.40, 5.75), deg_to_rad(14.5))
	# Back TV wall (Blender +3.72 -> Godot -3.72)
	_add_box_col(sb, Vector3(9.6, 3.4, 0.28), Vector3(0.0, fz + 1.7, -3.72))
	# Front wall SPLIT around wide-open 1.65m doorway (Godot +3.30)
	_add_box_col(sb, Vector3(3.98, 3.4, 0.28), Vector3(-2.81, fz + 1.7, 3.30))
	_add_box_col(sb, Vector3(3.98, 3.4, 0.28), Vector3( 2.81, fz + 1.7, 3.30))
	# Side walls
	_add_box_col(sb, Vector3(0.28, 3.4, 7.6), Vector3(-4.67, fz + 1.7, -0.20))
	_add_box_col(sb, Vector3(0.28, 3.4, 7.6), Vector3( 4.67, fz + 1.7, -0.20))
	# Furniture colliders (low & clean so sofa/desk feel solid)
	_add_box_col(sb, Vector3(2.38, 0.72, 0.88), Vector3(0.0, fz + 0.36, 0.35))      # Sofa
	_add_box_col(sb, Vector3(1.42, 0.48, 0.78), Vector3(0.0, fz + 0.24, -0.95))     # Coffee desk
	_add_box_col(sb, Vector3(2.60, 0.52, 0.46), Vector3(0.0, fz + 0.26, -3.24))     # TV console
	# Porch pillars
	for px in [-4.4, -1.65, 1.65, 4.4]:
		_add_box_col(sb, Vector3(0.32, 2.8, 0.32), Vector3(px, fz + 1.4, 5.35))

func _build_lighting_and_probe() -> void:
	# Interior warm living-room illumination
	interior_light = OmniLight3D.new()
	interior_light.position = Vector3(0.0, 2.95, -0.55)
	interior_light.light_color = Color(1.0, 0.88, 0.68)
	interior_light.light_energy = 2.6
	interior_light.omni_range = 11.5
	interior_light.shadow_enabled = not OS.has_feature("web")
	add_child(interior_light)

	# Porch lamp (glows warmly outside front door!)
	porch_light = OmniLight3D.new()
	porch_light.position = Vector3(0.0, 2.95, 4.45)
	porch_light.light_color = Color(1.0, 0.84, 0.55)
	porch_light.light_energy = 2.2
	porch_light.omni_range = 9.0
	add_child(porch_light)

	# ReflectionProbe for IBL & realistic glossy floor reflections inside Rakesh's house!
	var rp := ReflectionProbe.new()
	rp.position = Vector3(0.0, 2.0, -0.25)
	rp.size = Vector3(9.8, 4.2, 7.8)
	rp.interior = true
	rp.ambient_mode = ReflectionProbe.AMBIENT_ENVIRONMENT
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	rp.intensity = 1.05
	add_child(rp)

func _build_interior_dust_particles() -> void:
	var p := GPUParticles3D.new()
	p.position = Vector3(0.0, 2.1, -0.5)
	p.amount = 48
	p.lifetime = 6.5
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(3.8, 1.3, 2.8)
	pm.gravity = Vector3(0.0, -0.02, 0.0)
	pm.initial_velocity_min = 0.04
	pm.initial_velocity_max = 0.14
	pm.direction = Vector3(1.0, 0.2, 0.3)
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	pm.color = Color(1.0, 0.92, 0.72, 0.45)
	p.process_material = pm
	var qm := QuadMesh.new(); qm.size = Vector2(0.032, 0.032)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.albedo_color = Color(1.0, 0.94, 0.74, 0.55)
	qm.material = dm
	p.draw_pass_1 = qm
	add_child(p)

func _build_interact_zone(nm: String, pos: Vector3, rad: float, kind: String) -> void:
	var area := Area3D.new()
	area.name = nm
	area.position = pos
	area.collision_layer = 0
	area.collision_mask = 2
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new(); sp.radius = rad
	cs.shape = sp; area.add_child(cs)
	var proxy := Node.new()
	proxy.set_script(preload("res://scripts/village/house_interact_proxy.gd"))
	proxy.house = self
	proxy.kind = kind
	area.add_child(proxy)
	area.body_entered.connect(func(b):
		if b.has_method("set_active_interactable"):
			b.set_active_interactable(proxy, get_prompt(kind))
	)
	area.body_exited.connect(func(b):
		if b.has_method("set_active_interactable") and not is_sitting_on_sofa:
			b.set_active_interactable(null, "")
	)
	add_child(area)

func get_prompt(kind: String) -> String:
	if kind == "sofa":
		if is_sitting_on_sofa:
			return I18n.t("hud.sofa_stand")
		return I18n.t("hud.sofa_sit")
	elif kind == "remote":
		if not has_remote:
			return I18n.t("hud.remote_pickup")
		return I18n.t("hud.tv_open")
	return ""

func interact_kind(player: Node3D, kind: String) -> void:
	if kind == "remote":
		if not has_remote:
			has_remote = true
			if remote_node:
				remote_node.visible = false
			GameState.toast_requested.emit(I18n.t("hud.remote_picked"))
		tv_menu_requested.emit(has_remote)
		return
	elif kind == "sofa":
		if is_sitting_on_sofa:
			stand_up_from_sofa()
		else:
			sit_on_sofa(player)

func sit_on_sofa(player: Node3D) -> void:
	is_sitting_on_sofa = true
	seated_player = player
	prev_player_pos = player.global_position
	prev_player_rot = player.model_root.rotation.y if player.model_root else 0.0
	player.controls_locked = true
	player.sitting_mode = true
	player.collision_layer = 0
	player.collision_mask = 0
	var world_sit := to_global(sofa_sit_local)
	player.global_position = world_sit
	# Face TV (-Z in house local frame -> PI relative to house basis!)
	if player.model_root:
		player.model_root.rotation.y = rotation.y + PI
	if player.has_method("_play_anim"):
		player._play_anim("Sit", 0.2)
	if sofa_watch_cam:
		# Cozy living-room framing showing Rakesh seated on sofa + coffee desk + FULL 55" Smart TV!
		sofa_watch_cam.position = Vector3(0.52, 1.66, 1.15)
		sofa_watch_cam.look_at(to_global(Vector3(-0.06, 1.68, -3.435)), Vector3.UP)
		sofa_watch_cam.make_current()
	# Automatically pop up Smart TV Video selector when seated!
	tv_menu_requested.emit(has_remote)

func stand_up_from_sofa() -> void:
	if not is_sitting_on_sofa or not seated_player:
		return
	var p := seated_player
	p.global_position = prev_player_pos
	if p.model_root:
		p.model_root.rotation.y = prev_player_rot
	p.collision_layer = 2
	p.collision_mask = 1
	p.controls_locked = false
	p.sitting_mode = false
	if p.camera:
		p.camera.make_current()
	if p.has_method("_play_anim"):
		p._play_anim("Idle", 0.2)
	is_sitting_on_sofa = false
	seated_player = null

func play_video(key: String) -> void:
	if not has_remote:
		GameState.toast_requested.emit(I18n.t("hud.tv_need_remote"))
		return
	current_video_key = key
	var title_kn := I18n.t("hud.tv_video_1") if key == "village_story" else I18n.t("hud.tv_video_2")
	# Desktop: play real .ogv directly on the glowing 3D TV screen mesh!
	if not OS.has_feature("web"):
		var ogv_path := "res://assets/videos/" + key + ".ogv"
		if ResourceLoader.exists(ogv_path):
			var stream := load(ogv_path) as VideoStream
			if stream and video_player:
				video_player.stream = stream
				video_player.play()
				if interior_light: interior_light.light_energy = 1.05
				video_state_changed.emit(title_kn, true)
				return
		GameState.toast_requested.emit("ವೀಡಿಯೊ ಫೈಲ್ ಲಭ್ಯವಿಲ್ಲ: " + ogv_path)
	else:
		# Web / Android: stream decoded H.264 MP4 frames strictly INSIDE the 3D TV screen bezel (NO popup window!)
		var mp4_url := "videos/" + key + ".mp4"
		JavaScriptBridge.eval("window.rakeshPlayTV && window.rakeshPlayTV('" + mp4_url + "');", true)
		web_tv_playing = true
		web_tv_poll = 0.0
		if interior_light: interior_light.light_energy = 1.05
		video_state_changed.emit(title_kn, true)

func stop_video() -> void:
	if video_player and video_player.is_playing():
		video_player.stop()
	if tv_mat:
		tv_mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		tv_mat.albedo_texture = null
		tv_mat.emission_texture = null
		tv_mat.emission_enabled = true
		tv_mat.albedo_color = Color(0.06, 0.08, 0.12)
		tv_mat.emission = Color(0.08, 0.12, 0.22)
		tv_mat.emission_energy_multiplier = 0.45
	if interior_light: interior_light.light_energy = 2.6
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.rakeshStopTV && window.rakeshStopTV();", true)
	web_tv_playing = false
	current_video_key = ""
	video_state_changed.emit("", false)

func update_time_of_day(tod: int) -> void:
	if porch_light:
		porch_light.light_energy = 4.2 if tod == 3 else (3.0 if tod == 2 else 1.2)
	if interior_light and current_video_key == "":
		interior_light.light_energy = 3.2 if tod >= 2 else 2.2

func _process(delta: float) -> void:
	# Smoothly spin ceiling fan inside living room
	if fan_node:
		fan_node.rotate_y(delta * 4.8)
	# Stream live video frames strictly inside the 3D TV Screen mesh (Desktop .ogv & Web/Android MP4)!
	# Unshaded backlit screen keeps natural colors strictly inside TV bezel with zero white blowout or popup window!
	if video_player and video_player.is_playing() and tv_mat:
		var tex := video_player.get_video_texture()
		if tex:
			_apply_tv_texture(tex)
	elif web_tv_playing and OS.has_feature("web") and tv_mat:
		web_tv_poll += delta
		if web_tv_poll >= 0.066:
			web_tv_poll = 0.0
			var still_on := bool(JavaScriptBridge.eval("!!window.rakeshTVPlaying", true))
			if not still_on:
				stop_video()
			else:
				var b64 := str(JavaScriptBridge.eval("window.rakeshGrabTVFrame ? window.rakeshGrabTVFrame() : ''", true))
				if b64.length() > 64:
					var raw := Marshalls.base64_to_raw(b64)
					if not web_tv_img:
						web_tv_img = Image.new()
					if web_tv_img.load_jpg_from_buffer(raw) == OK:
						if not web_tv_tex or web_tv_tex.get_size() != Vector2(web_tv_img.get_width(), web_tv_img.get_height()):
							web_tv_tex = ImageTexture.create_from_image(web_tv_img)
						else:
							web_tv_tex.update(web_tv_img)
						_apply_tv_texture(web_tv_tex)

func _apply_tv_texture(tex: Texture2D) -> void:
	if not tv_mat or not tex:
		return
	tv_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tv_mat.emission_enabled = false
	tv_mat.albedo_color = Color(0.94, 0.94, 0.94)
	tv_mat.albedo_texture = tex
	tv_mat.emission_texture = null
