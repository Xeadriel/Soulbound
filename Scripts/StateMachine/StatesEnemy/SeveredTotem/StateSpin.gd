extends StateEnemyAnimated

@onready var boss := owner as SeveredTotem
var beat := 0
var remaining := 0.0

func _init() -> void:
	animation = "attack"
	keepTarget = true

func _onEnter(_data: Dictionary) -> void:
	beat = 0
	remaining = 0.6

func physicsProcess(delta: float) -> void:
	remaining -= delta
	for i in boss.stack.size():
		boss.spriteForStackPosition(i).rotation = sin((beat - remaining / 0.21) * 0.9 + i * PI / 2) * 0.45
	if remaining > 0:
		return
	for head in boss.stack:
		var angle := head.tier * TAU / 3 + beat * (0.32 if head.tier % 2 == 0 else -0.32)
		boss.shoot(head.animatedSprite.global_position, Vector2.from_angle(angle))
	beat += 1
	remaining = 0.21
	if beat == 12:
		transition("StateThinking", {"pause": 1.0})

func _onExit() -> void:
	boss.lean = 0
	boss.layoutStack()

## Attack timing comes from the encounter even when replacement art has a different length.
func _onAnimationDone() -> void:
	pass
