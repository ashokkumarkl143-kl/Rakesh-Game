extends Node
## Lightweight proxy bridging Area3D interaction prompt/callback to RakeshHouseController.

var house: Node3D
var kind := ""

func interact(player: Node3D) -> void:
	if house and house.has_method("interact_kind"):
		house.interact_kind(player, kind)
