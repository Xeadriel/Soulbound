extends StateEnemy

@onready var boss := owner as SeveredTotem
var start: Vector2
var elapsed := 0.0

func enter(_previous: String, _data := {}) -> void:
	start = boss.global_position
	elapsed = 0
	boss.playDirectional("attack")

func physicsProcess(delta: float) -> void:
	elapsed += delta
	var t := minf(elapsed / 0.4, 1)
	boss.global_position = start.lerp(boss.centre, t)
	boss.lift = -30 * sin(PI * t)
	boss.layoutStack()
	if t >= 1:
		boss.spawnWave()
		transition("StateThinking", {"pause": 1.0})

func exit() -> void:
	boss.lift = 0
	boss.layoutStack()
