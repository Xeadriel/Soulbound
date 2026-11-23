extends StateEnemy

func enter(_previous_state_path: String, _data := {}) -> void:
	entity.idle()

func physicsProcess(_delta: float) -> void:
	var shadow := entity as GraspingShadow
	entity.target = shadow.findGrabTarget()
	if entity.target == null:
		entity.velocity = Vector2.ZERO
		entity.idle()
		return
	if entity.global_position.distance_to(entity.target.global_position) <= shadow.grabRange:
		transition("StateReach")
	else:
		runTowardsTarget(shadow.SPEED)
