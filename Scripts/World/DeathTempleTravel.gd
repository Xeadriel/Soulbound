extends CanvasLayer
## Keeps one return location per hunter across retries in the same world.

## Only the three live temple rooms participate in this trip.
@export var encounters: DeathTempleEncounters
## The camera's border colliders must move with the hunters.
@export var camera: AutoCamera
## Both hunters start on opposite sides of this marker.
@export var spawn: Marker2D
## Close only temple doors when starting a new attempt.
@export var doors: Array[Door]
## Crossing the threshold counts only after opening the north door.
@export var northDoor: Door
@export var threshold: Area2D

var _returnPositions: Array[Vector2] = []
var _travelling := false

@onready var _white: ColorRect = $White

func _ready() -> void:
	encounters.players.assign(encounters.npc.players)
	EventBus.playerDied.connect(_onPlayerDied)
	PhysicsLayers.detectPlayerPresence(threshold)
	threshold.body_entered.connect(_onThresholdEntered)

func _onPlayerDied(_playerIndex: int) -> void:
	if _travelling:
		return
	_travelling = true
	if _returnPositions.is_empty():
		for player in encounters.players:
			_returnPositions.append(player.global_position)
	# Finish damage signals and physics callbacks before healing or moving bodies.
	_restartTemple.call_deferred()

func _restartTemple() -> void:
	encounters.npc.endConversation()
	encounters.beginReset()
	for door in doors:
		door.isOpen = false
		door.setOpen(false)
	for player in encounters.players:
		var offset := Vector2(0, -32 if player.playerIndex == 0 else 32)
		_place(player, spawn.global_position + offset)
	camera.snapToPlayers()
	_finishTravel()

func _onThresholdEntered(body: Node2D) -> void:
	if _travelling or _returnPositions.is_empty() or not northDoor.isOpen:
		return
	if body is Player and encounters.players.has(body):
		_travelling = true
		_returnHome.call_deferred()

func _returnHome() -> void:
	encounters.npc.endConversation()
	encounters.beginReset()
	var fade := create_tween()
	fade.tween_property(_white, "modulate:a", 1.0, 0.25)
	await fade.finished
	for i in encounters.players.size():
		_place(encounters.players[i], _returnPositions[i])
	_returnPositions.clear()
	camera.snapToPlayers()
	fade = create_tween()
	fade.tween_property(_white, "modulate:a", 0.0, 0.25)
	await fade.finished
	_finishTravel()

func _place(player: Player, destination: Vector2) -> void:
	player.setInteractable(null)
	player.global_position = destination
	player.heal(player.maxHp)

func _finishTravel() -> void:
	InputBuffer.discardPresses()
	_travelling = false
	encounters.endReset()
