extends Node

func run() -> void:
	var panel = load("res://Scenes/UserInterface/Menu/SaveSlots.tscn").instantiate()
	add_child(panel)
	panel.openForLobby(false)
	assert(panel.get_node("%Load").disabled)
	panel.openForPause()
	assert(not panel.get_node("%NewSave").disabled)
	assert(not panel.get_node("%Load").visible)
	print("PASS SaveUI")
