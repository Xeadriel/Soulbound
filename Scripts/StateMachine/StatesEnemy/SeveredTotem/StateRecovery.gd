extends StateEnemy
## The grace period stays fully grounded; standing up adds a separate recovery interval.

@onready var boss := owner as SeveredTotem
var remaining := 0.0
var rising := false
var riseElapsed := 0.0
var _startProgress := 0.0
var _preservePose := false

func enter(_previous: String, _data := {}) -> void:
	remaining = boss.gracePeriod
	rising = false
	riseElapsed = 0
	_startProgress = boss.fallProgress
	_preservePose = false
	boss.playDirectional("stunned")

func physicsProcess(delta: float) -> void:
	if not rising:
		remaining -= delta
		if remaining > 0:
			return
		if boss.stack.is_empty() or boss.fallDirection.is_zero_approx():
			transition(boss.resumeState(), {"pause": 0.6})
			return
		rising = true
		# Only time beyond the complete grace period contributes to standing up.
		delta = maxf(0, -remaining)
	riseElapsed += delta
	var t := clampf(riseElapsed / boss.standUpDuration, 0, 1)
	boss.fallProgress = _startProgress * (1 - smoothstep(0, 1, t))
	boss.layoutStack()
	if t >= 1:
		transition(boss.resumeState(), {"pause": 0.6})

func getInterrupted(newState: String) -> void:
	_preservePose = newState == "StateReattach"

func exit() -> void:
	if not _preservePose:
		boss.clearFallPose()
		boss.layoutStack()
