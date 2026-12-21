extends Node
## Keeps one return location per hunter across retries in the same world.

## Connected rooms reset independently of how many spawners they contain.
signal resetStarted
signal resetFinished

## Keep both hunters still until they arrive at their destination.
@export var combat: CombatSuspension
## Hide the camera jump in both directions.
@export var transition: ScreenTransition
## The camera's border colliders must move with the hunters.
@export var camera: AutoCamera
## Both hunters start on opposite sides of this marker.
@export var spawn: Marker2D
## Close only temple doors when starting a new attempt.
@export var doors: Array[Door]
## Crossing the threshold counts only after opening the north door.
@export var northDoor: Door
## Opening the door alone should not start the return trip.
@export var threshold: Area2D

var _players: Array[Player] = []
var _returnPositions: Array[Vector2] = []
var _travelling := false

func _ready() -> void:
	# Keep each return position paired with the same hunter across retries.
	_players.assign(get_tree().get_nodes_in_group("Players"))
	_players.sort_custom(func(a: Player, b: Player): return a.playerIndex < b.playerIndex)
	combat.players.assign(_players)
	EventBus.playerDied.connect(_onPlayerDied)
	PhysicsLayers.detectPlayerPresence(threshold)
	threshold.body_entered.connect(_onThresholdEntered)

func _onPlayerDied(_playerIndex: int) -> void:
	if _travelling:
		return
	_travelling = true
	if _returnPositions.is_empty():
		for player in _players:
			_returnPositions.append(player.global_position)
	# Finish damage signals and physics callbacks before healing or moving bodies.
	_restartTemple.call_deferred()

func _beginTravel() -> void:
	combat.setPaused(&"travel", true)
	resetStarted.emit()
	for player in _players:
		player.releaseGrabs()
		player.stateMachine.interrupt("StateIdle")
		player.velocity = Vector2.ZERO
		if player is Player2:
			player.heavyAttackCharges.clear()
	combat.clearAttacks()

func _restartTemple() -> void:
	_beginTravel()
	await transition.fadeTo(Color.BLACK, transition.deathFadeSeconds)
	for door in doors:
		door.isOpen = false
		door.setOpen(false)
	for player in _players:
		var offset := Vector2(0, -32 if player.playerIndex == 0 else 32)
		_place(player, spawn.global_position + offset)
	camera.snapToPlayers()
	await transition.reveal()
	_finishTravel()

func _onThresholdEntered(body: Node2D) -> void:
	if _travelling or _returnPositions.is_empty() or not northDoor.isOpen:
		return
	if body is Player and _players.has(body):
		_travelling = true
		_returnHome.call_deferred()

func _returnHome() -> void:
	_beginTravel()
	await transition.fadeTo(Color.WHITE, transition.fadeSeconds)
	for i in _players.size():
		_place(_players[i], _returnPositions[i])
	_returnPositions.clear()
	camera.snapToPlayers()
	await transition.reveal()
	_finishTravel()

func _place(player: Player, destination: Vector2) -> void:
	player.setInteractable(null)
	player.global_position = destination
	player.heal(player.maxHp)

func _finishTravel() -> void:
	InputBuffer.discardPresses()
	_travelling = false
	combat.setPaused(&"travel", false)
	resetFinished.emit()
