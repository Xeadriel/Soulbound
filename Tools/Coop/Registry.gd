extends Node

func run() -> void:
	var worlds := []
	for i in 2:
		var world = load("res://Scenes/World/Maps/World.tscn").instantiate()
		for label in ["Bonus","Second"]:
			var chest := Chest.new()
			chest.name = label
			world.add_child(chest)
		add_child(world)
		worlds.append(world)
	var a = NetworkEntityRegistry.new()
	var b = NetworkEntityRegistry.new()
	assert(a.indexWorld(worlds[0]) == OK)
	assert(b.indexWorld(worlds[1]) == OK)
	assert(a.registryDigest() == b.registryDigest())
	assert(a.idFor(worlds[1].get_node("Bonus")) == 0)
	var id = a.idFor(worlds[0].get_node("Bonus"))
	assert(id > 2 and b.resolve(id) == worlds[1].get_node("Bonus"))
	worlds[1].move_child(worlds[1].get_node("Bonus"),-1)
	var changed = NetworkEntityRegistry.new()
	assert(changed.indexWorld(worlds[1]) == OK)
	assert(changed.registryDigest() != a.registryDigest())
	a.retire(id)
	assert(a.resolve(id) == null)
	print("PASS Registry")
