extends StateEnemy

func enter(_previous_state_path: String, _data := {}) -> void:
	entity.target = (entity as DashingSpectre).chooseChargeTarget()
	entity.idle()

func physicsProcess(_delta: float) -> void:
	if not is_instance_valid(entity.target) or entity.target.hp <= 0:
		entity.velocity = Vector2.ZERO
		return
	if entity.global_position.distance_to(entity.target.global_position) <= 220.0 and canSeeTarget():
		transition("StatePrepare")
	else:
		runTowardsTarget((entity as DashingSpectre).SPEED)
