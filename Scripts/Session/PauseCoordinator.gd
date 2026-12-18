extends Node
## A menu close cannot release a loading or recovery hold.

signal changed(open: bool, page: int)
signal moved(twin: int, index: int)
var revision := 0
var page := 0
var cursors := [0,0]
var _holds := {}

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	ReplicationManager.accepted.connect(_receive)

func reset() -> void:
	revision = 0
	page = 0
	cursors = [0,0]
	_holds.clear()
	hold(&"manual",false)

func hold(reason: StringName, enabled: bool) -> void:
	if enabled:
		_holds[reason] = true
	else:
		_holds.erase(reason)
	get_tree().paused = isPaused()
	InputBuffer.resetInput()

func isPaused() -> bool:
	return not _holds.is_empty()

func requestMenu(open: bool, target: int, expected: int) -> bool:
	if target not in [0,1,2] or revision != expected or _holds.has(&"loading") or _holds.has(&"disconnect"):
		return false
	if not GameSessionController.isWorldAuthority():
		var id := 1 if GameSessionController.isLocallyControlled(0) else 2
		ReplicationManager.publish(&"pauseRequest",id,{"open":open,"page":target,"revision":expected})
		return true
	if open and GameSessionController.isOnline():
		ReplicationManager.transactions.publishChanges()
	revision += 1
	page = target
	hold(&"manual",open)
	changed.emit(open,page)
	ReplicationManager.publish(&"menu",0,capture())
	return true

func capture() -> Dictionary:
	return {"open":_holds.has(&"manual"),"page":page,"revision":revision,"cursors":cursors.duplicate()}

func apply(data: Dictionary) -> void:
	revision = data.revision
	page = data.page
	hold(&"manual",data.open)
	changed.emit(data.open,page)
	for twin in 2:
		cursors[twin] = data.cursors[twin]
		moved.emit(twin,cursors[twin])

func move(twin: int, index: int) -> void:
	if _holds.has(&"disconnect") or _holds.has(&"loading"):
		return
	if GameSessionController.isLocallyControlled(twin) and index != cursors[twin]:
		cursors[twin] = index
		ReplicationManager.publish(&"cursor",twin+1,{"index":index})

func _receive(_sender: String, kind: StringName, id: int, data: Dictionary) -> void:
	match kind:
		&"pauseRequest":
			if GameSessionController.isWorldAuthority():
				requestMenu(data.open,data.page,data.revision)
		&"menu":
			if data.revision > revision:
				apply(data)
		&"cursor":
			if data.get("index") is int and data.index >= 0 and data.index < 21:
				cursors[id-1] = data.index
				moved.emit(id-1,data.index)
