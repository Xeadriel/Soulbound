extends StateEnemyAnimated
## Opposing streams sweep continuously across a short midpoint attack opening.

@export var shotSpeed := 205.0
@export var openingWarning := 0.6
@export var beatInterval := 0.16
@export var beatCount := 18
@export var angleStep := 0.22
@export var midpointPause := 0.45
@export var recoveryPause := 0.65
@onready var boss := owner as SeveredTotem
var beat := 0
var remaining := 0.0

func _init() -> void:
	animation = "attack"
	keepTarget = true

func _angle(head: TotemHead) -> float:
	return head.tier * TAU / 3 + beat * angleStep * (1 if head.tier % 2 == 0 else -1)

func _onEnter(_data: Dictionary) -> void:
	beat = 0
	remaining = openingWarning
	boss.shotWarnings.clear()
	for head in boss.stack:
		var origin := boss.spriteForStackPosition(boss.stack.find(head)).global_position
		for side in 2:
			boss.shotWarnings.append({"origin": origin, "direction": Vector2.from_angle(_angle(head) + side * PI)})
	boss.queue_redraw()

func physicsProcess(delta: float) -> void:
	remaining -= delta
	for i in boss.stack.size():
		boss.spriteForStackPosition(i).rotation = sin((beat - remaining / beatInterval) * 0.9 + i * PI / 2) * 0.45
	if remaining > 0:
		return
	boss.shotWarnings.clear()
	boss.queue_redraw()
	for head in boss.stack:
		var origin := boss.spriteForStackPosition(boss.stack.find(head)).global_position
		for side in 2:
			boss.shoot(origin, Vector2.from_angle(_angle(head) + side * PI), shotSpeed)
	beat += 1
	remaining = midpointPause if beat == beatCount / 2 else beatInterval
	if beat >= beatCount:
		transition("StateThinking", {"pause": recoveryPause})

func _onExit() -> void:
	remaining = 0
	boss.shotWarnings.clear()
	boss.lean = 0
	boss.layoutStack()

## Attack timing comes from the encounter, independently of replacement animations.
func _onAnimationDone() -> void:
	pass
