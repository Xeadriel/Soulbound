extends StateEnemy
## Both the damage and choice windows expire into full regeneration, including during a drag.

@export var downed := false
@onready var head := owner as TotemHead

## Leave room for the head and the hunter's capsule even when pulling vertically.
const TETHER_LENGTH := 55.0
## Faster than running so a head hooked at the whip tip catches up to the hunter.
const PULL_SPEED := 240.0

func enter(_previous: String, _data := {}) -> void:
	head.chaliceTarget.eligible = downed
	head.animatedSprite.play("downed" if downed else "stunned")
	head.remaining = head.fight.choiceWindow if downed else head.fight.damageWindow

func physicsProcess(delta: float) -> void:
	head.remaining -= delta
	if head.remaining <= 0:
		head.fight.regenerate(head)
		return
	if head.puller != null:
		var offset := head.global_position - head.puller.global_position
		if offset.length() > TETHER_LENGTH:
			var goal := head.fight.limitPoint(head.puller.global_position + offset.limit_length(TETHER_LENGTH))
			var motion := (goal - head.global_position).limit_length(PULL_SPEED * delta)
			# Leave a small clearance so a stationary partner never rides the moving body.
			if not head.test_move(head.global_transform, motion + motion.normalized() * 2.0):
				head.move_and_collide(motion)

func exit() -> void:
	head.chaliceTarget.eligible = false
	head.releaseTether()
