class_name CheckpointState extends RefCounted
## Disk restore is applied only to a newly instantiated, indexed map.
const RENAMED_KEYS := {}

func capture(world: Node, session: GameSession) -> Dictionary:
	var progress := {}
	var registry := ReplicationManager.registry
	for id in registry.ids():
		var node := registry.resolve(id)
		if node is WorldObject:
			var record: Dictionary = node.captureProgress()
			if record:
				progress[registry.keyFor(node)] = record
		if node is SlippyBoxPushPuzzle and node.state == SlippyBoxPushPuzzle.PuzzleState.SOLVED:
			progress[registry.keyFor(node)] = {"solved":true}
	return {"schema":1,"content":1,"map":world.scene_file_path,"checkpoint":session.checkpointKey,
		"shared":session.captureShared(),"objects":progress}

func migrate(data: Dictionary) -> Dictionary:
	var result := data.duplicate(true)
	if result.get("schema") != 1 or result.get("content") != 1 or not result.get("objects") is Dictionary:
		return {}
	if result.get("shared") is Dictionary and result.shared.get("bosses") is Array:
		result.shared.bosses = result.shared.bosses.map(func(key): return RENAMED_KEYS.get(key,key))
	for old in RENAMED_KEYS:
		if result.checkpoint == old:
			result.checkpoint = RENAMED_KEYS[old]
		if result.objects.has(old):
			result.objects[RENAMED_KEYS[old]] = result.objects[old]
			result.objects.erase(old)
	return result

func restore(world: Node, data: Dictionary) -> Error:
	var saved := migrate(data)
	if saved.get("map") != world.scene_file_path or not saved.get("shared") is Dictionary:
		return ERR_INVALID_DATA
	var registry := ReplicationManager.registry
	var table := {}
	for id in registry.ids():
		var node := registry.resolve(id)
		table[registry.keyFor(node)] = node
	var point := table.get(saved.get("checkpoint")) as Checkpoint
	if not point:
		return ERR_INVALID_DATA
	for key in saved.objects:
		if not table.has(key) or not saved.objects[key] is Dictionary:
			return ERR_INVALID_DATA
		if not (table[key] is WorldObject or table[key] is SlippyBoxPushPuzzle):
			return ERR_INVALID_DATA
	for key in saved.shared.get("bosses",[]):
		if not table.get(key) is Enemy:
			return ERR_INVALID_DATA
	var session := GlobalStates.session
	if session.applyShared(saved.shared) != OK:
		return ERR_INVALID_DATA
	session.checkpointKey = saved.checkpoint
	for key in session.bosses:
		var boss: Enemy = table[key]
		var room := Room.containing(boss)
		if room:
			room._bothPlayersWereIn = true
			for child in room.get_children():
				if child is EnemySpawner:
					child.setSuspended(&"completed",true)
				if child is DoorTrigger:
					child.setOpen(true)
				if child is Chest:
					child.appear()
		boss.queue_free()
	for key in saved.objects:
		var node: Node = table[key]
		if node is SlippyBoxPushPuzzle:
			node.state = SlippyBoxPushPuzzle.PuzzleState.SOLVED
			node.solved.emit(true)
		else:
			node.applyLive(saved.objects[key])
	session.currentRoom = ""
	for i in 2:
		var player := registry.resolve(i+1) as Player
		player.hp = player.maxHp
		player.global_position = point.spawnPoints()[i]
	world.get_node("2DObjects/AutoCamera").snapToPlayers()
	world.get_node("EnemyNavigation").requestRebake()
	return OK
