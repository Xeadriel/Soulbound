extends StateEnemy
## A committed fall gives the whipping hunter time to finish the whip and dodge.

@onready var boss := owner as SeveredTotem
var head: TotemHead
var direction: Vector2
var origin: Vector2
var elapsed := 0.0
var released := false
const REACH := 46.0
const RADIUS := 27.0

func enter(_previous: String, data := {}) -> void:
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
		_release([])
	else:
		boss.fallDirection = direction
		boss.fallProgress = 0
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
		var victims: Array[Player] = []
		for player: Player in boss.players:
			var nearest := Geometry2D.get_closest_point_to_segment(player.global_position, origin, origin + direction * REACH)
			if boss.contactHit(player, nearest, RADIUS):
				victims.append(player)
		_release(victims)

func _release(victims: Array[Player]) -> void:
	var stacked := boss.stack.size() > 1
	boss.stack.erase(head)
	released = true
	head.global_position = origin + direction * REACH if stacked else origin
	boss.fallDirection = Vector2.ZERO
	boss.fallProgress = 0
	head.stateMachine.interrupt("Shed", {"direction": direction, "distance": 114 if stacked else 28, "victims": victims})
	boss.layoutStack()

func exit() -> void:
	boss.fallDirection = Vector2.ZERO
	boss.fallProgress = 0
	boss.lean = 0
	boss.layoutStack()
