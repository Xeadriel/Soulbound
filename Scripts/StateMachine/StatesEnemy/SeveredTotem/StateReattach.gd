extends StateEnemy
## Arrival interrupts the current attack; the joining head rises before the next shockwave.

@onready var boss := owner as SeveredTotem
var head: TotemHead
var start: Vector2
var elapsed := 0.0
var _startFallProgress := 0.0

func enter(_previous: String, data := {}) -> void:
	head = data.head
	elapsed = 0
	_startFallProgress = boss.fallProgress
	boss.fallWarning = false
	boss.velocity = Vector2.ZERO
	boss.lift = 0
	boss.lean = 0
	boss.landingMarker = Vector2.INF
	if boss.stack.is_empty():
		boss.global_position = boss.centre
	boss.layoutStack()
	start = head.global_position
	head.stateMachine.interrupt("Rejoining")
	head.set_deferred("collision_layer", 0)
	head.animatedSprite.show()
	head.z_index = boss.stack.size() + 1
	head.animatedSprite.play("stunned")
	boss.playDirectional("stunned")

func physicsProcess(delta: float) -> void:
	elapsed += delta
	var t := clampf(elapsed / boss.reattachDuration, 0, 1)
	var eased := t * t * (3 - 2 * t)
	boss.fallProgress = _startFallProgress * (1 - smoothstep(0, boss.standUpDuration, elapsed))
	boss.lean = sin(t * TAU * 2) * 0.06 * (1 - t)
	boss.layoutStack()
	head.global_position = start.lerp(boss.global_position, eased)
	head.animatedSprite.position = Vector2(0, -boss.stack.size() * 18 * eased - sin(t * PI) * 18)
	head.animatedSprite.rotation = sin(t * TAU) * 0.18 * (1 - t)
	if t >= 1:
		boss.clearFallPose()
		boss.stack.append(head)
		head.stateMachine.interrupt("Attached")
		boss.lean = 0
		boss.layoutStack()
		transition("StateRecoil", {"reattachment": true})

func exit() -> void:
	elapsed = 0
	boss.clearFallPose()
	boss.lean = 0
	if is_instance_valid(head):
		head.animatedSprite.position = Vector2.ZERO
		head.animatedSprite.rotation = 0
		if head.phase == &"Rejoining" and not boss.finished:
			head.stateMachine.interrupt("Returning")
	head = null
	boss.layoutStack()
