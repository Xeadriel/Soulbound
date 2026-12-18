class_name NetworkProvider extends Node
## Opaque identities keep the session independent of platform accounts.

signal invited(lobby: String)
signal joined(lobby: String, host: String)
signal membersChanged(ids: Array[String])
signal ownerChanged(id: String)
signal received(sender: String, data: PackedByteArray)
signal failed(reason: String)
signal disconnected(id: String)

func initialize() -> Error:
	return ERR_UNAVAILABLE

func createLobby() -> Error:
	return ERR_UNAVAILABLE

func joinLobby(_lobby: String) -> Error:
	return ERR_UNAVAILABLE

func invitePlayer(_user: String) -> Error:
	return ERR_UNAVAILABLE

func openInviteOverlay() -> Error:
	return ERR_UNAVAILABLE

func setLobbyAccess(_friends: bool) -> Error:
	return ERR_UNAVAILABLE

func setJoinable(_value: bool) -> Error:
	return ERR_UNAVAILABLE

func sendReliable(_data: PackedByteArray) -> Error:
	return ERR_UNAVAILABLE

func sendUnreliable(_data: PackedByteArray) -> Error:
	return ERR_UNAVAILABLE

func recoverHost() -> Error:
	return ERR_UNAVAILABLE

func leaveLobby() -> void:
	pass

func shutdown() -> void:
	leaveLobby()

func getJoinableFriends() -> Array[Dictionary]:
	return []

func friends() -> Array[Dictionary]:
	return []

func capabilities() -> Dictionary:
	return {}

func localId() -> String:
	return ""
