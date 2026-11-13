extends StateEnemy

@onready var boss := owner as SeveredTotem
var direction: Vector2
var cooldown: Dictionary[Player, float] = {}

func enter(_previous: String, _data := {}) -> void:
	cooldown.clear()
	direction = Vector2.from_angle(randf_range(0.4, 0.95)).rotated(randi_range(0, 3) * PI / 2)
	boss.playDirectional("attack")
	boss.layoutStack()

func physicsProcess(delta: float) -> void:
	var proposed := boss.global_position + direction * 154 * delta
	boss.global_position = boss.limitPoint(proposed)
	if proposed != boss.global_position:
		if proposed.x != boss.global_position.x:
			direction.x *= -1
		if proposed.y != boss.global_position.y:
			direction.y *= -1
		for i in 6:
			boss.shoot(boss.global_position, Vector2.from_angle(i * TAU / 6))
	boss.lean = wrapf(boss.lean + delta * 5, -PI, PI)
	boss.layoutStack()
	for p: Player in boss.players:
		cooldown[p] = maxf(0, cooldown.get(p, 0.0) - delta)
		if cooldown[p] <= 0 and boss.contactHit(p, boss.global_position, 37):
			cooldown[p] = 0.75

func exit() -> void:
	boss.lean = 0
	boss.layoutStack()
