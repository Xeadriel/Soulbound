extends StateEnemy

@export var rollSpeed := 210.0
## Repeated reflections refresh the bonus instead of making corner hits stack speed.
@export_range(0.0, 2.0, 0.05) var bounceSpeedBonusRatio := 0.5
@export_range(0.01, 3.0, 0.05) var bounceBoostDuration := 1.5
@export var burstCount := 8
@export var burstSpeed := 210.0
@export var burstRotationStep := PI / 8
@export var contactCooldown := 0.75
@onready var boss := owner as SeveredTotem
var direction: Vector2
var cooldown: Dictionary[Player, float] = {}
var _previousMask := 0
var _addedExceptions: Array[PhysicsBody2D] = []
var _burstAngle := 0.0
var _boostRemaining := 0.0

## The same speed drives ordinary travel and the remainder after a wall reflection.
func currentRollSpeed() -> float:
	return rollSpeed * (1 + bounceSpeedBonusRatio * _boostRemaining / bounceBoostDuration)

func enter(_previous: String, _data := {}) -> void:
	cooldown.clear()
	_burstAngle = 0
	_boostRemaining = 0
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
	_boostRemaining = maxf(0, _boostRemaining - delta)
	var movementSpeed := currentRollSpeed()
	var motion := direction * movementSpeed * delta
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
			_boostRemaining = bounceBoostDuration
			var boostedSpeed := currentRollSpeed()
			motion *= boostedSpeed / movementSpeed
			movementSpeed = boostedSpeed
			for i in burstCount:
				boss.shoot(boss.global_position, Vector2.from_angle(_burstAngle + i * TAU / burstCount), burstSpeed)
			_burstAngle = wrapf(_burstAngle + burstRotationStep, 0, TAU)
			burst = true
		if motion.is_zero_approx():
			break
	boss.lean = wrapf(boss.lean + delta * 5, -PI, PI)
	boss.layoutStack()
	for p: Player in boss.players:
		cooldown[p] = maxf(0, cooldown.get(p, 0.0) - delta)
		if cooldown[p] <= 0 and boss.contactHit(p, boss.global_position, 37):
			cooldown[p] = contactCooldown

func exit() -> void:
	cooldown.clear()
	_burstAngle = 0
	_boostRemaining = 0
	boss.collision_mask = _previousMask
	for body in _addedExceptions:
		if is_instance_valid(body):
			boss.remove_collision_exception_with(body)
	_addedExceptions.clear()
	boss.lean = 0
	boss.layoutStack()
