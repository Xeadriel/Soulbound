extends StateEnemy
## Every landing is committed; the final rocks resolve before the whip reward begins.

@export var jumpTime := 0.48
@export var landingRange := 96.0
@export var minimumJumps := 5
@export var maximumJumps := 10
@onready var boss := owner as SeveredTotem
var jumpsLeft := 0
var elapsed := 0.0
var start: Vector2
var hunterIndex := 0
var settling := false
var rocks: Array[TotemHazard] = []

func enter(_previous: String, _data := {}) -> void:
	boss.stagger = 0
	boss.playDirectional("attack")
	jumpsLeft = randi_range(minimumJumps, maximumJumps)
	hunterIndex = randi_range(0, boss.players.size() - 1)
	settling = false
	rocks.clear()
	_nextJump()

func _nextJump() -> void:
	start = boss.global_position
	var hunter: Player = boss.players[hunterIndex]
	boss.landingMarker = boss.limitPoint(boss.centre + (hunter.global_position - boss.centre).limit_length(landingRange))
	hunterIndex = (hunterIndex + 1) % boss.players.size()
	elapsed = 0.0

func shorten() -> void:
	if not settling:
		jumpsLeft = maxi(1, jumpsLeft - boss.jumpsRemovedPerHit)

func physicsProcess(delta: float) -> void:
	elapsed += delta
	if settling:
		if elapsed < boss.boulderWarningTime:
			return
		for rock in rocks:
			if is_instance_valid(rock) and not rock.is_queued_for_deletion():
				return
		transition("StateRecoil" if boss.hasLooseHead() else "StateWobble")
		return
	var t := minf(elapsed / jumpTime, 1)
	boss.global_position = start.lerp(boss.landingMarker, t)
	boss.lift = -39 * sin(PI * t)
	boss.layoutStack()
	if t < 1:
		return
	for player: Player in boss.players:
		boss.contactHit(player, boss.global_position, 44)
	rocks.append_array(boss.dropBoulders())
	jumpsLeft -= 1
	if jumpsLeft > 0:
		_nextJump()
	else:
		settling = true
		elapsed = 0
		boss.landingMarker = Vector2.INF
		boss.layoutStack()

func exit() -> void:
	elapsed = 0
	settling = false
	# An interrupted stomp must not leave impacts inside a different state's reward.
	for rock in rocks:
		if is_instance_valid(rock):
			rock.queue_free()
	rocks.clear()
	boss.lift = 0
	boss.landingMarker = Vector2.INF
	boss.layoutStack()
