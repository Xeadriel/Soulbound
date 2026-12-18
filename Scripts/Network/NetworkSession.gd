extends Node
## Own the platform connection across lobby and world scene changes.

signal changed
signal error(reason: String)
signal message(sender: String, kind: StringName, body: Dictionary)
signal startRequested
signal lost(user: String)

const VERSION := "soulbound:1:world1"
var provider: NetworkProvider
var lobby := LobbyState.new()
var local := false
var playing := false
var _id := ""
var _expected := ""
var _members: Array[String] = []
var _pending := false
var _retry := 0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS

func attach(value: NetworkProvider) -> void:
	if provider:
		leave()
		provider.shutdown()
		provider.queue_free()
	provider = value
	if not value.get_parent():
		add_child(value)
	value.invited.connect(func(id):
		if provider == value:
			join(id))
	value.joined.connect(func(id,owner):
		if provider == value and _pending and (not _expected or _expected == id):
			_pending = false
			_id = id
			lobby.reset(owner,"")
			changed.emit())
	value.membersChanged.connect(func(ids):
		if provider == value:
			_members = ids)
	value.disconnected.connect(func(id):
		if provider == value and id in lobby.members:
			if playing:
				lost.emit(id)
			elif isHost():
				lobby.reset(selfId(),"")
				changed.emit()
			else:
				leave())
	value.received.connect(func(sender,data):
		if provider == value:
			_receive(sender,data))
	value.failed.connect(func(reason):
		if provider == value:
			leave()
			error.emit(reason))

func activeLobby() -> String:
	return _id

func selfId() -> String:
	return "A" if local else provider.localId()

func isHost() -> bool:
	return local or (lobby.members.size() == 2 and lobby.members[0] == selfId())

func localGame() -> void:
	leave()
	local = true
	_id = "local"
	lobby.reset("A","B")
	changed.emit()

func host() -> Error:
	if playing or _pending or _id:
		return ERR_BUSY
	_pending = true
	var result := provider.createLobby()
	if result:
		_pending = false
	return result

func join(id: String) -> Error:
	if playing or _pending or (_id and lobby.members[1]):
		return ERR_BUSY
	leave()
	_expected = id
	_pending = true
	var result := provider.joinLobby(id)
	if result:
		_pending = false
		error.emit("Could not join lobby")
	return result

func leave() -> void:
	_pending = false
	_transfers.clear()
	_id = ""
	_expected = ""
	_members = []
	playing = false
	local = false
	lobby = LobbyState.new()
	if provider:
		provider.leaveLobby()
	changed.emit()

func _process(_delta: float) -> void:
	if _id and not playing and not isHost() and not lobby.members[1] and Time.get_ticks_msec() >= _retry:
		_retry = Time.get_ticks_msec()+500
		send(&"hello",{})

func send(kind: StringName, body: Dictionary, reliable := true) -> Error:
	if local or not _id:
		return ERR_UNCONFIGURED
	var data := var_to_bytes([VERSION,_id,kind,body])
	return provider.sendReliable(data) if reliable else provider.sendUnreliable(data)

func submit(kind: StringName, body: Dictionary) -> void:
	if isHost():
		_dispatch(selfId(),kind,body)
	else:
		send(kind,body)

func _receive(sender: String, bytes: PackedByteArray) -> void:
	if not _id or sender not in _members or bytes.size() > 65536:
		return
	var packet = bytes_to_var(bytes)
	if not packet is Array or packet.size()!=4 or packet[1]!=_id or not packet[2] is StringName or not packet[3] is Dictionary:
		return
	if packet[0] != VERSION:
		error.emit("Incompatible Soulbound version")
		return
	_dispatch(sender,packet[2],packet[3])

func _dispatch(user: String, kind: StringName, body: Dictionary) -> void:
	if playing:
		if user in lobby.members:
			if kind == &"chunk" and not isHost():
				_chunk(body)
			else:
				message.emit(user,kind,body)
		return
	if kind == &"hello" and isHost() and not lobby.members[1]:
		lobby.reset(selfId(),user)
		_sync()
	elif kind == &"state" and not isHost() and user == lobby.members[0]:
		if body.get("members",[]) != [user,selfId()] or not body.get("owners") is Array or body.owners.size()!=2 or not body.get("ready") is Dictionary or not body.get("revision") is int or not body.get("allow") is bool:
			return
		lobby.apply(body)
		changed.emit()
		if lobby.canStart():
			_start()
	elif kind == &"choice" and isHost() and user in lobby.members:
		if local:
			user = body.seat
		if body.get("twin") is int:
			lobby.choose(user,body.twin)
		elif body.get("ready") is bool and body.get("revision") == lobby.revision:
			lobby.ready(user,body.ready)
		_sync()

func setAccess(allow: bool) -> void:
	if isHost() and not local and provider.setLobbyAccess(allow) == OK:
		lobby.allowFriends = allow
	_sync()

func _sync() -> void:
	if not local and lobby.members[1]:
		send(&"state",lobby.capture())
	changed.emit()
	if lobby.canStart():
		_start()

func _start() -> void:
	if playing:
		return
	playing = true
	if isHost() and not local:
		provider.setJoinable(false)
	startRequested.emit()

signal blobReceived(kind: StringName, bytes: PackedByteArray)
var _transfers := {}
var _serial := 0

func sendBlob(kind: StringName, bytes: PackedByteArray) -> Error:
	if bytes.size() > 8388608 or bytes.is_empty():
		return ERR_INVALID_DATA
	_serial += 1
	var digest := _checksum(bytes)
	for i in range(0,bytes.size(),900):
		var err := send(&"chunk",{"kind":kind,"id":_serial,"offset":i,"size":bytes.size(),
			"digest":digest,"bytes":bytes.slice(i,i+900)})
		if err:
			return err
	return OK

func _checksum(bytes: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish().hex_encode()

func _chunk(frame: Dictionary) -> void:
	if not frame.get("bytes") is PackedByteArray or not frame.get("size") is int or not frame.get("offset") is int:
		return
	if frame.size < 1 or frame.size > 8388608 or frame.bytes.size() > 900 or frame.get("kind") not in [&"initial",&"live"]:
		return
	var kind: StringName = frame.kind
	if frame.offset == 0:
		_transfers[kind] = {"id":frame.id,"bytes":PackedByteArray()}
	var current: Dictionary = _transfers.get(kind,{})
	if current.get("id") != frame.id or current.bytes.size() != frame.offset:
		return
	if frame.offset+frame.bytes.size() > frame.size:
		return
	current.bytes.append_array(frame.bytes)
	if current.bytes.size() == frame.size:
		_transfers.erase(kind)
		if _checksum(current.bytes) == frame.digest:
			blobReceived.emit(kind,current.bytes)
