extends Node

func run() -> void:
	GlobalStates.startNewGame()
	var world = load("res://Scenes/World/Maps/World.tscn").instantiate()
	add_child(world)
	var checkpoint = world.get_node("StartCheckpoint")
	checkpoint.activate(1)
	var codec = CheckpointState.new()
	var data = codec.capture(world,GlobalStates.session)
	assert(data.checkpoint == GlobalStates.session.checkpointKey)
	assert(not data.has("projectiles") and not data.has("networkIds"))
	assert(codec.restore(world,data) == OK)
	NetworkSession.localGame()
	var rm := ReplicationManager
	var live = bytes_to_var(var_to_bytes(rm.snapshot.capture(world)))
	assert(rm.snapshot.restore(world,live) == OK)
	data.checkpoint = "missing"
	assert(codec.restore(world,data) != OK)
	print("PASS Checkpoints")
