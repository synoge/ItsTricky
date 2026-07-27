extends Area3D
## Grindable rail trigger — rider snaps to this node while grinding.

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 2 # rider


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("on_rail_entered"):
		body.on_rail_entered(self)


func _on_body_exited(body: Node3D) -> void:
	if body.has_method("on_rail_exited"):
		body.on_rail_exited(self)
