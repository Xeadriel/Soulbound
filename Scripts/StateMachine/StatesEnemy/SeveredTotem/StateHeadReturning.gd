extends StateEnemy
## Harmless homing roll: hunters cannot block a head whose interaction window expired.

@onready var head := owner as TotemHead
var _previousMask := 0
var _addedExceptions: Array[PhysicsBody2D] = []

func enter(_previous: String, _data := {}) -> void:
	head.releaseTether()
	head.chaliceTarget.eligible = false
	head.set_deferred("collision_layer", 0)
	_previousMask = head.collision_mask
	head.collision_mask = PhysicsLayers.bit(PhysicsLayers.OBSTACLE) | PhysicsLayers.bit(PhysicsLayers.PLAYER)
	_addedExceptions.clear()
	for hunter: Player in head.fight.players:
		if hunter not in head.get_collision_exceptions():
			head.add_collision_exception_with(hunter)
			_addedExceptions.append(hunter)
	head.animatedSprite.position = Vector2.ZERO
	head.animatedSprite.show()
	head.animatedSprite.play("stunned")
	head.veil.show()

func physicsProcess(delta: float) -> void:
	if head.fight.finished:
		return
	var target := head.fight.headReturnTarget()
	var distance := head.global_position.distance_to(target)
	if distance <= head.fight.reattachDistance:
		head.fight.requestReattachment(head)
		return
	var motion := head.pathDirectionTo(target) * minf(head.fight.headReturnSpeed * delta, distance - head.fight.reattachDistance)
	var collision := head.move_and_collide(motion)
	if collision != null:
		head.move_and_collide(collision.get_remainder().slide(collision.get_normal()))
	head.animatedSprite.rotation += motion.length() / 24.0
	if head.global_position.distance_to(head.fight.headReturnTarget()) <= head.fight.reattachDistance + 0.01:
		head.fight.requestReattachment(head)

func exit() -> void:
	head.collision_mask = _previousMask
	for body in _addedExceptions:
		if is_instance_valid(body):
			head.remove_collision_exception_with(body)
	_addedExceptions.clear()
	head.animatedSprite.rotation = 0
