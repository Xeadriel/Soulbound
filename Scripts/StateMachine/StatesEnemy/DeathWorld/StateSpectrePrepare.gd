extends StateEnemyAnimated

func _init() -> void:
	animation = "prepare"
	keepTarget = true
	faceTarget = true
	duration = 1.0
	nextState = "StateCharge"

func _onEnter(_data: Dictionary) -> void:
	(entity as DashingSpectre).prepareCharge()

func _onExit() -> void:
	(entity as DashingSpectre).warning = false
	entity.queue_redraw()
