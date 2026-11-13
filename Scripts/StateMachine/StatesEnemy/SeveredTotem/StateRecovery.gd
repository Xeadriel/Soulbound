extends StateEnemy

@onready var boss := owner as SeveredTotem
var remaining := 0.0

func enter(_previous: String, _data := {}) -> void:
	remaining = boss.gracePeriod
	boss.playDirectional("stunned")

func physicsProcess(delta: float) -> void:
	remaining -= delta
	if remaining <= 0:
		transition(boss.resumeState(), {"pause": 0.6})
