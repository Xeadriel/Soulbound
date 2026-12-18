class_name WorldTransactions extends RefCounted
## Mutate shared objects once, then publish the resulting changes together.

var revision := 0
var _previous := {}
var _versions := {}
signal drinkResolved(twin: int, granted: bool)

func request(twin: int, id: int, action: StringName, args: Dictionary) -> void:
	if not GameSessionController.isLocallyControlled(twin):
		return
	if GameSessionController.isWorldAuthority():
		var granted := commit(twin,id,action,args)
		if action == &"drink":
			drinkResolved.emit(twin,granted)
	else:
		ReplicationManager.publish(&"interaction",twin+1,{"object":id,"action":action,"args":args,"version":_versions.get(id,0)})

func receive(twin: int, data: Dictionary) -> void:
	if not GameSessionController.isWorldAuthority() or not data.get("object") is int or not data.get("args") is Dictionary:
		return
	var id: int = data.object
	var allowed: bool = data.action in [&"toggle",&"talk",&"equip",&"drink"] or data.get("version") == _versions.get(id,0)
	var result := allowed and commit(twin,id,data.action,data.args)
	if data.action == &"drink":
		ReplicationManager.publish(&"world",0,{"drink":twin,"granted":result})

func commit(twin: int, id: int, action: StringName, args: Dictionary) -> bool:
	if not GameSessionController.isWorldAuthority() or twin not in [0,1]:
		return false
	var node := ReplicationManager.registry.resolve(id)
	var player := ReplicationManager.registry.resolve(twin+1) as Player
	match action:
		&"drink":
			if id or (player and player.hp >= player.maxHp):
				return false
			if not GlobalStates.session.takeFromBottle(GlobalConstants.BottleContent.POTION):
				return false
		&"interact":
			if not node is WorldObject or (node is Chest and node.animation == "open"):
				return false
			if player and player.global_position.distance_to(node.global_position) > 160:
				return false
			node.onInteract(twin)
		&"talk":
			if not node is Npc:
				return false
			node.conversation.advance(twin)
		&"push":
			if twin != 0 or not node is SlippyBoxPushPuzzle or not node.visible or node.state != SlippyBoxPushPuzzle.PuzzleState.ACTIVE:
				return false
			if args.get("dir") not in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				return false
			node.pushBox(args.dir)
		&"toggle":
			if twin != 1 or not node is SlippyBoxPushPuzzle or not node.visible:
				return false
			node.toggleBlocks()
		&"item":
			if not node is PropertyItemReactive or args.get("item") not in node.reactsTo:
				return false
			node.triggered.emit(twin)
		&"chalice":
			if not node is PropertyChaliceTarget or not node.canUse(player):
				return false
			node.chaliceUsed.emit(player)
		&"equip":
			if args.get("slot") not in GlobalConstants.QuickSlotIndices.values() or args.get("item") not in GlobalConstants.ItemIndices.values():
				return false
			if GlobalStates.session.getItemCount(args.item) <= 0 or not GlobalStates.session.assignQuickSlot(twin,args.slot,args.item):
				return false
		_:
			return false
	if GameSessionController.isOnline():
		publishChanges()
	return true

func capture() -> Dictionary:
	var registry := ReplicationManager.registry
	var state := {0:GlobalStates.session.captureShared()}
	for id in registry.ids():
		var node := registry.resolve(id)
		if node is WorldObject or node is SlippyBoxPushPuzzle:
			state[id] = node.captureLive()
	return state

func publishChanges() -> void:
	var state := capture()
	var delta := {}
	for id in state:
		if state[id] != _previous.get(id):
			delta[id] = state[id]
	if delta.is_empty():
		return
	_previous = state
	revision += 1
	for id in delta:
		_versions[id] = revision
	ReplicationManager.publish(&"world",0,{"revision":revision,"delta":delta})

func apply(data: Dictionary) -> void:
	if data.has("drink"):
		drinkResolved.emit(data.drink,data.granted)
		return
	if data.get("revision",-1) <= revision:
		return
	revision = data.revision
	for id in data.delta:
		_versions[id] = revision
		if id == 0:
			GlobalStates.session.applyShared(data.delta[id])
		else:
			var node := ReplicationManager.registry.resolve(id)
			if node is WorldObject or node is SlippyBoxPushPuzzle:
				node.applyLive(data.delta[id])

func versions() -> Dictionary:
	return _versions.duplicate()

func restoreRevision(value: int, versionsById: Dictionary, state: Dictionary) -> void:
	revision = value-1
	apply({"revision":value,"delta":state})
	_versions = versionsById.duplicate()
	_previous = state.duplicate(true)
