extends CharacterBody3D
## Third-person realistic player controller for Rakesh (ರಾಕೇಶ್)
## Controls: WASD move, Mouse camera orbit, Shift run/sprint, Space jump, E interact, ESC pause, M map.

signal interact_prompt_changed(text: String)
signal village_changed(village_kn: String)
signal stamina_changed(val: float)
signal vehicle_mode_changed(in_vehicle: bool)

const WALK_SPEED := 2.05
const RUN_SPEED := 5.15
const SPRINT_SPEED := 7.60
const ACCEL := 8.5
const DECEL := 10.5
const JUMP_VEL := 5.1
const GRAVITY := 14.5

var cam_yaw := 0.0
var cam_pitch := -0.18
var stamina := 100.0
var controls_locked := false
var in_vehicle := false
var current_vehicle: Node3D = null
var active_interactable: Node = null
var current_village_key := "siddanahalli"
var was_on_floor := true
var landing_timer := 0.0
var interact_timer := 0.0
var footstep_timer := 0.0
var talk_mode := false

var model_root: Node3D
var anim_player: AnimationPlayer
var spring_arm: SpringArm3D
var cam_pivot: Node3D
var camera: Camera3D
var sfx_step_soil: AudioStreamPlayer
var sfx_step_road: AudioStreamPlayer
var sfx_jump: AudioStreamPlayer
var sfx_land: AudioStreamPlayer
var last_anim := ""
var blink_timer := 3.0
var face_mesh: MeshInstance3D = null

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.72
	col.shape = cap
	col.position = Vector3(0, 0.86, 0)
	add_child(col)

	# Load photorealistic Rakesh GLB exported from Blender 5.3.1
	model_root = Node3D.new()
	model_root.name = "ModelRoot"
	add_child(model_root)
	var packed := load("res://assets/characters/Rakesh.glb") as PackedScene
	if packed:
		var inst := packed.instantiate()
		model_root.add_child(inst)
		anim_player = _find_anim_player(inst)
		face_mesh = _find_body_mesh(inst)
		_tune_materials_for_realism(inst)
		if anim_player:
			_play_anim("Idle", 0.2)

	# Third-person SpringArm camera with collision avoidance
	cam_pivot = Node3D.new()
	cam_pivot.position = Vector3(0, 1.48, 0)
	add_child(cam_pivot)

	spring_arm = SpringArm3D.new()
	spring_arm.spring_length = 3.35
	spring_arm.margin = 0.28
	spring_arm.collision_mask = 1
	spring_arm.rotation.x = cam_pitch
	cam_pivot.add_child(spring_arm)

	camera = Camera3D.new()
	camera.fov = 58.0
	camera.near = 0.08
	camera.far = 1400.0
	spring_arm.add_child(camera)
	camera.make_current()

	# Audio players
	sfx_step_soil = _mk_sfx("res://assets/audio/footstep_soil.wav", -10.0)
	sfx_step_road = _mk_sfx("res://assets/audio/footstep_road.wav", -11.0)
	sfx_jump = _mk_sfx("res://assets/audio/jump.wav", -10.0)
	sfx_land = _mk_sfx("res://assets/audio/land.wav", -8.0)

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _mk_sfx(path: String, vol_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	if ResourceLoader.exists(path):
		p.stream = load(path)
	p.volume_db = vol_db
	add_child(p)
	return p

func _find_anim_player(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r := _find_anim_player(c)
		if r: return r
	return null

func _find_body_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D and n.name.contains("Body"):
		return n
	for c in n.get_children():
		var r := _find_body_mesh(c)
		if r: return r
	return null

func _tune_materials_for_realism(n: Node) -> void:
	if n is MeshInstance3D and n.mesh:
		for s in range(n.mesh.get_surface_count()):
			var mat: Material = n.get_active_material(s)
			if mat is BaseMaterial3D:
				var mname: String = mat.resource_name.to_lower()
				if "hair" in mname or "eyebrow" in mname or "eyelash" in mname:
					mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					mat.alpha_scissor_threshold = 0.35
					mat.cull_mode = BaseMaterial3D.CULL_DISABLED
					mat.roughness = 0.82
					mat.metallic_specular = 0.16
				elif "skin" in mname:
					mat.roughness = 0.80
					mat.metallic_specular = 0.16
					mat.roughness_texture = null
				elif "eye" in mname:
					mat.roughness = 0.05
					mat.clearcoat_enabled = true
					mat.clearcoat = 1.0
					mat.clearcoat_roughness = 0.03
	for c in n.get_children():
		_tune_materials_for_realism(c)

func _unhandled_input(event: InputEvent) -> void:
	if controls_locked:
		return
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens: float = float(SaveManager.settings.get("mouse_sensitivity", 0.0028))
		cam_yaw -= event.relative.x * sens
		cam_pitch = clamp(cam_pitch - event.relative.y * sens, -0.78, 0.42)
		cam_pivot.rotation.y = cam_yaw
		spring_arm.rotation.x = cam_pitch
	elif event.is_action_pressed("interact"):
		if in_vehicle and current_vehicle:
			exit_vehicle()
		elif active_interactable and active_interactable.has_method("interact"):
			interact_timer = 0.65
			active_interactable.interact(self)

func enter_vehicle(veh: Node3D) -> void:
	in_vehicle = true
	current_vehicle = veh
	visible = false
	collision_layer = 0
	if veh.has_method("set_driver"):
		veh.set_driver(self)
	vehicle_mode_changed.emit(true)

func exit_vehicle() -> void:
	if not current_vehicle:
		return
	var exit_pos := current_vehicle.global_position + current_vehicle.global_transform.basis.x * -1.45
	exit_pos.y += 0.6
	if current_vehicle.has_method("set_driver"):
		current_vehicle.set_driver(null)
	global_position = exit_pos
	velocity = Vector3.ZERO
	visible = true
	collision_layer = 2
	in_vehicle = false
	current_vehicle = null
	camera.make_current()
	vehicle_mode_changed.emit(false)

func set_talk_mode(enabled: bool) -> void:
	talk_mode = enabled
	controls_locked = enabled
	if enabled:
		_play_anim("Talk", 0.2)
		if face_mesh and face_mesh.get_blend_shape_count() > 0:
			var idx := face_mesh.find_blend_shape_by_name("Smile")
			if idx >= 0: face_mesh.set_blend_shape_value(idx, 0.45)
	else:
		if face_mesh:
			var idx := face_mesh.find_blend_shape_by_name("Smile")
			if idx >= 0: face_mesh.set_blend_shape_value(idx, 0.0)

func _physics_process(delta: float) -> void:
	# Natural blinking & subtle living expressions
	blink_timer -= delta
	if face_mesh and blink_timer <= 0.0:
		var bi := face_mesh.find_blend_shape_by_name("Blink")
		if bi >= 0:
			face_mesh.set_blend_shape_value(bi, 1.0 if blink_timer > -0.14 else 0.0)
		if blink_timer < -0.16:
			blink_timer = randf_range(2.8, 5.4)

	if in_vehicle and current_vehicle:
		global_position = current_vehicle.global_position
		_update_village_zone()
		return

	if controls_locked:
		velocity.x = move_toward(velocity.x, 0.0, DECEL * delta)
		velocity.z = move_toward(velocity.z, 0.0, DECEL * delta)
		if not is_on_floor(): velocity.y -= GRAVITY * delta
		move_and_slide()
		if talk_mode: _play_anim("Talk", 0.2)
		else: _play_anim("Idle", 0.2)
		return

	# Movement input relative to camera yaw
	var inp := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var forward := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	var dir := (right * inp.x - forward * inp.y)
	if dir.length() > 1.0:
		dir = dir.normalized()

	var want_run := Input.is_action_pressed("sprint") and dir.length() > 0.1
	var target_speed := WALK_SPEED
	if want_run and stamina > 4.0:
		target_speed = RUN_SPEED if stamina < 72.0 else SPRINT_SPEED
		stamina = max(0.0, stamina - delta * 14.0)
	else:
		stamina = min(100.0, stamina + delta * 18.0)
	stamina_changed.emit(stamina)

	var h_vel := Vector3(velocity.x, 0, velocity.z)
	if dir.length() > 0.05:
		h_vel = h_vel.move_toward(dir * target_speed, ACCEL * delta)
		var target_rot := atan2(dir.x, dir.z)
		model_root.rotation.y = lerp_angle(model_root.rotation.y, target_rot, min(1.0, delta * 9.5))
	else:
		h_vel = h_vel.move_toward(Vector3.ZERO, DECEL * delta)

	velocity.x = h_vel.x
	velocity.z = h_vel.z

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VEL
		if sfx_jump: sfx_jump.play()
		_play_anim("Jump", 0.12)

	move_and_slide()

	# Detect landing
	var on_floor := is_on_floor()
	if on_floor and not was_on_floor:
		landing_timer = 0.25
		if sfx_land: sfx_land.play()
	was_on_floor = on_floor
	if landing_timer > 0.0: landing_timer -= delta
	if interact_timer > 0.0: interact_timer -= delta

	# Animation state selection
	var spd := Vector2(velocity.x, velocity.z).length()
	if not on_floor:
		_play_anim("Jump", 0.12)
	elif landing_timer > 0.0:
		_play_anim("Land", 0.08)
	elif interact_timer > 0.0:
		_play_anim("Interact", 0.12)
	elif spd > 6.2:
		_play_anim("Sprint", 0.16)
	elif spd > 3.1:
		_play_anim("Run", 0.18)
	elif spd > 0.25:
		_play_anim("Walk", 0.18)
	else:
		_play_anim("Idle", 0.22)

	# Footstep cadence SFX (road vs red soil)
	if on_floor and spd > 0.5:
		footstep_timer -= delta * (spd / 2.2)
		if footstep_timer <= 0.0:
			footstep_timer = 0.42
			var on_road := absf(global_position.z - _road_z_approx(global_position.x)) < 3.6
			if on_road and sfx_step_road:
				sfx_step_road.pitch_scale = randf_range(0.92, 1.08)
				sfx_step_road.play()
			elif sfx_step_soil:
				sfx_step_soil.pitch_scale = randf_range(0.88, 1.12)
				sfx_step_soil.play()
	else:
		footstep_timer = 0.12

	_update_village_zone()

func _road_z_approx(x: float) -> float:
	# Connects Siddanahalli (-324, 11) through mid-road (-18) to Puravara (+348, -28)
	return lerpf(11.0, -28.0, clampf((x + 324.0) / 672.0, 0.0, 1.0))

func _update_village_zone() -> void:
	var new_key := "connecting_road"
	if global_position.x < -140.0:
		new_key = "siddanahalli"
	elif global_position.x > 165.0:
		new_key = "puravara"
	elif absf(global_position.x) < 65.0 and global_position.z > 10.0 and global_position.z < 95.0:
		new_key = "sports_ground"
	if new_key != current_village_key:
		current_village_key = new_key
		village_changed.emit(I18n.t("villages." + new_key, ""))

func set_active_interactable(node: Node, prompt_text: String) -> void:
	active_interactable = node
	interact_prompt_changed.emit(prompt_text)

func _play_anim(name: String, blend: float = 0.18) -> void:
	if not anim_player or last_anim == name:
		return
	var target := name
	if not anim_player.has_animation(target):
		# Try fuzzy match (Blender NLA track export sometimes appends prefix/suffix)
		for an in anim_player.get_animation_list():
			if an.to_lower().contains(name.to_lower()):
				target = an
				break
	if anim_player.has_animation(target):
		var anim := anim_player.get_animation(target)
		if name in ["Idle", "Walk", "Run", "Sprint", "Sit", "Talk"]:
			anim.loop_mode = Animation.LOOP_LINEAR
		anim_player.play(target, blend)
		last_anim = name
