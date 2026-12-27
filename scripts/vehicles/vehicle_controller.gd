extends CharacterBody3D
## Drivable rural Indian 125cc motorcycle between Siddanahalli & Puravara!

@export var model_path := "res://assets/vehicles/motorcycle_hero.glb"
var driver: Node3D = null
var speed := 0.0
var max_speed := 15.5
var steer_angle := 0.0
var cam_pivot: Node3D
var camera: Camera3D
var wheel_f: Node3D
var wheel_r: Node3D
var engine_sfx: AudioStreamPlayer
var interact_area: Area3D
var height_fn: Callable

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.55, 1.15, 1.85)
	col.shape = box
	col.position = Vector3(0, 0.58, 0)
	add_child(col)

	var packed := load(model_path) as PackedScene
	if packed:
		var inst := packed.instantiate()
		add_child(inst)
		wheel_f = _find_node(inst, "Wheel_F")
		wheel_r = _find_node(inst, "Wheel_R")

	cam_pivot = Node3D.new()
	cam_pivot.position = Vector3(0, 1.8, 0)
	add_child(cam_pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0, 1.1, 4.8)
	camera.rotation_degrees = Vector3(-11, 0, 0)
	camera.fov = 62.0
	camera.far = 1400.0
	cam_pivot.add_child(camera)

	interact_area = Area3D.new()
	interact_area.collision_layer = 0
	interact_area.collision_mask = 2
	var sh := CollisionShape3D.new()
	var sp := SphereShape3D.new(); sp.radius = 2.6
	sh.shape = sp; sh.position = Vector3(0, 0.7, 0)
	interact_area.add_child(sh)
	interact_area.body_entered.connect(func(b):
		if not driver and b.has_method("set_active_interactable"):
			b.set_active_interactable(self, I18n.t("hud.vehicle_enter"))
	)
	interact_area.body_exited.connect(func(b):
		if b.has_method("set_active_interactable"):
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
		camera.make_current()
		if engine_sfx: engine_sfx.play()
	else:
		speed = 0.0
		if engine_sfx: engine_sfx.stop()

func _physics_process(delta: float) -> void:
	if not driver:
		return
	var throttle := Input.get_axis("move_backward", "move_forward")
	var steer := Input.get_axis("move_right", "move_left")
	if Input.is_action_pressed("jump"): # Space = brake
		speed = move_toward(speed, 0.0, 22.0 * delta)
	elif absf(throttle) > 0.05:
		speed = clampf(speed + throttle * 11.0 * delta, -4.0, max_speed)
	else:
		speed = move_toward(speed, 0.0, 5.5 * delta)

	if absf(speed) > 0.35:
		var turn_rate := 1.85 * (1.0 if speed >= 0 else -1.0)
		rotation.y += steer * turn_rate * min(1.0, absf(speed) / 4.5) * delta

	var fwd := Vector3(-sin(rotation.y), 0, -cos(rotation.y))
	velocity.x = fwd.x * speed
	velocity.z = fwd.z * speed
	if not is_on_floor():
		velocity.y -= 16.0 * delta
	move_and_slide()

	# Spin wheels realistically & modulate engine pitch
	var spin := speed / 0.31 * delta
	if wheel_f: wheel_f.rotate_x(-spin)
	if wheel_r: wheel_r.rotate_x(-spin)
	if engine_sfx:
		engine_sfx.pitch_scale = lerpf(0.85, 2.25, absf(speed) / max_speed)
