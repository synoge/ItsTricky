extends Area3D
## Race checkpoint / finish trigger.

@export var index: int = 0
@export var is_finish: bool = false

signal activated(cp: Area3D, body: Node3D)


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	monitoring = true
	collision_layer = 0
	collision_mask = 2


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("rider"):
		activated.emit(self, body)
