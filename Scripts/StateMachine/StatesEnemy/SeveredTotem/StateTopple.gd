extends StateEnemy

@onready var boss := owner as SeveredTotem
func enter(_previous: String, data := {}) -> void:
	var p: Player = data.player
	var direction := boss.global_position.direction_to(p.global_position)
	if direction.is_zero_approx():
		direction = Vector2.RIGHT
	var stacked := boss.stack.size() > 1
	var head: TotemHead = boss.stack.pop_back()
	if stacked:
		var tip := boss.global_position + direction * 46
		for hunter: Player in boss.players:
			var nearest := Geometry2D.get_closest_point_to_segment(hunter.global_position, boss.global_position, tip)
			boss.contactHit(hunter, nearest, 27)
		head.global_position = tip
		boss.lean = direction.x * 0.8
	head.stateMachine.interrupt("Shed", {"direction": direction, "distance": 114 if stacked else 28})
	boss.playDirectional("stunned")
	boss.layoutStack()

func exit() -> void:
	boss.lean = 0
	boss.layoutStack()
