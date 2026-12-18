extends Node
## Keep direct map launches usable without going through the lobby.

func ensureLocal() -> void:
	if GlobalStates.session == null:
		GlobalStates.startNewGame()

func begin(owners: Array[String], online: bool, _initial: Dictionary) -> Error:
	var result := GameSessionController.configure(NetworkSession.selfId(), NetworkSession.lobby.members[0], owners, online)
	if result != OK:
		return result
	if not NetworkSession.isHost() or NetworkSession.lobby.slot.is_empty():
		pending = {}
	GlobalStates.startNewGame()
	if online:
		ReplicationManager.begin()
	PauseCoordinator.reset()
	PauseCoordinator.hold(&"loading",online)
	return get_tree().change_scene_to_file("res://Scenes/World/Maps/World.tscn")

var pending := {}

func loadSlot(id: String) -> Error:
	var data := SaveManager.new().readSlot(id)
	if not data or data.get("map") != "res://Scenes/World/Maps/World.tscn":
		return ERR_INVALID_DATA
	pending = data
	return OK
