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
	NetworkSession.message.connect(_message)
	NetworkSession.blobReceived.connect(_blob)

func begin() -> void:
	live = false
	_remoteDigest = ""
	_stateReady = false
	_navReady = false
	_sent = false
	_loadEpoch = NetworkSession.lobby.revision
	_gate.begin(_loadEpoch,NetworkSession.lobby.members)
	_deadline = Time.get_ticks_msec()+30000

func bindWorld(root: Node) -> Error:
	world = root
	registry = NetworkEntityRegistry.new()
	if registry.indexWorld(root) != OK:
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
		_stateReady = NetworkSession.sendBlob(&"initial",var_to_bytes(GlobalStates.session.captureShared())) == OK
		_ack()

func _blob(kind: StringName, bytes: PackedByteArray) -> void:
	if kind == &"initial" and not GameSessionController.isWorldAuthority() and _deadline:
		var data = bytes_to_var(bytes)
		if not data is Dictionary or GlobalStates.session.applyShared(data) != OK:
			_abort("Invalid initial state")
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
	_deadline = 0
	live = true
	InputBuffer.resetInput()
	get_tree().paused = false

func _abort(reason: String) -> void:
	_deadline = 0
	push_error(reason)
	get_tree().paused = false
	GameSessionController.endSession()
	NetworkSession.playing = false
	NetworkSession.lobby.confirmed.clear()
	get_tree().change_scene_to_file("res://Scenes/UserInterface/Menu/MainMenu.tscn")

func _process(_delta: float) -> void:
	if _deadline and Time.get_ticks_msec() > _deadline:
		_abort("World synchronization timed out")
