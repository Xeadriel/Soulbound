extends StateEnemyAnimated
## Each warning commits its aim, rewarding movement between the two volleys.

@export var shotSpeed := 190.0
@export var coneSpacing := 0.24
@export var openingWarning := 0.5
@export var headInterval := 0.24
@export var volleyInterval := 0.35
@export_range(1, 4, 1) var volleyCount := 2
@export var recoveryPause := 0.65
@onready var boss := owner as SeveredTotem
var beat := 0
var volley := 0
var remaining := 0.0
var aim: Player
var firstTarget: Player
var direction := Vector2.RIGHT

func _init() -> void:
	animation = "attack"
	keepTarget = true

func _onEnter(_data: Dictionary) -> void:
	beat = 0
	volley = 0
	firstTarget = boss.players.pick_random()
	_selectTarget()
	_prepareHead(openingWarning)

func _selectTarget() -> void:
	aim = firstTarget
	if volley % 2 == 1:
		for player: Player in boss.players:
			if player != firstTarget:
				aim = player
				break
	for head in boss.heads:
		if head.puller != null:
			aim = head.puller
			break

func _prepareHead(warning: float) -> void:
	remaining = warning
	boss.playDirectional("idle")
	var sprite := boss.spriteForStackPosition(beat)
	sprite.play("attack")
	direction = sprite.global_position.direction_to(aim.global_position)
	if direction.is_zero_approx():
		direction = Vector2.DOWN
	boss.shotWarnings = [{"origin": sprite.global_position, "direction": direction}]
	boss.queue_redraw()

func physicsProcess(delta: float) -> void:
	remaining -= delta
	if remaining > 0:
		return
	var head := boss.stack[beat]
	var origin := boss.spriteForStackPosition(beat).global_position
	var count := 3 - head.tier
	for i in count:
		boss.shoot(origin, direction.rotated((i - (count - 1) * 0.5) * coneSpacing), shotSpeed)
	beat += 1
	if beat < boss.stack.size():
		_prepareHead(headInterval)
	elif volley + 1 < volleyCount:
		volley += 1
		beat = 0
		_selectTarget()
		_prepareHead(volleyInterval)
	else:
		transition("StateThinking", {"pause": recoveryPause})

func _onExit() -> void:
	remaining = 0
	aim = null
	firstTarget = null
	boss.shotWarnings.clear()
	boss.queue_redraw()

## Attack timing comes from the encounter, independently of replacement animations.
func _onAnimationDone() -> void:
	pass
