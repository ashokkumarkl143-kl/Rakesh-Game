extends Node3D
## Interactable Mission Prop (Mission 2 Sports Kit Bag & Mission 5 Sports Stage Banner)

@export var flag_name := "picked_sports_kit"
@export var prompt_key := "hud.interact"
@export var toast_key := "items.sports_kit_picked"
@export var label_key := "items.sports_kit"
@export var hide_after_use := true
@export var reveal_node: Node3D = null

var used := false
var sfx_pickup: AudioStreamPlayer
var beacon: MeshInstance3D

func _ready() -> void:
	var lbl := Label3D.new()
	lbl.text = I18n.t(label_key, "")
	lbl.font = I18n.font_bold
	lbl.font_size = 32
	lbl.pixel_size = 0.0045
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0, 1.45, 0)
	lbl.outline_size = 8
	lbl.modulate = Color(1.0, 0.88, 0.35)
	lbl.outline_modulate = Color(0.1, 0.08, 0.04)
	add_child(lbl)

	# Subtle warm floating golden marker ring
	beacon = MeshInstance3D.new()
	var sph := SphereMesh.new(); sph.radius = 0.14; sph.height = 0.28
	beacon.mesh = sph
	beacon.position = Vector3(0, 1.05, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.82, 0.20)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.72, 0.12)
	mat.emission_energy_multiplier = 2.2
	beacon.material_override = mat
	add_child(beacon)

	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new(); sp.radius = 3.1
	cs.shape = sp; cs.position = Vector3(0, 0.6, 0)
	area.add_child(cs)
	area.body_entered.connect(func(b):
		if not used and b.has_method("set_active_interactable"):
			b.set_active_interactable(self, I18n.t(prompt_key))
	)
	area.body_exited.connect(func(b):
		if b.has_method("set_active_interactable"):
			b.set_active_interactable(null, "")
	)
	add_child(area)

	sfx_pickup = AudioStreamPlayer.new()
	if ResourceLoader.exists("res://assets/audio/pickup.wav"):
		sfx_pickup.stream = load("res://assets/audio/pickup.wav")
	sfx_pickup.volume_db = -6.0
	add_child(sfx_pickup)

func _process(delta: float) -> void:
	if beacon and beacon.visible:
		beacon.position.y = 1.05 + sin(Time.get_ticks_msec() * 0.004) * 0.14

func interact(player: Node3D) -> void:
	if used: return
	used = true
	if sfx_pickup: sfx_pickup.play()
	GameState.set_flag(flag_name, true)
	GameState.toast_requested.emit(I18n.t(toast_key, ""))
	if reveal_node:
		reveal_node.visible = true
	player.set_active_interactable(null, "")
	if hide_after_use:
		visible = false
	elif beacon:
		beacon.visible = false
