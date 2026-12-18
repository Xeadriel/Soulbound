class_name PropertyChaliceTarget extends Area2D
## Tracks proximity separately from the ordinary interact slot so both actions can coexist.

signal chaliceUsed(player: Player)
var eligible := false
@onready var _circle := $CollisionShape2D.shape as CircleShape2D

func _ready() -> void:
	PhysicsLayers.detectPlayerPresence(self)
	body_entered.connect(_onBodyEntered)
	body_exited.connect(_onBodyExited)

func _onBodyEntered(body: Node2D) -> void:
	if body is Player:
		body.registerChaliceTarget(self)

func _onBodyExited(body: Node2D) -> void:
	if body is Player:
		body.unregisterChaliceTarget(self)

## Overlap includes the hunter's capsule, but chalice reach is measured between centres.
func canUse(player: Player) -> bool:
	return eligible and global_position.distance_squared_to(player.global_position) <= _circle.radius ** 2

func _enter_tree() -> void:
	add_to_group(&"NetworkEntities")
