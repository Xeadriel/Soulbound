extends StateEnemyAnimated
## Recovery lengths are scene tuning; both spirits expose the same clear opening.

func _init() -> void:
	animation = "recover"
	keepTarget = true
	nextState = "StatePursue"

func _onEnter(_data: Dictionary) -> void:
	if entity is DashingSpectre:
		entity.charging = false
		entity.warning = false
		entity.queue_redraw()
