class_name NetworkProvider extends Node
## Opaque identities keep the session independent of platform accounts.

signal invited(lobby: String)
signal joined(lobby: String, host: String)
signal membersChanged(ids: Array[String])
signal ownerChanged(id: String)
signal received(sender: String, data: PackedByteArray)
signal failed(reason: String)
signal disconnected(id: String)

## Enabled for the co-op playtest. Set false before exporting to disable file logging.
var logNetwork := true
var logPath := ""
var _logFile: FileAccess

func _init() -> void:
	invited.connect(func(_id): logEvent("invited"))
	joined.connect(func(_id,host): logEvent("joined host=%s" % (host == localId())))
	membersChanged.connect(func(ids): logEvent("members=%d" % ids.size()))
	ownerChanged.connect(func(id): logEvent("owner changed local=%s" % (id == localId())))
	failed.connect(func(_reason): logEvent("provider failed"))
	disconnected.connect(func(_id): logEvent("disconnected"))

## Use fixed labels and numeric diagnostics only. Never pass packet data or account IDs.
func logEvent(event: String) -> void:
	if not logNetwork:
		return
	var utc := Time.get_datetime_string_from_system(true)
	if not _logFile:
		logPath = "user://network-%s-%d-%d.log" % [utc.replace(":","-"),OS.get_process_id(),Time.get_ticks_usec()]
		_logFile = FileAccess.open(logPath,FileAccess.WRITE)
		if not _logFile:
			logNetwork = false
			push_warning("Network logging disabled. Cannot open log file.")
			return
		print("Network log: ",ProjectSettings.globalize_path(logPath))
	_logFile.store_line("%sZ +%dms %s" % [utc,Time.get_ticks_msec(),event])
	_logFile.flush()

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
