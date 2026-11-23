extends StateEnemyAnimated

func _init() -> void:
	animation = "charge"
	keepTarget = true
	duration = 0.8

func _onEnter(_data: Dictionary) -> void:
	(entity as DashingSpectre).beginCharge()

func physicsProcess(delta: float) -> void:
	var spectre := entity as DashingSpectre
	var speed := minf(spectre.chargeSpeed, maxf(0.0, spectre.chargeDistance - spectre.chargeTravelled) / delta)
	entity.velocity = spectre.chargeDirection * speed

func _onExit() -> void:
	(entity as DashingSpectre).charging = false
	entity.velocity = Vector2.ZERO

func _onAnimationDone() -> void:
	# Physics owns charge distance and boundary impacts, not render-frame timing.
	pass
