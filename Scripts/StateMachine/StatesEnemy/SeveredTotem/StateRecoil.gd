extends StateEnemy
## Wait for this wave to finish before giving the next attack its recovery pause.

@export var returnTime := 0.4
@export var recoveryPause := 0.65
@onready var boss := owner as SeveredTotem
var start: Vector2
var elapsed := 0.0
var wave: TotemHazard

func enter(_previous: String, data := {}) -> void:
	start = boss.global_position
	elapsed = 0
	wave = null
	boss.reattachmentWave = data.get("reattachment", false)
	boss.waveWarning = true
	boss.playDirectional("attack")

func physicsProcess(delta: float) -> void:
	if wave != null:
		# The outer ring can be offscreen; keep its return warning visible at the boss.
		boss.waveWarning = wave.turning
		boss.queue_redraw()
		return
	elapsed += delta
	var t := minf(elapsed / returnTime, 1)
	boss.global_position = start.lerp(boss.centre, t)
	boss.lift = -30 * sin(PI * t)
	boss.layoutStack()
	if t >= 1:
		boss.waveWarning = false
		wave = boss.spawnWave()
		wave.completed.connect(_onWaveCompleted, CONNECT_ONE_SHOT)

func _onWaveCompleted() -> void:
	transition(boss.resumeState(), {"pause": recoveryPause})

func exit() -> void:
	elapsed = 0
	if is_instance_valid(wave):
		if wave.completed.is_connected(_onWaveCompleted):
			wave.completed.disconnect(_onWaveCompleted)
		wave.queue_free()
	wave = null
	boss.reattachmentWave = false
	boss.waveWarning = false
	boss.lift = 0
	boss.layoutStack()
