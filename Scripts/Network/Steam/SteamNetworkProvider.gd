class_name SteamNetworkProvider extends NetworkProvider
## Poll the peer manually. Never install it on SceneMultiplayer as a second reader.

const BUILD := "soulbound-world-1"
const LOBBY_STATE_CLIENT := 4
const JOIN_ERRORS := {
	2:"Lobby no longer exists", 3:"Invite required or access denied", 4:"Lobby is full",
	5:"Steam could not join the lobby", 6:"Banned from lobby", 7:"Limited Steam account",
	8:"Lobby is disabled", 9:"Steam community restriction", 10:"Blocked by a member",
	11:"A member is blocked", 15:"Too many join attempts"
}
var _joinResponse := 0
var _steam
var _peer
var _lobby := 0
var _owner := ""
var _members: Array[String] = []
var _remote := 0
var _deadline := 0
var _refresh := 0
var _expected := 0

static func launchLobby(args: PackedStringArray) -> String:
	var i := args.find("+connect_lobby")
	if i >= 0 and i+1 < args.size():
		var id := args[i+1]
		if id.to_int() > 0 and str(id.to_int()) == id:
			return id
	return ""

static func initArgs(appId: int) -> Array:
	return [false, appId, false]

func initialize() -> Error:
	logEvent("Steam initialization requested")
	if _steam:
		return OK
	if not Engine.has_singleton("Steam") or not ClassDB.class_exists("SteamMultiplayerPeer"):
		return ERR_UNAVAILABLE
	var api = Engine.get_singleton("Steam")
	var app := int(ProjectSettings.get_setting("steam/initialization/app_id", 0))
	# Only steamInitEx uses SteamAPIInitResult codes. steamInit returns 1 on success.
	var result: Dictionary = api.callv("steamInitEx", initArgs(app))
	logEvent("Steam initialization status=%d" % result.get("status",-1))
	if result.get("status", -1) != 0:
		return ERR_CANT_CONNECT
	_steam = api
	process_mode = PROCESS_MODE_ALWAYS
	_steam.join_requested.connect(_invite)
	_steam.lobby_joined.connect(_steamJoined)
	var target := launchLobby(OS.get_cmdline_args())
	if target.is_empty():
		target = launchLobby(str(api.getLaunchCommandLine()).split(" ", false))
	if target:
		_invite.call_deferred(int(target), 0)
	return OK

func _invite(id: int, _sender: int) -> void:
	if _steam and id > 0:
		invited.emit(str(id))

func localId() -> String:
	return str(_steam.getSteamID()) if _steam else ""

func capabilities() -> Dictionary:
	return {"overlay": true, "discovery": true}

func friends() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if _steam:
		for i in _steam.getFriendCount(4):
			var id: int = _steam.getFriendByIndex(i,4)
			var info: Dictionary = _steam.getFriendGamePlayed(id)
			var lobby := int(info.get("lobby",info.get("lobby_id",0)))
			var row := {"id":str(id),"name":_steam.getFriendPersonaName(id)}
			if lobby and _steam.getLobbyData(lobby,"build") == BUILD and _steam.getLobbyData(lobby,"open") == "1" and _steam.getNumLobbyMembers(lobby) == 1:
				row.lobby = str(lobby)
			list.append(row)
	return list

func getJoinableFriends() -> Array[Dictionary]:
	return friends().filter(func(row): return row.has("lobby"))

func _prepare(id: int) -> Error:
	if not _steam or _peer:
		return ERR_UNAVAILABLE
	_expected = id
	_joinResponse = 0
	_peer = ClassDB.instantiate("SteamMultiplayerPeer")
	_deadline = Time.get_ticks_msec()+15000
	_peer.lobby_created.connect(_created.bind(_peer.get_instance_id()))
	return OK

func createLobby() -> Error:
	if _prepare(0) != OK:
		return ERR_UNAVAILABLE
	var error: Error = _peer.create_lobby(0,2)
	if error:
		leaveLobby()
	return error

func joinLobby(lobby: String) -> Error:
	if not lobby.is_valid_int() or lobby.to_int() <= 0 or _prepare(int(lobby)) != OK:
		return ERR_INVALID_PARAMETER
	var error: Error = _peer.connect_lobby(int(lobby))
	if error:
		leaveLobby()
	return error

func _created(result: int, lobby: int, generation: int) -> void:
	if _peer and generation == _peer.get_instance_id() and not _expected:
		_enter(lobby,result)

func _steamJoined(lobby: int, _permissions: int, _locked: bool, result: int) -> void:
	# Steam reports rejections that the 4.4 peer does not forward. Finish after callbacks.
	if _peer and _deadline and _expected and lobby == _expected:
		_joinResponse = result
		logEvent("Steam join response=%d" % result)

func _enter(lobby: int, result: int) -> void:
	if _lobby:
		return
	logEvent("Steam lobby callback result=%d" % result)
	if result != 1 or lobby <= 0:
		leaveLobby()
		var reason: String = JOIN_ERRORS.get(result,"Lobby unavailable") if _expected else "Lobby creation failed"
		failed.emit("Steam: %s (%d)" % [reason,result])
		return
	_lobby = lobby
	_deadline = 0
	_owner = str(_steam.getLobbyOwner(lobby))
	if not _expected:
		_steam.setLobbyData(lobby,"build",BUILD)
		_steam.setLobbyData(lobby,"open","0")
	joined.emit(str(lobby),_owner)

func _process(_delta: float) -> void:
	if not _steam:
		return
	_steam.run_callbacks()
	if not _peer:
		return
	_peer.poll()
	var now := Time.get_ticks_msec()
	if _deadline and _expected:
		if _joinResponse > 1:
			_enter(_expected,_joinResponse)
			return
		# This module can enter CLIENT without emitting the peer's lobby_joined signal.
		if _peer.get_state() == LOBBY_STATE_CLIENT and _peer.get_lobby_id() == _expected:
			logEvent("Peer confirmed requested lobby")
			_enter(_expected,1)
	if _deadline and now > _deadline:
		logEvent("Steam lobby timed out state=%d response=%d" % [_peer.get_state(),_joinResponse])
		leaveLobby()
		failed.emit("Steam lobby timed out")
		return
	if not _lobby:
		return
	if now >= _refresh:
		_refresh = now + 250
		_refreshMembers()
	while _peer and _peer.get_available_packet_count() > 0:
		var sender := str(_peer.get_steam64_from_peer_id(_peer.get_packet_peer()))
		var bytes: PackedByteArray = _peer.get_packet()
		if sender in _members and sender != localId():
			received.emit(sender,bytes)

func _refreshMembers() -> void:
	var ids: Array[String] = []
	_remote = 0
	for i in _steam.getNumLobbyMembers(_lobby):
		var id: int = _steam.getLobbyMemberByIndex(_lobby,i)
		ids.append(str(id))
		if str(id) != localId():
			_remote = _peer.get_peer_id_from_steam64(id)
	var owner := str(_steam.getLobbyOwner(_lobby))
	if owner != _owner and owner != "0":
		_owner = owner
		ownerChanged.emit(owner)
	if ids != _members:
		var previous := _members
		_members = ids
		membersChanged.emit(ids)
		for id in previous:
			if id not in ids:
				disconnected.emit(id)

func _send(data: PackedByteArray, mode: MultiplayerPeer.TransferMode) -> Error:
	if not _peer or _remote <= 0:
		return ERR_UNCONFIGURED
	_peer.set_target_peer(_remote)
	_peer.transfer_mode = mode
	return _peer.put_packet(data)

func sendReliable(data: PackedByteArray) -> Error:
	return _send(data,MultiplayerPeer.TRANSFER_MODE_RELIABLE)

func sendUnreliable(data: PackedByteArray) -> Error:
	return _send(data,MultiplayerPeer.TRANSFER_MODE_UNRELIABLE)

func setLobbyAccess(allow: bool) -> Error:
	if not _lobby or not _steam.setLobbyType(_lobby,1 if allow else 0):
		return FAILED
	_steam.setLobbyData(_lobby,"open","1" if allow else "0")
	return OK

func setJoinable(value: bool) -> Error:
	if not _lobby:
		return ERR_UNCONFIGURED
	_peer.set_lobby_joinable(value)
	if not value:
		_steam.setLobbyData(_lobby,"open","0")
	return OK

func invitePlayer(user: String) -> Error:
	var sent: bool = _lobby != 0 and _steam.inviteUserToLobby(_lobby,int(user))
	logEvent("invite sent=%s" % sent)
	return OK if sent else FAILED

func openInviteOverlay() -> Error:
	if not _lobby:
		return ERR_UNCONFIGURED
	logEvent("invite overlay requested")
	_steam.activateGameOverlayInviteDialog(_lobby)
	return OK

func leaveLobby() -> void:
	var peer = _peer
	_peer = null
	if peer:
		peer.close()
	if _lobby:
		_steam.leaveLobby(_lobby)
	_lobby = 0
	_members = []
	_remote = 0
	_deadline = 0

func recoverHost() -> Error:
	leaveLobby()
	return createLobby()

func shutdown() -> void:
	leaveLobby()
	if _steam:
		_steam.join_requested.disconnect(_invite)
		_steam.lobby_joined.disconnect(_steamJoined)
		# The built-in module shuts down its singleton during engine teardown.
		# Calling steamShutdown here crashes the 4.4 MultiplayerPeer build on exit.
		_steam = null

func _exit_tree() -> void:
	shutdown()
