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
	lost.connect(_lost)

func attach(value: NetworkProvider) -> void:
	if provider:
		leave()
		provider.shutdown()
		provider.queue_free()
	provider = value
	if not value.get_parent():
		add_child(value)
	value.ownerChanged.connect(func(id):
		if provider == value:
			_platformOwner = id
			if recovery.active and id == selfId():
				_replace.call_deferred())
	value.invited.connect(func(id):
		if provider == value:
			join(id))
	value.joined.connect(func(id,owner):
		if provider == value and _pending and (not _expected or _expected == id):
			_pending = false
			_id = id
			_platformOwner = owner
			if recovery.active:
				recovery.confirmSuccessor(owner,recovery.epoch)
				return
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
				lobby.replaceGuest("")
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
	_expected = ""
	_pending = true
	var result := provider.createLobby()
	provider.logEvent("create lobby result=%d" % result)
	if result:
		_pending = false
	return result

func join(id: String) -> Error:
	if playing or _pending or (_id and lobby.members[1]):
		return ERR_BUSY
	if _id:
		leave()
	_expected = id
	_pending = true
	var result := provider.joinLobby(id)
	provider.logEvent("join lobby result=%d" % result)
	if result:
		_pending = false
		_expected = ""
		error.emit("Could not join lobby")
	return result

func leave() -> void:
	if provider and _id and not local:
		provider.logEvent("leave lobby")
	_sendErrors = 0
	recovery = HostRecovery.new()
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
	_measure()
	if _id and not playing and not isHost() and not lobby.members[1] and Time.get_ticks_msec() >= _retry:
		_retry = Time.get_ticks_msec()+500
		send(&"hello",{})

func send(kind: StringName, body: Dictionary, reliable := true) -> Error:
	if local or not _id:
		return ERR_UNCONFIGURED
	var data := var_to_bytes([VERSION,_id,kind,body])
	_bytes += data.size()
	_packets += 1
	var result := provider.sendReliable(data) if reliable else provider.sendUnreliable(data)
	if result and provider.logNetwork:
		if _sendErrors == 0:
			provider.logEvent("send failed code=%d reliable=%s bytes=%d" % [result,reliable,data.size()])
		_sendErrors += 1
	return result

func submit(kind: StringName, body: Dictionary) -> void:
	if isHost():
		_dispatch(selfId(),kind,body)
	else:
		send(kind,body)

func _receive(sender: String, bytes: PackedByteArray) -> void:
	if not _id or sender not in _members or bytes.size() > 65536:
		return
	_bytes += bytes.size()
	_packets += 1
	var packet = bytes_to_var(bytes)
	if not packet is Array or packet.size()!=4 or packet[1]!=_id or not packet[2] is StringName or not packet[3] is Dictionary:
		return
	if packet[0] != VERSION:
		error.emit("Incompatible Soulbound version")
		return
	_dispatch(sender,packet[2],packet[3])

func _dispatch(user: String, kind: StringName, body: Dictionary) -> void:
	if playing:
		if recovery.active and kind == &"hello":
			_rejoin(user)
			return
		if user in lobby.members:
			if kind == &"ping":
				send(&"pong",body,false)
			elif kind == &"pong" and body.get("at") is int:
				_rtt = Time.get_ticks_msec()-body.at
			elif kind == &"chunk" and not isHost():
				_chunk(body)
			else:
				message.emit(user,kind,body)
		return
	if kind == &"hello" and isHost() and lobby.members[1] in ["",user]:
		if not lobby.members[1]:
			provider.logEvent("Lobby handshake received")
			lobby.replaceGuest(user)
		_sync()
	elif kind == &"state" and not isHost() and user == lobby.members[0]:
		if body.get("members",[]) != [user,selfId()] or not body.get("owners") is Array or body.owners.size()!=2 or not body.get("ready") is Dictionary or not body.get("revision") is int or not body.get("allow") is bool:
			return
		if not lobby.members[1]:
			provider.logEvent("Lobby handshake confirmed")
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
	if not local:
		provider.logEvent("loading host=%s twin=%d revision=%d" % [isHost(),lobby.owners.find(selfId()),lobby.revision])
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
	if frame.size < 1 or frame.size > 8388608 or frame.get("kind") not in [&"initial",&"live"]:
		return
	if not frame.get("id") is int or not frame.get("digest") is String or frame.offset % 900 != 0:
		return
	var kind: StringName = frame.kind
	if not _transfers.has(kind):
		_transfers[kind] = SnapshotBuffer.new()
	var buffer: SnapshotBuffer = _transfers[kind]
	if buffer.push(lobby.revision,frame.id,frame.offset/900,ceili(frame.size/900.0),frame.bytes,frame.digest):
		if buffer.complete.size() == frame.size:
			blobReceived.emit(kind,buffer.complete)

var recovery := HostRecovery.new()

func _lost(user: String) -> void:
	if not playing or not is_instance_valid(ReplicationManager.world):
		return
	if recovery.active:
		recovery.admitted = false
		provider.setJoinable(true)
		return
	recovery.reserve(selfId(),user,ReplicationManager.epoch())
	recovery.lost(user)
	ReplicationManager.live = false
	ReplicationManager.world.add_child(load("res://Scenes/UserInterface/Menu/Reconnect.tscn").instantiate())
	var migrating := not isHost()
	lobby.members = [selfId(),user]
	lobby.revision = recovery.epoch
	GameSessionController.configure(selfId(),selfId(),lobby.owners,true)
	if migrating:
		ReplicationManager.promote()
		recovery.save()
		if _platformOwner == selfId():
			_replace.call_deferred()
	else:
		recovery.confirmSuccessor(selfId(),recovery.epoch)
		provider.setLobbyAccess(false)
		provider.setJoinable(true)

var _platformOwner := ""

func _replace() -> void:
	if not recovery.active or _pending or recovery.confirmed:
		return
	_id = ""
	_expected = ""
	_pending = true
	if provider.recoverHost() != OK:
		_pending = false
		error.emit("Failed to recover Steam lobby")

func _rejoin(user: String) -> void:
	if not recovery.admit(user,lobby.revision):
		return
	provider.setJoinable(false)
	lobby.confirmed = {}
	for member in lobby.members:
		lobby.confirmed[member] = true
	send(&"state",lobby.capture())
	ReplicationManager.beginRejoin()

var _last := 0
var _bytes := 0
var _packets := 0
var _rate := [0,0]
var _rtt := 0
var _sendErrors := 0
var repairs := 0

func metrics() -> Dictionary:
	return {"bytes":_rate[0],"packets":_rate[1],"rtt":_rtt,"repairs":repairs,
		"role":"Host" if isHost() else "Guest","epoch":ReplicationManager.epoch(),
		"entities":ReplicationManager.registry.ids().size()}

func _measure() -> void:
	var now := Time.get_ticks_msec()
	if playing and not local and now-_last >= 1000:
		_rate = [_bytes*1000/(now-_last),_packets*1000/(now-_last)]
		_bytes = 0
		_packets = 0
		_last = now
		if provider.logNetwork:
			provider.logEvent("host=%s live=%s paused=%s recovery=%s epoch=%d rtt_ms=%d bytes_s=%d packets_s=%d send_errors=%d repairs=%d" % [
				isHost(),ReplicationManager.live,get_tree().paused,recovery.active,ReplicationManager.epoch(),
				_rtt,_rate[0],_rate[1],_sendErrors,repairs])
			_sendErrors = 0
		send(&"ping",{"at":now},false)
