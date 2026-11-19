extends StateEnemyAnimated
## Opposing streams sweep continuously across a short midpoint attack opening.

@export var shotSpeed := 180.0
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
	_updateTurnFrames()

func _updateTurnFrames() -> void:
	var half := beatCount / 2
	var progress := 0.0
	if beat > 0 and beat < half:
		progress = (beat - 1 + clampf(1 - remaining / beatInterval, 0, 1)) / maxf(half - 1, 1)
	elif beat > half:
		progress = (beat - half - 1 + clampf(1 - remaining / beatInterval, 0, 1)) / maxf(beatCount - half - 1, 1)
	for i in boss.stack.size():
		var head := boss.stack[i]
		var sprite := boss.spriteForStackPosition(i)
		var frameCount := sprite.sprite_frames.get_frame_count(&"spin")
		var frame := floori(progress * frameCount) % frameCount
		if head.tier % 2 == 1:
			frame = (frameCount - frame) % frameCount
		# Explicit frames stay synchronized with firing, including the midpoint pause.
		sprite.animation = &"spin"
		sprite.stop()
		sprite.frame = frame

func physicsProcess(delta: float) -> void:
	remaining -= delta
	if remaining > 0:
		_updateTurnFrames()
		return
	for head in boss.stack:
		var origin := boss.spriteForStackPosition(boss.stack.find(head)).global_position
		for side in 2:
			boss.shoot(origin, Vector2.from_angle(_angle(head) + side * PI), shotSpeed)
	beat += 1
	remaining = midpointPause if beat == beatCount / 2 else beatInterval
	if beat >= beatCount:
		transition("StateThinking", {"pause": recoveryPause})
	else:
		_updateTurnFrames()

func _onExit() -> void:
	remaining = 0
	boss.lean = 0
	boss.playDirectional("idle")
	boss.layoutStack()

## Attack timing comes from the encounter, independently of replacement animations.
func _onAnimationDone() -> void:
	pass
