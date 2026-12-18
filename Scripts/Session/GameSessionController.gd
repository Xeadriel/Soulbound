extends Node
## A seat owns controls. Character indices stay stable across swaps and migration.

var _local := "A"
var _host := "A"
var _owners: Array[String] = ["A", "B"]
var _online := false

## Validate the whole assignment before rebinding either twin.
func configure(localId: String, hostId: String, owners: Array[String], online: bool) -> Error:
	if owners.size() != 2 or owners[0] == owners[1] or "" in owners:
		return ERR_INVALID_PARAMETER
	if localId not in owners or hostId not in owners:
		return ERR_INVALID_PARAMETER
	if not online and (localId != "A" or hostId != "A" or "B" not in owners):
		return ERR_INVALID_PARAMETER
	_local = localId
	_host = hostId
	_owners = owners.duplicate()
	_online = online
	InputBuffer.resetInput()
	return OK

func isOnline() -> bool:
	return _online

func isWorldAuthority() -> bool:
	return not _online or _local == _host

func isLocallyControlled(characterIndex: int) -> bool:
	return characterIndex in [0, 1] and (not _online or _owners[characterIndex] == _local)

## Remote twins must never consume the local input buffer.
func getLocalInputProfile(characterIndex: int) -> PlayerInputProfile:
	if not isLocallyControlled(characterIndex):
		return null
	return PlayerInputProfile.forPlayer(0 if _online or _owners[characterIndex] == "A" else 1)

func getCharacterOwner(characterIndex: int) -> String:
	return _owners[characterIndex]

func endSession() -> void:
	configure("A", "A", ["A", "B"], false)
	GlobalStates.endSession()
