extends StateEnemyAnimated

@onready var boss := owner as SeveredTotem
var beat := 0
var remaining := 0.0
var aim: Player

func _init() -> void:
	animation = "attack"
	keepTarget = true

func _onEnter(_data: Dictionary) -> void:
	beat = 0
	remaining = 0.6
	boss.playDirectional("idle")
	boss.spriteForStackPosition(beat).play("attack")
	aim = boss.players.pick_random()
	for head in boss.heads:
		if head.puller != null:
			aim = head.puller
			break

func physicsProcess(delta: float) -> void:
	remaining -= delta
	if remaining > 0:
		return
	var head := boss.stack[beat]
	var origin := head.animatedSprite.global_position
	var direction := origin.direction_to(aim.global_position)
	var count := 3 - head.tier
	for i in count:
		boss.shoot(origin, direction.rotated((i - (count - 1) * 0.5) * 0.21))
	boss.spriteForStackPosition(beat).play("idle")
	beat += 1
	remaining = 0.26
	if beat >= boss.stack.size():
		transition("StateThinking", {"pause": 0.85})
	else:
		boss.spriteForStackPosition(beat).play("attack")

## Attack timing comes from the encounter even when replacement art has a different length.
func _onAnimationDone() -> void:
	pass
