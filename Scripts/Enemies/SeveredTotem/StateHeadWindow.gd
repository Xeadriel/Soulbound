extends StateEnemy
## Both the damage and choice windows expire into full regeneration, including during a drag.

@export var downed := false
@onready var head := owner as TotemHead

func enter(_previous: String, _data := {}) -> void:
	head.remaining = head.fight.choiceWindow if downed else head.fight.damageWindow

func physicsProcess(delta: float) -> void:
	head.remaining -= delta
	if head.remaining <= 0:
		head.fight.regenerate(head)
		return
	if head.puller != null:
		var offset := head.global_position - head.puller.global_position
		if offset.length() > 35:
			head.global_position = head.fight.limitPoint(head.puller.global_position + offset.limit_length(35))

func exit() -> void:
	head.releaseTether()
