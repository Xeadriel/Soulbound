extends StateEnemy

@onready var boss := owner as SeveredTotem
const JUMP_TIME := 0.52
var jumpsLeft := 0
var elapsed := 0.0
var start: Vector2

func enter(_previous: String, _data := {}) -> void:
	boss.stagger = 0
	boss.playDirectional("attack")
	jumpsLeft = randi_range(5, 10)
	_nextJump()

func _nextJump() -> void:
	start = boss.global_position
	boss.landingMarker = boss.centre + Vector2.from_angle(randf() * TAU) * randf_range(22, 69)
	elapsed = 0.0

func shorten() -> void:
	jumpsLeft = maxi(1, jumpsLeft - boss.jumpsRemovedPerHit)

func physicsProcess(delta: float) -> void:
	elapsed += delta
	var t := minf(elapsed / JUMP_TIME, 1)
	boss.global_position = start.lerp(boss.landingMarker, t)
	boss.lift = -39 * sin(PI * t)
	boss.layoutStack()
	if t < 1:
		return
	for p: Player in boss.players:
		boss.contactHit(p, boss.global_position, 44)
	boss.dropBoulders()
	jumpsLeft -= 1
	if jumpsLeft > 0:
		_nextJump()
	else:
		transition("StateRecoil" if boss.hasLooseHead() else "StateWobble")

func exit() -> void:
	boss.lift = 0
	boss.landingMarker = Vector2.INF
	boss.layoutStack()
