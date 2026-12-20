extends Node

func run() -> void:
	var replica = InteractionReplica.new()
	var a = Player.new()
	var b = Player.new()
	ReplicationManager.registry.bindSpawn(1,a)
	ReplicationManager.registry.bindSpawn(2,b)
	replica.travel([Vector2(12,8),Vector2(24,8)],5)
	replica.travel([Vector2.ZERO,Vector2.ZERO],4)
	assert(b.global_position == Vector2(24,8))
	a.free()
	b.free()
	GlobalStates.startNewGame()
	assert(GameSessionController.configure("guest","host",["host","guest"],true) == OK)
	var world = load("res://Scenes/World/Maps/World.tscn").instantiate()
	add_child(world)
	await get_tree().create_timer(2.0).timeout
	var room = world.get_node("2DObjects/Rooms/PuzzleRoom")
	await _checkDoor(room.get_node("DoorTrigger"))
	await _checkTerminal(world,room)
	print("PASS Interactions")

func _checkDoor(door: DoorTrigger) -> void:
	var resting := door.captureLive()
	door.applyLive(resting)
	assert(door.captureLive() == resting, "Resting door changed during sync")
	var opened := {"visible":true,"animation":&"Open","open":true}
	door.applyLive(opened)
	assert(door.is_playing() and door.captureLive() == opened)
	await door.animation_finished
	door.applyLive(opened)
	assert(not door.is_playing(), "Unchanged snapshot restarted door animation")
	var closed := {"visible":true,"animation":&"Close","open":false}
	door.applyLive(closed)
	assert(door.is_playing() and door.captureLive() == closed)
	await door.animation_finished
	door.applyLive(closed)
	assert(not door.is_playing())

func _checkTerminal(world: Node, room: Node) -> void:
	var terminal := room.get_node("PuzzleTerminal") as PuzzleTerminal
	var puzzle := room.get_node("SlippyBoxPushPuzzle") as SlippyBoxPushPuzzle
	var guest := ReplicationManager.registry.resolve(2) as Player
	guest.global_position = terminal.global_position + Vector2(0,44)
	guest.partner.global_position = terminal.global_position - Vector2(0,44)
	world.get_node("2DObjects/AutoCamera").snapToPlayers()
	for i in 5:
		await get_tree().physics_frame
	assert(guest.interactableObject == terminal, "Guest must be inside the terminal area")
	guest.stateMachine.currentState.tryInteract()
	assert(guest.stateMachine.currentState is StateInteracting)
	puzzle.activate()
	var solved := puzzle.captureLive()
	solved.state = SlippyBoxPushPuzzle.PuzzleState.SOLVED
	solved.visible = false
	var notifications := []
	puzzle.solved.connect(func(value): notifications.append(value))
	var delta := {ReplicationManager.registry.idFor(puzzle):solved}
	for revision in [1,2]:
		ReplicationManager.transactions.apply({"revision":revision,"delta":delta})
	for i in 5:
		await get_tree().physics_frame
	assert(guest.stateMachine.currentState.name == "StateIdle", "Guest left in interaction after solve")
	assert(guest.interactableObject == null and notifications == [true])
