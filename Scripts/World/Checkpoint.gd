class_name Checkpoint extends Node2D
## Entering changes only the next load location.
func _ready() -> void:
	PhysicsLayers.detectPlayerPresence($ActivationArea)
	$ActivationArea.body_entered.connect(_entered)

func _entered(body: Node2D) -> void:
	if body is Player:
		activate(body.playerIndex)

func activate(twin: int) -> void:
	if twin in [0,1] and GameSessionController.isWorldAuthority() and GlobalStates.session:
		var registry := ReplicationManager.registry
		if registry.idFor(self):
			GlobalStates.session.checkpointKey = registry.keyFor(self)

func spawnPoints() -> Array[Vector2]:
	return [$MeleeSpawn.global_position,$MageSpawn.global_position]
