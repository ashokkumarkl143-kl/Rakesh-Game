extends CharacterBody3D
## Third-person realistic player controller for Rakesh (ರಾಕೇಶ್)
## Supports BOTH Desktop (WASD, Mouse, Shift, Space, E, M, ESC) AND Android/Mobile Touch Controls!
## Keeps Rakesh VISIBLE seated on the motorcycle playing Ride_Bike when riding!

signal interact_prompt_changed(text: String)
signal village_changed(village_kn: String)
signal stamina_changed(val: float)
signal vehicle_mode_changed(in_vehicle: bool)

const WALK_SPEED := 2.15
const RUN_SPEED := 5.20
const SPRINT_SPEED := 7.65
const ACCEL := 9.0
const DECEL := 11.0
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
var sitting_mode := false

# Mobile / Touch inputs driven by hud_controller.gd virtual controls
var touch_move := Vector2.ZERO
var touch_sprint := false
var touch_jump_queued := false
var touch_brake := false
var is_touch_device := false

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

func _detect_touch() -> bool:
	if DisplayServer.is_touchscreen_available():
		return true
	if OS.has_feature("web"):
		var res = JavaScriptBridge.eval("('ontouchstart' in window) || (navigator.maxTouchPoints > 0)", true)
		if bool(res):
			return true
	return false

func _ready() -> void:
	is_touch_device = _detect_touch()
	collision_layer = 2
	collision_mask = 1
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.72
	col.shape = cap
	col.position = Vector3(0, 0.86, 0)
	add_child(col)

	# Load upgraded Rakesh GLB exported from Blender 5.3.1 (13 animations incl. Ride_Bike!)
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
	spring_arm.spring_length = 3.25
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
	cam_pivot.rotation.y = cam_yaw

	sfx_step_soil = _mk_sfx("res://assets/audio/footstep_soil.wav", -10.0)
	sfx_step_road = _mk_sfx("res://assets/audio/footstep_road.wav", -11.0)
	sfx_jump = _mk_sfx("res://assets/audio/jump.wav", -10.0)
	sfx_land = _mk_sfx("res://assets/audio/land.wav", -8.0)

	if not is_touch_device:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func get_touch_move() -> Vector2:
	return touch_move

func trigger_interact() -> void:
	if controls_locked:
		return
	if in_vehicle and current_vehicle:
		exit_vehicle()
	elif active_interactable and active_interactable.has_method("interact"):
		interact_timer = 0.65
		active_interactable.interact(self)

func trigger_jump_or_brake(pressed: bool) -> void:
	if in_vehicle:
		touch_brake = pressed
	elif pressed:
		touch_jump_queued = true

func add_look_delta(dx: float, dy: float) -> void:
	var sens: float = float(SaveManager.settings.get("mouse_sensitivity", 0.0028))
	if in_vehicle and current_vehicle and current_vehicle.has_method("add_look_delta"):
		current_vehicle.add_look_delta(dx, dy, sens)
		return
	cam_yaw -= dx * sens
	cam_pitch = clamp(cam_pitch - dy * sens, -0.78, 0.42)
	cam_pivot.rotation.y = cam_yaw
	spring_arm.rotation.x = cam_pitch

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
				if "eyebrow" in mname:
					mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					mat.alpha_scissor_threshold = 0.18
					mat.cull_mode = BaseMaterial3D.CULL_DISABLED
					mat.roughness = 0.72
					mat.metallic_specular = 0.18
				elif "hair" in mname or "eyelash" in mname:
					mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					mat.alpha_scissor_threshold = 0.30
					mat.cull_mode = BaseMaterial3D.CULL_DISABLED
					mat.roughness = 0.62
					mat.metallic_specular = 0.28
				elif "skin" in mname:
					mat.roughness = 0.74
					mat.metallic_specular = 0.18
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
	if not is_touch_device and event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		add_look_delta(event.relative.x, event.relative.y)
	elif event.is_action_pressed("interact"):
		trigger_interact()

func enter_vehicle(veh: Node3D) -> void:
	in_vehicle = true
	current_vehicle = veh
	collision_layer = 0
	collision_mask = 0
	# KEEP Rakesh VISIBLE and attach ModelRoot squarely onto the motorcycle RiderSeat!
	visible = true
	var seat: Node3D = veh.get_node_or_null("RiderSeat")
	if seat and model_root:
		model_root.reparent(seat, false)
		model_root.position = Vector3.ZERO
		model_root.rotation = Vector3.ZERO
		model_root.scale = Vector3.ONE
		model_root.visible = true
	_play_anim("Ride_Bike", 0.15)
	if veh.has_method("set_driver"):
		veh.set_driver(self)
	interact_prompt_changed.emit(I18n.t("hud.vehicle_exit"))
	vehicle_mode_changed.emit(true)

func exit_vehicle() -> void:
	if not current_vehicle:
		return
	var bike := current_vehicle
	var exit_pos := bike.global_position + bike.global_transform.basis.x * 1.35
	exit_pos.y += 0.35
	if bike.has_method("set_driver"):
		bike.set_driver(null)
	# Reparent ModelRoot cleanly back to RakeshPlayer!
	if model_root:
		model_root.reparent(self, false)
		model_root.position = Vector3.ZERO
		model_root.rotation = Vector3(0, bike.rotation.y, 0)
		model_root.scale = Vector3.ONE
	global_position = exit_pos
	velocity = Vector3.ZERO
	visible = true
	collision_layer = 2
	collision_mask = 1
	in_vehicle = false
	current_vehicle = null
	touch_brake = false
	cam_yaw = bike.rotation.y + PI
	cam_pivot.rotation.y = cam_yaw
	camera.make_current()
	_play_anim("Idle", 0.18)
	interact_prompt_changed.emit("")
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
	# Natural blinking even while riding the motorcycle!
	blink_timer -= delta
	if face_mesh and blink_timer <= 0.0:
		var bi := face_mesh.find_blend_shape_by_name("Blink")
		if bi >= 0:
			face_mesh.set_blend_shape_value(bi, 1.0 if blink_timer > -0.14 else 0.0)
		if blink_timer < -0.16:
			blink_timer = randf_range(2.8, 5.4)

	if in_vehicle and current_vehicle:
		global_position = current_vehicle.global_position
		_play_anim("Ride_Bike", 0.15)
		_update_village_zone()
		return

	if controls_locked:
		velocity.x = move_toward(velocity.x, 0.0, DECEL * delta)
		velocity.z = move_toward(velocity.z, 0.0, DECEL * delta)
		if sitting_mode:
			_play_anim("Sit", 0.18)
			return
		if not is_on_floor(): velocity.y -= GRAVITY * delta
		move_and_slide()
		if talk_mode: _play_anim("Talk", 0.2)
		else: _play_anim("Idle", 0.2)
		return

	# Combine keyboard WASD + mobile virtual joystick smoothly!
	var inp := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	if touch_move.length() > 0.06:
		inp = touch_move
	var forward := Vector3(-sin(cam_yaw), 0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0, -sin(cam_yaw))
	var dir := (right * inp.x - forward * inp.y)
	if dir.length() > 1.0:
		dir = dir.normalized()

	var want_run := (Input.is_action_pressed("sprint") or touch_sprint or touch_move.length() > 0.78) and dir.length() > 0.1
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
		touch_jump_queued = false
	elif Input.is_action_just_pressed("jump") or touch_jump_queued:
		touch_jump_queued = false
		velocity.y = JUMP_VEL
		if sfx_jump: sfx_jump.play()
		_play_anim("Jump", 0.12)

	move_and_slide()

	var on_floor := is_on_floor()
	if on_floor and not was_on_floor:
		landing_timer = 0.25
		if sfx_land: sfx_land.play()
	was_on_floor = on_floor
	if landing_timer > 0.0: landing_timer -= delta
	if interact_timer > 0.0: interact_timer -= delta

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
	if in_vehicle:
		return
	active_interactable = node
	interact_prompt_changed.emit(prompt_text)

func _play_anim(name: String, blend: float = 0.18) -> void:
	if not anim_player or last_anim == name:
		return
	var target := name
	if not anim_player.has_animation(target):
		for an in anim_player.get_animation_list():
			if an.to_lower().contains(name.to_lower()):
				target = an
				break
	if anim_player.has_animation(target):
		var anim := anim_player.get_animation(target)
		if name in ["Idle", "Walk", "Run", "Sprint", "Sit", "Ride_Bike", "Talk"]:
			anim.loop_mode = Animation.LOOP_LINEAR
		anim_player.play(target, blend)
		last_anim = name
