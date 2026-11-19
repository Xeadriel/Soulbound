extends StateEnemy
## A committed fall gives the whipping hunter time to finish the whip and dodge.

@onready var boss := owner as SeveredTotem
var head: TotemHead
var direction: Vector2
var origin: Vector2
var elapsed := 0.0
var released := false
var _preservePose := false
const REACH := 46.0
const RADIUS := 27.0

func enter(_previous: String, data := {}) -> void:
	boss.clearFallPose()
	_preservePose = false
	var player: Player = data.player
	direction = boss.global_position.direction_to(player.global_position)
	if direction.is_zero_approx():
		direction = Vector2.RIGHT
	origin = boss.global_position
	head = boss.stack.back()
	elapsed = 0
	released = false
	boss.playDirectional("stunned")
	if boss.stack.size() == 1:
		_release()
	else:
		boss.fallDirection = direction
		boss.fallSpacing = REACH / (boss.stack.size() - 1)
		boss.fallProgress = 0
		boss.fallWarning = true
		boss.layoutStack()

func physicsProcess(delta: float) -> void:
	if released:
		return
	elapsed += delta
	var windup := boss.fallWindupDuration
	var fall := maxf(boss.fallDuration, 0.001)
	if elapsed < windup:
		boss.fallProgress = 0.3 * clampf(elapsed / maxf(windup, 0.001), 0, 1)
	else:
		var t := clampf((elapsed - windup) / fall, 0, 1)
		boss.fallProgress = 0.3 + 0.7 * t * t
	boss.layoutStack()
	if elapsed >= windup + fall:
		for player: Player in boss.players:
			var nearest := Geometry2D.get_closest_point_to_segment(player.global_position, origin, origin + direction * REACH)
			boss.contactHit(player, nearest, RADIUS)
		_release()

func _release() -> void:
	var stacked := boss.stack.size() > 1
	boss.stack.erase(head)
	released = true
	head.global_position = origin + direction * REACH if stacked else origin
	boss.fallWarning = false
	if boss.stack.is_empty():
		boss.clearFallPose()
	head.stateMachine.interrupt("Shed", {"direction": direction, "distance": 114 if stacked else 28})
	boss.layoutStack()

func getInterrupted(newState: String) -> void:
	_preservePose = newState in ["StateRecovery", "StateReattach"]

func exit() -> void:
	boss.fallWarning = false
	if not _preservePose:
		boss.clearFallPose()
	boss.lean = 0
	boss.layoutStack()
