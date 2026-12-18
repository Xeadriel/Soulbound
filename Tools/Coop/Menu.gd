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
	var lobby = menu._lobby
	lobby.get_node("Leave").pressed.emit()
	assert(menu._lobby == null)
	lobby._process(0.0)
	print("PASS Menu")
