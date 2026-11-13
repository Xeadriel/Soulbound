extends StateEnemyAnimated

@onready var boss := owner as SeveredTotem
var remaining := 0.0

func _init() -> void:
	animation = "wobble"
	keepTarget = true

func _onEnter(_data: Dictionary) -> void:
	remaining = boss.wobbleDuration

func physicsProcess(delta: float) -> void:
	remaining -= delta
	boss.lean = sin(remaining * 22) * 0.27
	boss.layoutStack()
	if remaining <= 0:
		transition("StateRecoil")

func _onExit() -> void:
	boss.lean = 0
	boss.layoutStack()

## Attack timing comes from the encounter even when replacement art has a different length.
func _onAnimationDone() -> void:
	pass
