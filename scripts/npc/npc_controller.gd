extends Node3D
## Realistic animated village NPC with Kannada interaction area, wandering path, and mission dialogues.

@export var npc_id := "shivanna"
@export var model_path := "res://assets/characters/npc_shivanna.glb"
@export var wander_radius := 0.0

var anim_player: AnimationPlayer
var interact_area: Area3D
var player_in_range: Node = null
var name_label: Label3D
var home_pos: Vector3
var wander_target: Vector3
var wander_timer := 3.0
var is_talking := false
var sfx_interact: AudioStreamPlayer

func _ready() -> void:
	home_pos = global_position
	wander_target = home_pos
	var packed := load(model_path) as PackedScene
	if packed:
		var inst := packed.instantiate()
		add_child(inst)
		anim_player = _find_anim(inst)
		_tune_mats(inst)
		if anim_player:
			_play_anim("Idle")

	# Crisp Kannada HarfBuzz name badge above NPC
	var npc_data := I18n.get_npc(npc_id)
	name_label = Label3D.new()
	name_label.text = str(npc_data.get("name", npc_id))
	name_label.font = I18n.font_bold
	name_label.font_size = 34
	name_label.pixel_size = 0.0045
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.position = Vector3(0, 2.08, 0)
	name_label.outline_size = 8
	name_label.modulate = Color(1.0, 0.96, 0.85)
	name_label.outline_modulate = Color(0.08, 0.06, 0.05)
	add_child(name_label)

	# Soft body collision cylinder
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.30; cap.height = 1.72
	col.shape = cap; col.position = Vector3(0, 0.86, 0)
	body.add_child(col)
	add_child(body)

	# Interaction trigger zone
	interact_area = Area3D.new()
	interact_area.collision_layer = 0
	interact_area.collision_mask = 2
	var trig := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 3.2
	trig.shape = sph; trig.position = Vector3(0, 0.9, 0)
	interact_area.add_child(trig)
	interact_area.body_entered.connect(_on_enter)
	interact_area.body_exited.connect(_on_exit)
	add_child(interact_area)

	sfx_interact = AudioStreamPlayer.new()
	if ResourceLoader.exists("res://assets/audio/interact.wav"):
		sfx_interact.stream = load("res://assets/audio/interact.wav")
	sfx_interact.volume_db = -8.0
	add_child(sfx_interact)

func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer: return n
	for c in n.get_children():
		var r := _find_anim(c)
		if r: return r
	return null

func _tune_mats(n: Node) -> void:
	if n is MeshInstance3D and n.mesh:
		for s in range(n.mesh.get_surface_count()):
			var mat: Material = n.get_active_material(s)
			if mat is BaseMaterial3D:
				if "hair" in mat.resource_name.to_lower():
					mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					mat.alpha_scissor_threshold = 0.35
					mat.cull_mode = BaseMaterial3D.CULL_DISABLED
				elif "eye" in mat.resource_name.to_lower():
					mat.roughness = 0.06
	for c in n.get_children():
		_tune_mats(c)

func _play_anim(name: String) -> void:
	if not anim_player: return
	var target := name
	if not anim_player.has_animation(target):
		for an in anim_player.get_animation_list():
			if an.to_lower().contains(name.to_lower()):
				target = an; break
	if anim_player.has_animation(target):
		var a := anim_player.get_animation(target)
		a.loop_mode = Animation.LOOP_LINEAR
		anim_player.play(target, 0.2)

func _on_enter(b: Node) -> void:
	if b.has_method("set_active_interactable"):
		player_in_range = b
		b.set_active_interactable(self, I18n.t("hud.interact"))

func _on_exit(b: Node) -> void:
	if b == player_in_range:
		b.set_active_interactable(null, "")
		player_in_range = null

func interact(player: Node3D) -> void:
	if is_talking: return
	is_talking = true
	if sfx_interact: sfx_interact.play()
	# Turn NPC smoothly to face Rakesh
	var look := Vector3(player.global_position.x, global_position.y, player.global_position.z)
	look_at(look, Vector3.UP)
	rotate_y(PI) # Blender +Z forward alignment
	_play_anim("Talk")
	if player.has_method("set_talk_mode"):
		player.set_talk_mode(true)

	var npc_data := I18n.get_npc(npc_id)
	var speaker := str(npc_data.get("name", npc_id))
	var dmap: Dictionary = npc_data.get("dialogues", {})
	var lines: Array = dmap.get("idle", ["ನಮಸ್ಕಾರ ರಾಕೇಶ್!"])
	var flag_to_set := ""

	match npc_id:
		"shivanna":
			if GameState.current_mission_idx == 4 and GameState.flags["banner_placed"]:
				lines = dmap.get("m5_ready", lines)
				flag_to_set = "celebration_started"
			elif not GameState.flags["met_shivanna"]:
				lines = dmap.get("m1", lines)
				flag_to_set = "met_shivanna"
			elif GameState.current_mission_idx == 1:
				lines = dmap.get("m2", lines)
		"manjanna":
			if not GameState.flags["met_manjanna"]:
				lines = dmap.get("m1", lines)
				flag_to_set = "met_manjanna"
		"thimmanna":
			if GameState.current_mission_idx >= 1 and not GameState.flags["talked_thimmanna"]:
				lines = dmap.get("m2", lines)
				flag_to_set = "talked_thimmanna"
		"karthik":
			if GameState.current_mission_idx >= 2 and not GameState.flags["met_karthik"]:
				lines = dmap.get("m4", lines)
				flag_to_set = "met_karthik"
		"kavya":
			if GameState.flags["met_karthik"] and not GameState.flags["met_kavya"]:
				lines = dmap.get("m4", lines)
				flag_to_set = "met_kavya"

	var done_cb := func():
		is_talking = false
		_play_anim("Idle")
		if player.has_method("set_talk_mode"):
			player.set_talk_mode(false)
		if flag_to_set != "":
			GameState.set_flag(flag_to_set, true)
	GameState.dialogue_requested.emit(speaker, lines, done_cb)

func _process(delta: float) -> void:
	if wander_radius <= 0.1 or is_talking or player_in_range != null:
		return
	wander_timer -= delta
	var flat := Vector3(wander_target.x - global_position.x, 0, wander_target.z - global_position.z)
	if flat.length() > 0.35:
		var d := flat.normalized()
		global_position += d * 1.15 * delta
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), min(1.0, delta * 4.0))
		_play_anim("Walk")
	else:
		_play_anim("Idle")
		if wander_timer <= 0.0:
			wander_timer = randf_range(3.5, 7.0)
			var ang := randf() * TAU
			var rad := randf_range(1.2, wander_radius)
			wander_target = home_pos + Vector3(cos(ang) * rad, 0, sin(ang) * rad)
