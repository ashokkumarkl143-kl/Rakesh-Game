extends CharacterBody3D
## Drivable Indian 125cc commuter motorcycle between Siddanahalli & Puravara!
## Forward axis in Godot (from Blender -Y -> glTF +Z): +Z!
## Keeps Rakesh VISIBLE, seated on RiderSeat playing Ride_Bike, with smooth mouse & touch orbit camera!

@export var model_path := "res://assets/vehicles/motorcycle_hero.glb"
var driver: Node3D = null
var speed := 0.0
var max_speed := 16.5
var cam_pivot: Node3D
var spring_arm: SpringArm3D
var camera: Camera3D
var rider_seat: Node3D
var wheel_f: Node3D
var wheel_r: Node3D
var engine_sfx: AudioStreamPlayer
var interact_area: Area3D
var cam_yaw := 0.0
var cam_pitch := -0.18
var bike_mesh_root: Node3D = null
var dust_particles: GPUParticles3D = null
var headlight_spot: SpotLight3D = null

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.58, 1.15, 1.88)
	col.shape = box
	col.position = Vector3(0, 0.58, 0)
	add_child(col)

	var packed := load(model_path) as PackedScene
	if packed:
		bike_mesh_root = packed.instantiate() as Node3D
		add_child(bike_mesh_root)
		wheel_f = _find_node(bike_mesh_root, "Wheel_F")
		wheel_r = _find_node(bike_mesh_root, "Wheel_R")

	# RiderSeat anchor EXACTLY matches Blender (0.0, 0.28, 0.0) -> Godot (0.0, 0.0, -0.28)!
	rider_seat = Node3D.new()
	rider_seat.name = "RiderSeat"
	rider_seat.position = Vector3(0.0, 0.0, -0.28)
	add_child(rider_seat)

	# Smooth orbitable third-person chase camera showing Rakesh seated on the bike + road ahead!
	cam_pivot = Node3D.new()
	cam_pivot.position = Vector3(0, 1.48, -0.12)
	add_child(cam_pivot)

	spring_arm = SpringArm3D.new()
	spring_arm.spring_length = 4.15
	spring_arm.margin = 0.28
	spring_arm.collision_mask = 1
	spring_arm.rotation.x = cam_pitch
	cam_pivot.add_child(spring_arm)

	camera = Camera3D.new()
	camera.fov = 60.0
	camera.near = 0.08
	camera.far = 1400.0
	spring_arm.add_child(camera)
	# Look forward along +Z (bike front!) by rotating pivot PI around Y so camera sits at -Z behind rider
	cam_pivot.rotation.y = PI

	interact_area = Area3D.new()
	interact_area.collision_layer = 0
	interact_area.collision_mask = 2
	var sh := CollisionShape3D.new()
	var sp := SphereShape3D.new(); sp.radius = 2.8
	sh.shape = sp; sh.position = Vector3(0, 0.7, 0)
	interact_area.add_child(sh)
	interact_area.body_entered.connect(func(b):
		if not driver and b.has_method("set_active_interactable"):
			b.set_active_interactable(self, I18n.t("hud.vehicle_enter"))
	)
	interact_area.body_exited.connect(func(b):
		if not driver and b.has_method("set_active_interactable"):
			b.set_active_interactable(null, "")
	)
	add_child(interact_area)

	engine_sfx = AudioStreamPlayer.new()
	if ResourceLoader.exists("res://assets/audio/vehicle_engine.wav"):
		var s := load("res://assets/audio/vehicle_engine.wav") as AudioStreamWAV
		if s:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_end = int(s.get_length() * s.mix_rate)
			engine_sfx.stream = s
	engine_sfx.volume_db = -14.0
	add_child(engine_sfx)

	# GPU Exhaust Smoke & Rear Tire Dust Trail Particles!
	dust_particles = GPUParticles3D.new()
	dust_particles.position = Vector3(0.0, 0.22, -0.82)
	dust_particles.amount = 36
	dust_particles.lifetime = 0.85
	dust_particles.emitting = false
	var dpm := ParticleProcessMaterial.new()
	dpm.direction = Vector3(0.0, 0.35, -1.0)
	dpm.spread = 28.0
	dpm.initial_velocity_min = 0.6
	dpm.initial_velocity_max = 1.6
	dpm.gravity = Vector3(0.0, 0.35, 0.0)
	dpm.scale_min = 0.14
	dpm.scale_max = 0.38
	dpm.color = Color(0.76, 0.62, 0.48, 0.42)
	dust_particles.process_material = dpm
	var dqm := QuadMesh.new(); dqm.size = Vector2(0.55, 0.55)
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.albedo_color = Color(0.80, 0.68, 0.54, 0.36)
	dqm.material = dmat
	dust_particles.draw_pass_1 = dqm
	add_child(dust_particles)

	# Emissive Motorcycle Headlight Beam (lights road ahead at Evening/Night!)
	headlight_spot = SpotLight3D.new()
	headlight_spot.position = Vector3(0.0, 0.90, 0.68)
	headlight_spot.rotation_degrees = Vector3(-12, 180, 0)
	headlight_spot.light_color = Color(1.0, 0.94, 0.78)
	headlight_spot.light_energy = 3.2
	headlight_spot.spot_range = 24.0
	headlight_spot.spot_angle = 36.0
	headlight_spot.visible = false
	add_child(headlight_spot)

func _find_node(n: Node, part: String) -> Node3D:
	if n is Node3D and n.name == part:
		return n
	for c in n.get_children():
		var r := _find_node(c, part)
		if r: return r
	return null

func interact(player: Node3D) -> void:
	if not driver and player.has_method("enter_vehicle"):
		player.enter_vehicle(self)

func set_driver(p: Node3D) -> void:
	driver = p
	if driver:
		cam_yaw = PI
		cam_pitch = -0.18
		cam_pivot.rotation.y = cam_yaw
		spring_arm.rotation.x = cam_pitch
		camera.make_current()
		if engine_sfx: engine_sfx.play()
	else:
		speed = 0.0
		if bike_mesh_root:
			bike_mesh_root.rotation.z = 0.0
		if rider_seat:
			rider_seat.rotation.z = 0.0
		if engine_sfx: engine_sfx.stop()

func add_look_delta(dx: float, dy: float, sens: float) -> void:
	cam_yaw -= dx * sens
	cam_pitch = clamp(cam_pitch - dy * sens, -0.62, 0.25)
	cam_pivot.rotation.y = cam_yaw
	spring_arm.rotation.x = cam_pitch

func _unhandled_input(event: InputEvent) -> void:
	if not driver:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens: float = float(SaveManager.settings.get("mouse_sensitivity", 0.0028))
		add_look_delta(event.relative.x, event.relative.y, sens)

func _physics_process(delta: float) -> void:
	if not driver:
		return
	# Combine desktop keyboard AND mobile virtual joystick/brake seamlessly!
	var throttle := Input.get_axis("move_backward", "move_forward")
	var steer := Input.get_axis("move_right", "move_left")
	var braking := Input.is_action_pressed("jump")
	if driver.has_method("get_touch_move"):
		var tm: Vector2 = driver.get_touch_move()
		if tm.length() > 0.08:
			throttle = clampf(-tm.y, -1.0, 1.0)
			steer = clampf(-tm.x, -1.0, 1.0)
		if driver.touch_brake:
			braking = true

	if braking:
		speed = move_toward(speed, 0.0, 24.0 * delta)
	elif absf(throttle) > 0.05:
		speed = clampf(speed + throttle * 11.5 * delta, -4.5, max_speed)
	else:
		speed = move_toward(speed, 0.0, 5.5 * delta)

	var lean := 0.0
	if absf(speed) > 0.35:
		var turn_rate := 1.95 * (1.0 if speed >= 0 else -1.0)
		rotation.y += steer * turn_rate * min(1.0, absf(speed) / 4.2) * delta
		lean = steer * min(1.0, absf(speed) / 10.0) * 0.22

	# Subtle natural bike + rider lean when cornering!
	if bike_mesh_root:
		bike_mesh_root.rotation.z = lerpf(bike_mesh_root.rotation.z, -lean, min(1.0, delta * 7.0))
	if rider_seat:
		rider_seat.rotation.z = lerpf(rider_seat.rotation.z, -lean, min(1.0, delta * 7.0))

	# Gently re-center chase camera behind rider while driving forward when user isn't actively orbiting
	if absf(speed) > 1.8:
		cam_yaw = lerp_angle(cam_yaw, PI, delta * 0.65)
		cam_pivot.rotation.y = cam_yaw

	# Forward vector in Godot matching Blender -Y -> glTF +Z!
	var fwd := Vector3(sin(rotation.y), 0, cos(rotation.y))
	velocity.x = fwd.x * speed
	velocity.z = fwd.z * speed
	if not is_on_floor():
		velocity.y -= 16.0 * delta
	move_and_slide()

	# Spin wheels realistically forward & modulate engine pitch
	var spin := speed / 0.307 * delta
	if wheel_f: wheel_f.rotate_x(spin)
	if wheel_r: wheel_r.rotate_x(spin)
	if engine_sfx:
		engine_sfx.pitch_scale = lerpf(0.85, 2.25, absf(speed) / max_speed)
	if dust_particles:
		dust_particles.emitting = absf(speed) > 1.8
	if headlight_spot:
		var tod := int(SaveManager.settings.get("time_of_day", 0))
		headlight_spot.visible = (tod >= 2)
