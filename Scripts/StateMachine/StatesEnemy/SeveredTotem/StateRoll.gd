extends StateEnemy

@onready var boss := owner as SeveredTotem
var direction: Vector2
var cooldown: Dictionary[Player, float] = {}
var _previousMask := 0
var _addedExceptions: Array[PhysicsBody2D] = []

func enter(_previous: String, _data := {}) -> void:
	cooldown.clear()
	_previousMask = boss.collision_mask
	boss.collision_mask = PhysicsLayers.bit(PhysicsLayers.OBSTACLE) | PhysicsLayers.bit(PhysicsLayers.PLAYER)
	_addedExceptions.clear()
	for player: Player in boss.players:
		if player not in boss.get_collision_exceptions():
			boss.add_collision_exception_with(player)
			_addedExceptions.append(player)
	direction = Vector2.from_angle(randf_range(0.4, 0.95)).rotated(randi_range(0, 3) * PI / 2)
	boss.playDirectional("attack")
	boss.layoutStack()

func physicsProcess(delta: float) -> void:
	var motion := direction * 154 * delta
	var burst := false
	for impact in 3:
		var collision := boss.move_and_collide(motion)
		if collision == null:
			break
		var normal := collision.get_normal()
		if direction.dot(normal) >= -0.0001:
			break
		direction = direction.bounce(normal).normalized()
		motion = collision.get_remainder().bounce(normal)
		if not burst:
			for i in 6:
				boss.shoot(boss.global_position, Vector2.from_angle(i * TAU / 6))
			burst = true
		if motion.is_zero_approx():
			break
	boss.lean = wrapf(boss.lean + delta * 5, -PI, PI)
	boss.layoutStack()
	for p: Player in boss.players:
		cooldown[p] = maxf(0, cooldown.get(p, 0.0) - delta)
		if cooldown[p] <= 0 and boss.contactHit(p, boss.global_position, 37):
			cooldown[p] = 0.75

func exit() -> void:
	boss.collision_mask = _previousMask
	for body in _addedExceptions:
		if is_instance_valid(body):
			boss.remove_collision_exception_with(body)
	_addedExceptions.clear()
	boss.lean = 0
	boss.layoutStack()
