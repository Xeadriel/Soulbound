extends Node

func run() -> void:
	GlobalStates.startNewGame()
	var tx = WorldTransactions.new()
	var session = GlobalStates.session
	assert(tx.commit(0,0,&"drink",{}))
	assert(not tx.commit(1,0,&"drink",{}))
	assert(session.bottlesWith(GlobalConstants.BottleContent.POTION) == 0)
	var chest = load("res://Scenes/World/WorldObjects/Chest.tscn").instantiate()
	add_child(chest)
	chest.containingItem = GlobalConstants.ItemIndices.SMALL_KEY
	chest.amount = 1
	ReplicationManager.registry.bindSpawn(42,chest)
	assert(tx.commit(0,42,&"interact",{}))
	assert(not tx.commit(1,42,&"interact",{}))
	assert(session.getItemCount(chest.containingItem) == 1)
	print("PASS Transactions")
