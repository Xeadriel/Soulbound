extends Node

func run() -> void:
	var menu = load("res://Scenes/UserInterface/Menu/MainMenu.tscn").instantiate()
	NetworkSession.attach(NetworkProvider.new())
	add_child(menu)
	assert(menu.get_node("%LocalGame").text == "Local Game")
	assert(menu.get_node("%StartGame").disabled)
	assert(not menu.get_node("%JoinFriend").visible)
	assert(GlobalStates.session == null)
	menu.get_node("%LocalGame").pressed.emit()
	assert(NetworkSession.local)
	assert(NetworkSession.lobby.members == ["A","B"])
	print("PASS Menu")
