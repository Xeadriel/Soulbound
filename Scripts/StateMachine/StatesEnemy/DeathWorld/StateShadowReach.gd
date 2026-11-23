extends StateEnemyAnimated

func _init() -> void:
	animation = "reach"
	keepTarget = true
	faceTarget = true
	duration = 0.4

func _onAnimationDone() -> void:
	transition("StateAttached" if (entity as GraspingShadow).tryGrab() else "StateRecovery")
