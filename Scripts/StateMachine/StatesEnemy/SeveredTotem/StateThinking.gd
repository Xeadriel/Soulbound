extends StateEnemy

@onready var boss := owner as SeveredTotem
var remaining := 0.0
var nonStomps := 0
var limit := randi_range(2, 3)

func enter(_previous: String, data := {}) -> void:
	remaining = data.get("pause", 1.2)
	boss.playDirectional("idle")
	boss.layoutStack()

func physicsProcess(delta: float) -> void:
	remaining -= delta
	if remaining > 0 or boss.players.is_empty():
		return
	var roll := randi_range(0, 8)
	if roll == 8 or nonStomps >= limit or (boss.canBuildStagger() and boss.stagger >= boss.staggerThreshold):
		nonStomps = 0
		limit = randi_range(2, 3)
		transition("StateStomp")
	else:
		nonStomps += 1
		transition("StateChorus" if roll < 4 else "StateSpin")
