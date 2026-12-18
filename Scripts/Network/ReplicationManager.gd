extends Node
## A loading generation owns one frozen entity table and one readiness barrier.

var registry := NetworkEntityRegistry.new()
var world: Node
var live := false
var _gate := LoadBarrier.new()
var _deadline := 0
var _remoteDigest := ""
var _stateReady := false
var _navReady := false
var _sent := false
var _loadEpoch := 0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	accepted.connect(_applyFrame)
	NetworkSession.message.connect(_message)
	NetworkSession.blobReceived.connect(_blob)

func begin() -> void:
	live = false
	latest = {}
	_repair = false
	_remoteDigest = ""
	_stateReady = false
	_navReady = false
	_sent = false
	_loadEpoch = NetworkSession.lobby.revision
	_window.reset(_loadEpoch)
	_lastReliable = 0
	_sequences.clear()
	_outbox.clear()
	_gate.begin(_loadEpoch,NetworkSession.lobby.members)
	_deadline = Time.get_ticks_msec()+30000

func bindWorld(root: Node) -> Error:
	twins = [PlayerReplica.new(),PlayerReplica.new()]
	_lastAction.clear()
	shots = ProjectileReplica.new()
	enemies = EnemyReplica.new()
	transactions = WorldTransactions.new()
	interactions = InteractionReplica.new()
	world = root
	registry = NetworkEntityRegistry.new()
	if registry.indexWorld(root) != OK:
		return ERR_INVALID_DATA
	if WorldStart.pending:
		if CheckpointState.new().restore(world,WorldStart.pending) != OK:
			WorldStart.pending = {}
			_abort.call_deferred("Incompatible checkpoint")
			return ERR_INVALID_DATA
	if not GameSessionController.isOnline():
		live = true
		return OK
	root.get_node("EnemyNavigation").navigationReady.connect(_baked)
	NetworkSession.send(&"digest",{"value":registry.registryDigest()})
	if _remoteDigest:
		_verify()
	return OK

func verifyRegistry(remoteDigest: String) -> Error:
	return OK if remoteDigest == registry.registryDigest() else ERR_INVALID_DATA

func _verify() -> void:
	if verifyRegistry(_remoteDigest) != OK:
		_abort("World mismatch: %s vs %s" % [registry.registryDigest(),_remoteDigest])
	elif GameSessionController.isWorldAuthority() and not _stateReady:
		if NetworkSession.recovery.active:
			sendSnapshot()
			_stateReady = true
			_ack()
			return
		_stateReady = NetworkSession.sendBlob(&"initial",var_to_bytes({"session":GlobalStates.session.captureShared(),"checkpoint":WorldStart.pending})) == OK
		_ack()

func _blob(kind: StringName, bytes: PackedByteArray) -> void:
	if kind == &"live" and not GameSessionController.isWorldAuthority():
		var full = bytes_to_var(bytes)
		if not full is Dictionary or full.get("epoch") != _loadEpoch or not full.get("registry") is Dictionary or full.registry.get("digest") != registry.registryDigest():
			return
		if _repair or not live:
			if snapshot.restore(world,full) != OK:
				return
			_repair = false
		latest = full
		if _deadline:
			_stateReady = true
			_navReady = false
			world.get_node("EnemyNavigation").requestRebake()
		return
	if kind == &"initial" and not GameSessionController.isWorldAuthority() and _deadline:
		var data = bytes_to_var(bytes)
		if not data is Dictionary or not data.get("session") is Dictionary or GlobalStates.session.applyShared(data.session) != OK:
			_abort("Invalid initial state")
			return
		if data.get("checkpoint"):
			_navReady = false
			if CheckpointState.new().restore(world,data.checkpoint) != OK:
				_abort("Checkpoint mismatch")
				return
		_stateReady = true
		_ack()

func _baked() -> void:
	_navReady = true
	_ack()

func _ack() -> void:
	if not _stateReady or not _navReady or _sent or not _remoteDigest:
		return
	_sent = true
	NetworkSession.submit(&"loaded",{"epoch":_loadEpoch})

func _message(sender: String, kind: StringName, data: Dictionary) -> void:
	if not _deadline:
		if kind == &"repair" and GameSessionController.isWorldAuthority():
			sendSnapshot()
		if kind == &"check" and not GameSessionController.isWorldAuthority() and data.get("revision") == transactions.revision:
			if snapshot.digest(transactions.capture()) != data.get("digest"):
				requestRepair()
		if live and kind == &"frame":
			_frame(sender,data)
		return
	match kind:
		&"digest":
			_remoteDigest = data.get("value","")
			if is_instance_valid(world) and world.is_inside_tree():
				_verify()
		&"loaded":
			if GameSessionController.isWorldAuthority() and _gate.acknowledge(data.get("epoch",-1),sender):
				NetworkSession.send(&"go",{"epoch":_loadEpoch})
				_release()
		&"go":
			if sender == NetworkSession.lobby.members[0] and data.get("epoch") == _loadEpoch and _sent:
				_release()

func _release() -> void:
	if NetworkSession.recovery.active:
		NetworkSession.recovery.synchronized = true
		if not NetworkSession.recovery.resume(_loadEpoch):
			return
	_deadline = 0
	live = true
	InputBuffer.resetInput()
	PauseCoordinator.hold(&"loading",false)

func _abort(reason: String) -> void:
	_deadline = 0
	push_error(reason)
	if NetworkSession.recovery.active:
		NetworkSession.recovery.admitted = false
		NetworkSession.provider.setJoinable(true)
		return
	PauseCoordinator.hold(&"loading",false)
	GameSessionController.endSession()
	NetworkSession.playing = false
	NetworkSession.lobby.confirmed.clear()
	get_tree().change_scene_to_file("res://Scenes/UserInterface/Menu/MainMenu.tscn")

func _process(_delta: float) -> void:
	if live and _outbox:
		_flushReliable()
	if live and GameSessionController.isOnline() and not get_tree().paused and is_instance_valid(world):
		_tickPlayers()
		if GameSessionController.isWorldAuthority() and Engine.get_process_frames()%6 == 0:
			transactions.publishChanges()
		shots.tick(world,clock.due("shot",Time.get_ticks_msec()))
		enemies.tick(world,clock.due("enemy",Time.get_ticks_msec()))
	if live and GameSessionController.isOnline() and GameSessionController.isWorldAuthority() and is_instance_valid(world):
		var now := Time.get_ticks_msec()
		if clock.due("recovery",now):
			sendSnapshot()
		if clock.due("check",now):
			NetworkSession.send(&"check",{"revision":transactions.revision,"digest":snapshot.digest(transactions.capture())})
	if _deadline and Time.get_ticks_msec() > _deadline:
		_abort("World synchronization timed out")

signal accepted(sender: String, kind: StringName, id: int, data: Dictionary)
var _window := FrameWindow.new()
var clock := ReplicaClock.new()
var _sequences := {}
var _lastReliable := 0
var _outbox: Array[Dictionary] = []

func publish(kind: StringName, id: int, data: Dictionary, reliable: bool = true) -> void:
	if not live or not GameSessionController.isOnline():
		return
	var stream := "event" if reliable else "%s/%d" % [kind,id]
	var seq := int(_sequences.get(stream,0))+1
	_sequences[stream] = seq
	var frame := {"epoch":_loadEpoch,"seq":seq,"kind":kind,"id":id,"data":data,"reliable":reliable}
	if reliable:
		_outbox.append(frame.duplicate(true))
		_flushReliable()
	else:
		NetworkSession.send(&"frame",frame,false)

## The transport only guarantees delivery after accepting a packet.
func _flushReliable() -> void:
	while _outbox:
		if NetworkSession.send(&"frame",_outbox[0]) != OK:
			if _outbox.size() >= 128 and NetworkSession.playing:
				for user in NetworkSession.lobby.members:
					if user != NetworkSession.selfId():
						NetworkSession.lost.emit(user)
			return
		_outbox.pop_front()

func requestRepair() -> void:
	NetworkSession.repairs += 1
	_repair = true
	NetworkSession.send(&"repair",{})

func _frame(sender: String, frame: Dictionary) -> void:
	if not frame.get("id") is int or not frame.get("seq") is int or frame.get("epoch") != _loadEpoch:
		return
	if not frame.get("data") is Dictionary or not frame.get("reliable") is bool or not frame.get("kind") is StringName:
		return
	var id: int = frame.id
	var kind: StringName = frame.kind
	match kind:
		&"pose",&"action",&"hit",&"interaction",&"cursor",&"pauseRequest":
			if id not in [1,2] or GameSessionController.getCharacterOwner(id-1) != sender:
				return
		&"enemy",&"world",&"menu",&"travel",&"spawnEnemy":
			if sender != NetworkSession.lobby.members[0]:
				return
		&"shot",&"retire",&"impact":
			if id < (1<<48):
				return
		_:
			return
	var stream := "event" if frame.reliable else "%s/%d" % [kind,id]
	if frame.reliable and frame.seq > _lastReliable+1:
		requestRepair()
		return
	if not _window.accept(_loadEpoch,sender,stream,frame.seq):
		return
	if frame.reliable:
		_lastReliable = frame.seq
	accepted.emit(sender,kind,id,frame.data)

var interactions := InteractionReplica.new()
var transactions := WorldTransactions.new()
var combat := CombatEvents.new()
var shots := ProjectileReplica.new()
var enemies := EnemyReplica.new()
var twins := [PlayerReplica.new(),PlayerReplica.new()]
var _lastAction := []

func _tickPlayers() -> void:
	var now := Time.get_ticks_msec()
	var due := clock.due("pose",now)
	for twin in 2:
		var player := registry.resolve(twin+1) as Player
		if not player:
			continue
		var replica: PlayerReplica = twins[twin]
		if GameSessionController.isLocallyControlled(twin):
			var data := replica.capture(player)
			var action := [data.machine.name,data.hp,data.block,data.redirect,data.solid,data.anim]
			if action != _lastAction:
				_lastAction = action
				publish(&"action",twin+1,data)
			elif due:
				publish(&"pose",twin+1,data,false)
		elif not replica._times.is_empty():
			player.global_position = replica.sample(now-80)

func _applyFrame(_sender: String, kind: StringName, id: int, data: Dictionary) -> void:
	if kind == &"travel":
		interactions.apply(data)
	if kind == &"interaction":
		transactions.receive(id-1,data)
	elif kind == &"world":
		transactions.apply(data)
	if kind in [&"shot",&"retire",&"impact"]:
		shots.receive(_sender,kind,id,data)
	if kind == &"hit" and GameSessionController.isWorldAuthority():
		combat.reportHit(id-1,data.target,data.attack)
	if kind in [&"enemy",&"spawnEnemy"]:
		enemies.receive(kind,id,data)
		# A completed warning and its spawned actor share one reliable event.
		if kind == &"spawnEnemy" and data.get("spawner") is int and data.get("wave") is Dictionary:
			if not latest.has("waves"):
				latest.waves = {}
			latest.waves[data.spawner] = data.wave
	if kind in [&"pose",&"action"] and registry.resolve(id) is Player:
		twins[id-1].apply(registry.resolve(id),data)

var snapshot := LiveSnapshot.new()
var latest := {}
var _repair := false

func epoch() -> int:
	return _loadEpoch

func sequence() -> int:
	return _sequences.get("event",0)

func acceptBaseline(value: int) -> void:
	_lastReliable = value
	_window.reset(_loadEpoch)
	_window.accept(_loadEpoch,NetworkSession.lobby.members[0],"event",value)

func sendSnapshot() -> void:
	if not GameSessionController.isWorldAuthority() or not is_instance_valid(world):
		return
	latest = snapshot.capture(world)
	NetworkSession.sendBlob(&"live",var_to_bytes(latest))

func promote() -> void:
	for id in registry.ids():
		var node := registry.resolve(id)
		if node is Enemy:
			enemies.promote(node)
		if node is EnemySpawner and latest.has("waves") and latest.waves.has(id):
			node.restoreWave(latest.waves[id])
		if node is Room and latest.has("rooms") and latest.rooms.has(id):
			node.isAwake = latest.rooms[id][0]
			node._bothPlayersWereIn = latest.rooms[id][1]
	# Never reuse the previous host's runtime IDs.
	var state := registry.capture()
	for id in registry.ids()+state.retired.keys():
		var author: int = (id >> 48)-1
		if author in [0,1,2]:
			state.counters[author] = maxi(state.counters[author],id & ((1<<48)-1))
	registry.restore(state)

func beginRejoin() -> void:
	var retained := latest
	begin()
	latest = retained
	_navReady = true
	NetworkSession.send(&"digest",{"value":registry.registryDigest()})
