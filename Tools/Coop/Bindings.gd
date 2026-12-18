extends Node

func run() -> void:
	GameSessionController.configure("g","h",["h","g"],true)
	var world = load("res://Scenes/World/Maps/World.tscn").instantiate()
	add_child(world)
	var mage = world.get_node("2DObjects/Players/Player2")
	var melee = world.get_node("2DObjects/Players/Player")
	assert(mage.inputProfile == PlayerInputProfile.forPlayer(0))
	assert(melee.inputProfile == null)
	assert(not melee.stateMachine.is_physics_processing())
	var inventory = world.find_child("Inventory", true, false)
	var action := InputEventAction.new()
	action.pressed = true
	for key in ["right2","right"]:
		action.action = key
		InputBuffer._unhandled_input(action)
		inventory.readLocalInput()
		assert(inventory.playerSelectedIndex == ([0,0] if key=="right2" else [0,1]))
	GameSessionController.configure("A","A",["B","A"],false)
	action.action = "right2"
	InputBuffer._unhandled_input(action)
	inventory.readLocalInput()
	assert(inventory.playerSelectedIndex == [1,1])
	print("PASS Bindings")
