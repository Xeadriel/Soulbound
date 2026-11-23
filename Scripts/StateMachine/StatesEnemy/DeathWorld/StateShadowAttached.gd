extends StateEnemy

func enter(_previous_state_path: String, _data := {}) -> void:
	entity.velocity = Vector2.ZERO
	entity.playDirectional("attached")

func physicsProcess(_delta: float) -> void:
	if not is_instance_valid((entity as GraspingShadow).victim):
		transition("StateRecovery")
